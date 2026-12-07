import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:puridict/models/dictionary_entry.dart';
import 'package:puridict/services/dhatu_base_service.dart';
import 'package:puridict/services/dictionary_service.dart';
import 'package:puridict/utils/entry_view.dart';
import 'package:puridict/widgets/dhatu_base_sections.dart';
import 'package:puridict/widgets/report_sheet.dart';

/// การ์ดคำในผลค้น — ดีไซน์ชุดเดียวกับหน้าเว็บ /dict/ (thunder.purivaro.com/dict/ · หลวงพี่อนุมัติ ๗ ธ.ค. ๒๕๖๙)
/// ปิด = หัวคำ ป้ายหมวด ความหมาย · แตะ = กางรายละเอียดเป็นหัวข้อเรียงตามเว็บ
/// ไม่มีแถบสีขอบซ้าย (หลวงพี่ไม่ชอบ) — คำแรกเน้นด้วยกรอบรอบใบ
/// ข้อความทุกส่วนตัด/เลือกจากข้อมูลพจนานุกรมด้วย lib/utils/entry_view.dart (ตรรกะเดียวกับเว็บ มีเทสต์เทียบ)
class DictionaryCard extends StatefulWidget {
  final DictionaryEntry entry;
  final bool isTopResult;
  final double fontSize;
  /// จำนวนข้อความหมายของหัวคำนี้ในผลค้น (หนังสือแยกเลข ๑ ๒ …) · 0 = ไม่ติดเลข
  final int homonymTotal;

  const DictionaryCard({
    Key? key,
    required this.entry,
    this.isTopResult = false,
    required this.fontSize,
    this.homonymTotal = 0,
  }) : super(key: key);

  @override
  State<DictionaryCard> createState() => _DictionaryCardState();
}

/// สีของการ์ด — ค่าเดียวกับตัวแปร CSS ของหน้าเว็บ (dict-app.css) ทั้งโหมดสว่างและมืด
class CardPalette {
  final Color p, pTint, pBorder, head, ink, muted, faint, line, line2, card, pali;
  final Color teal, tealT, amber, amberT, rose, roseT, violet, violetT, slateT;
  const CardPalette._(this.p, this.pTint, this.pBorder, this.head, this.ink, this.muted, this.faint, this.line,
      this.line2, this.card, this.pali, this.teal, this.tealT, this.amber, this.amberT, this.rose, this.roseT,
      this.violet, this.violetT, this.slateT);

  static const light = CardPalette._(
    Color(0xFF4F46E5), Color(0xFFEEF2FF), Color(0xFFC7D2FE), Color(0xFF111827), Color(0xFF1F2937),
    Color(0xFF4B5563), Color(0xFF6B7280), Color(0xFFE5E7EB), Color(0xFFF1F5F9), Color(0xFFFFFFFF),
    Color(0xFF3730A3), Color(0xFF0F766E), Color(0xFFCCFBF1), Color(0xFFB45309), Color(0xFFFEF3C7),
    Color(0xFFBE123C), Color(0xFFFFE4E6), Color(0xFF6D28D9), Color(0xFFEDE9FE), Color(0xFFF1F5F9),
  );
  // โหมดมืด: พื้นการ์ดใช้สีการ์ดของแอป (พื้นแอปมืดอยู่แล้ว) · สีอ่อนเป็นสีหลักโปร่งบนพื้นการ์ด
  static const dark = CardPalette._(
    Color(0xFF818CF8), Color(0x2E818CF8), Color(0x73818CF8), Color(0xFFF9FAFB), Color(0xFFE5E7EB),
    Color(0xFFCBD5E1), Color(0xFF94A3B8), Color(0x1FFFFFFF), Color(0x14FFFFFF), Color(0xFF1B2638),
    Color(0xFFC7D2FE), Color(0xFF5EEAD4), Color(0x295EEAD4), Color(0xFFFCD34D), Color(0x29FCD34D),
    Color(0xFFFDA4AF), Color(0x29FDA4AF), Color(0xFFC4B5FD), Color(0x29C4B5FD), Color(0x12FFFFFF),
  );
  static CardPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  /// สีป้ายหมวดคำ — [พื้น, ตัวอักษร]
  List<Color> catColors(String category) {
    switch (catTone(category)) {
      case 'verb':
        return [tealT, teal];
      case 'adj':
        return [amberT, amber];
      case 'pron':
        return [violetT, violet];
      case 'ind':
        return [roseT, rose];
      default:
        return [pTint, p];
    }
  }

  /// สีชิ้นโครงสร้างคำ — [พื้น, สีป้ายบทบาท]
  List<Color> toneColors(String tone) {
    switch (tone) {
      case 'root':
        return [tealT, teal];
      case 'suf':
        return [amberT, amber];
      case 'pre':
        return [violetT, violet];
      case 'vib':
        return [roseT, rose];
      default:
        return [slateT, muted];
    }
  }
}

class _DictionaryCardState extends State<DictionaryCard> {
  bool _showDetails = false;

  /// ฐานกิริยา + วิธีทำตัว (โหลดจากเว็บเมื่อเปิดรายละเอียดครั้งแรก) — idle | loading | done | error
  DhatuBaseResult? _dhatu;
  String _dhatuState = 'idle';

  EntryView? _view;
  EntryView get _v => _view ??= EntryView.of(widget.entry);

  @override
  void didUpdateWidget(covariant DictionaryCard old) {
    super.didUpdateWidget(old);
    // การ์ดในรายการไม่มี key — ผลค้นใหม่ใช้ state เดิมได้ จึงต้องล้างของคำเก่า
    if (old.entry.id != widget.entry.id || old.entry.headword != widget.entry.headword) {
      _dhatu = null;
      _dhatuState = 'idle';
      _view = null;
      if (_showDetails) _loadDhatuBase();
    }
  }

  /// ธาตุของคำ: etymology.verb_root หรือชิ้นที่ role = ธาตุ (แบบเดียวกับเว็บ)
  static String? _rootPart(DictionaryEntry e) {
    final vr = e.etymology?.verbRoot;
    if (vr != null && vr.trim().isNotEmpty) return vr.trim();
    for (final c in e.etymology?.components ?? const <EtymologyComponent>[]) {
      if (c.role == 'ธาตุ' && (c.part ?? '').trim().isNotEmpty) return c.part!.trim();
    }
    return null;
  }

  static List<String> _wordPrefixes(DictionaryEntry e) => (e.etymology?.components ??
          const <EtymologyComponent>[])
      .where((c) => c.role == 'บทหน้า' && (c.part ?? '').isNotEmpty)
      .map((c) => c.part!)
      .toList();

  /// ปัจจัยของคำ: ชิ้นที่ role = ปัจจัย + etymology.paccaya
  static List<String> _wordPaccaya(DictionaryEntry e) => [
        for (final c in e.etymology?.components ?? const <EtymologyComponent>[])
          if (c.role == 'ปัจจัย' && (c.part ?? '').isNotEmpty) c.part!,
        ...?e.etymology?.paccaya,
      ];

  void _loadDhatuBase() {
    final entry = widget.entry;
    final root = _rootPart(entry);
    if (root == null || _dhatuState == 'loading' || _dhatuState == 'done') return;
    setState(() => _dhatuState = 'loading');
    DhatuBaseService.fetch(
            root: root,
            prefixes: _wordPrefixes(entry),
            word: entry.headword,
            paccaya: _wordPaccaya(entry))
        .then((r) {
      if (!mounted || widget.entry.id != entry.id) return;
      setState(() {
        _dhatu = r;
        _dhatuState = 'done';
      });
    }).catchError((_) {
      if (!mounted || widget.entry.id != entry.id) return;
      setState(() => _dhatuState = 'error');
    });
  }

  void _toggleDetails() {
    setState(() => _showDetails = !_showDetails);
    if (_showDetails) _loadDhatuBase();
  }

  void _search(String w) {
    final service = Provider.of<DictionaryService>(context, listen: false);
    service.setSearchQuery(w);
    service.performSearch();
  }

  static String _thaiNum(int n) => thaiDigits(n);

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<DictionaryService>(context);
    final entry = widget.entry;
    final c = CardPalette.of(context);
    final fs = widget.fontSize;
    final isFavorite = service.isFavorite(entry);
    final canOpen = _hasAnyDetail(entry);
    final showHomonym = widget.homonymTotal > 1 && entry.homonymIndex != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Text(entry.headword,
                        style: TextStyle(
                            fontSize: fs * 25, fontWeight: FontWeight.w700, color: c.pali, height: 1.3)),
                    if (showHomonym) _homonymBadge(c, fs),
                  ],
                ),
                if (showHomonym)
                  Text('ข้อ ${_thaiNum(entry.homonymIndex!)} จาก ${_thaiNum(widget.homonymTotal)} ความหมาย',
                      style: TextStyle(fontSize: fs * 13, color: c.faint, height: 1.5)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: _tags(entry, c, fs)),
                if (entry.glossTh.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(entry.glossTh,
                      style: TextStyle(fontSize: fs * 18, height: 1.6, color: c.head, fontWeight: FontWeight.w600)),
                ],
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: isFavorite ? 'เอาออกจากคำที่บันทึก' : 'บันทึกคำนี้',
                icon: Icon(isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: isFavorite ? const Color(0xFFF59E0B) : c.faint),
                iconSize: 24,
                onPressed: () => service.toggleFavorite(entry),
              ),
              if (canOpen)
                IconButton(
                  tooltip: _showDetails ? 'พับเก็บ' : 'ดูรายละเอียด',
                  icon: Icon(
                      _showDetails ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      color: c.p),
                  iconSize: 26,
                  onPressed: _toggleDetails,
                ),
            ],
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).cardColor : c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: widget.isTopResult ? c.pBorder : c.line, width: widget.isTopResult ? 1.6 : 1),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(color: Color(0x0D0F172A), blurRadius: 2, offset: Offset(0, 1)),
                BoxShadow(color: Color(0x0F0F172A), blurRadius: 16, offset: Offset(0, 4)),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.isTopResult)
            Container(
              color: c.pTint,
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
              child: Text('ตรงกับคำค้นหามากที่สุด',
                  style: TextStyle(fontSize: fs * 12, fontWeight: FontWeight.w700, color: c.p)),
            ),
          // แตะส่วนหัวทั้งแถบเพื่อกาง/พับ (แบบแถวบนเว็บ)
          canOpen ? InkWell(onTap: _toggleDetails, child: header) : header,
          if (canOpen && _showDetails)
            Container(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line2))),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _details(context, entry, c, fs),
              ),
            ),
        ],
      ),
    );
  }

  // ─── หัวการ์ด ───────────────────────────────────────────────

  /// กรอบวงกลมเลขข้อความหมาย (เลขไทย) ท้ายหัวคำ — เส้นบาง ไม่ทึบ
  Widget _homonymBadge(CardPalette c, double fs) {
    final size = fs * 22;
    return Tooltip(
      message: 'ความหมายที่ ${_thaiNum(widget.entry.homonymIndex!)} '
          'จาก ${_thaiNum(widget.homonymTotal)} ความหมาย',
      child: Container(
        constraints: BoxConstraints(minWidth: size),
        height: size,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          border: Border.all(color: c.p, width: 1.5),
          borderRadius: BorderRadius.circular(999),
        ),
        // ห้ามใช้ Container.alignment — ใน Wrap มันขยายเต็มความกว้างการ์ด (เจอบน simulator)
        child: Center(
          widthFactor: 1,
          // เลขไทยนั่งต่ำกว่ากึ่งกลางกล่องข้อความ — ยกขึ้นให้ลำตัวเลขอยู่กลางวง
          child: Transform.translate(
            offset: Offset(0, -size * _homonymNudge),
            child: Text(
              _thaiNum(widget.entry.homonymIndex!),
              style: TextStyle(color: c.p, fontSize: fs * 13, fontWeight: FontWeight.bold, height: 1),
            ),
          ),
        ),
      ),
    );
  }

  /// สัดส่วนที่ยกเลขขึ้น (ต่อความสูงวง) — วัดจากภาพจริงใน test/homonym_badge_test.dart
  static const double _homonymNudge = 0.125;

  Widget _tag(String label, Color bg, Color fg, double fs) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
        child: Text(label,
            style: TextStyle(fontSize: fs * 12, fontWeight: FontWeight.w600, color: fg, height: 1.6)),
      );

  List<Widget> _tags(DictionaryEntry e, CardPalette c, double fs) {
    final out = <Widget>[];
    if ((e.categoryFull ?? '').isNotEmpty) {
      final cc = c.catColors(e.categoryFull!);
      out.add(_tag(e.categoryFull!, cc[0], cc[1], fs));
    }
    if ((e.genderFull ?? '').isNotEmpty) out.add(_tag(e.genderFull!, c.slateT, c.muted, fs));
    if (_showDetails) {
      for (final p in e.pos) {
        if (p.isNotEmpty) out.add(_tag(p, c.slateT, c.muted, fs));
      }
    }
    return out;
  }

  // ─── รายละเอียด (ลำดับเดียวกับเว็บ) ─────────────────────────

  bool _hasAnyDetail(DictionaryEntry e) {
    final v = _v;
    return e.source.volumes != null ||
        v.parts.isNotEmpty ||
        v.ops.isNotEmpty ||
        v.use != null ||
        _rootPart(e) != null ||
        v.showVigraha ||
        v.ctype.isNotEmpty ||
        (e.grammar?.saadhana ?? '').isNotEmpty ||
        v.examples.isNotEmpty ||
        (e.declensionSample ?? '').isNotEmpty ||
        e.seeAlso.isNotEmpty ||
        v.showNote ||
        e.id.isNotEmpty;
  }

  /// หัวข้อหนึ่งในรายละเอียด — เส้นบางคั่นด้านบน (หัวข้อแรกไม่มีเส้น เพราะกล่องรายละเอียดมีเส้นอยู่แล้ว)
  Widget _sec(String title, CardPalette c, double fs, List<Widget> children, {Key? key}) {
    final first = _secCount == 0;
    _secCount++;
    return Container(
      key: key,
      width: double.infinity,
      margin: EdgeInsets.only(top: first ? 10 : 14),
      padding: EdgeInsets.only(top: first ? 0 : 12),
      decoration: first ? null : BoxDecoration(border: Border(top: BorderSide(color: c.line2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: fs * 13, fontWeight: FontWeight.w700, color: c.faint)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  TextStyle _body(CardPalette c, double fs) => TextStyle(fontSize: fs * 16, height: 1.6, color: c.ink);
  TextStyle _muted(CardPalette c, double fs) => TextStyle(fontSize: fs * 14.5, height: 1.6, color: c.faint);
  TextStyle _paliLine(CardPalette c, double fs) =>
      TextStyle(fontSize: fs * 16.8, height: 1.6, color: c.pali, fontWeight: FontWeight.w600);

  /// นับหัวข้อที่วาดไปแล้วในรอบนี้ — บรรทัดคำใช้คู่ก็นับ (หัวข้อถัดไปจึงมีเส้นคั่น)
  int _secCount = 0;

  List<Widget> _details(BuildContext context, DictionaryEntry e, CardPalette c, double fs) {
    final v = _v;
    final out = <Widget>[];
    _secCount = 0;

    // คำที่ใช้คู่กัน — ประธาน/ผู้ทำ/คำที่ขยาย
    final u = v.use;
    if (u != null) {
      _secCount++;
      out.add(Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Wrap(
          key: const Key('usage'),
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 7,
          runSpacing: 2,
          children: [
            _tag(u.label, c.pTint, c.p, fs),
            if (u.eg) Text('เช่น', style: _muted(c, fs)),
            if (u.pali.isNotEmpty)
              Text(u.pali, style: TextStyle(fontSize: fs * 15.5, fontWeight: FontWeight.w700, color: c.head)),
            if (u.th.isNotEmpty) Text(u.th, style: TextStyle(fontSize: fs * 15.5, color: c.muted)),
            if (u.gram.isNotEmpty) Text('· ${u.gram}', style: TextStyle(fontSize: fs * 13.2, color: c.muted)),
          ],
        ),
      ));
    }

    if (v.parts.isNotEmpty) {
      out.add(_sec('โครงสร้างคำ', c, fs, [_equation(e, v.parts, c, fs)], key: const Key('sec-structure')));
    }
    final formation = e.etymology?.formationNotes ?? '';
    if (formation.isNotEmpty) {
      out.add(Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(formation, style: TextStyle(fontSize: fs * 14.7, height: 1.6, color: c.muted)),
      ));
    }

    // วิธีทำตัว: ตัดจากข้อความเดิมของพจนานุกรมเป็นขั้น ๆ (ถ้อยคำเดิม)
    if (v.ops.isNotEmpty) {
      out.add(_sec('วิธีทำตัว', c, fs, [
        for (var i = 0; i < v.ops.length; i++)
          _opRow(_circle(Text(_thaiNum(i + 1), style: TextStyle(fontSize: fs * 12.8, fontWeight: FontWeight.w700, color: c.p, height: 1)), c.pTint, fs),
              Text(v.ops[i], style: _body(c, fs)), fs),
        if (v.opsResult.isNotEmpty)
          _opRow(
              _circle(Icon(Icons.check_rounded, size: fs * 16, color: c.teal), c.tealT, fs),
              Text.rich(TextSpan(style: _body(c, fs), children: [
                const TextSpan(text: 'สำเร็จรูปเป็น '),
                TextSpan(
                    text: v.opsResult,
                    style: TextStyle(fontSize: fs * 17.6, fontWeight: FontWeight.w700, color: c.pali)),
              ])),
              fs),
      ], key: const Key('sec-ops')));
    }

    out.addAll(_dhatuSections(e, c, fs));

    // บทวิเคราะห์
    final saadhana = e.grammar?.saadhana ?? '';
    final chain = e.grammar?.compoundChain ?? const <CompoundStep>[];
    if (v.showVigraha || v.ctype.isNotEmpty || saadhana.isNotEmpty || chain.length > 1) {
      out.add(_sec('บทวิเคราะห์', c, fs, [
        if (v.ctype.isNotEmpty || saadhana.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              if (v.ctype.isNotEmpty) _tag('ประเภท: ${v.ctype}', c.slateT, c.muted, fs),
              if (saadhana.isNotEmpty) _tag('สาธนะ: $saadhana', c.slateT, c.muted, fs),
            ]),
          ),
        if (chain.length > 1)
          for (final st in chain)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text.rich(TextSpan(style: TextStyle(fontSize: fs * 14.7, color: c.ink, height: 1.5), children: [
                  if (st.abbr.isNotEmpty)
                    TextSpan(text: '${st.abbr} ', style: TextStyle(fontWeight: FontWeight.w700, color: c.p)),
                  TextSpan(text: st.type),
                  if (st.internal)
                    TextSpan(text: '  เป็นภายใน', style: TextStyle(fontSize: fs * 12.5, color: c.faint)),
                ])),
                if ((st.vigraha ?? '').isNotEmpty) Text('วิ. ${st.vigraha}', style: _paliLine(c, fs)),
              ]),
            )
        else if (v.showVigraha)
          Text(e.vigraha!.trim(), style: _paliLine(c, fs)),
      ], key: const Key('sec-vigraha')));
    }

    // การแจกวิภัตติ
    final sample = e.declensionSample ?? '';
    if (sample.isNotEmpty || v.examples.isNotEmpty) {
      out.add(_sec('การแจกวิภัตติ', c, fs, [
        if (sample.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text.rich(TextSpan(style: _body(c, fs), children: [
              const TextSpan(text: 'แบบแจก: '),
              TextSpan(text: sample, style: TextStyle(fontWeight: FontWeight.w700, color: c.pali)),
            ])),
          ),
        for (final ex in v.examples)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                if ((ex.caseName ?? '').isNotEmpty) _tag(ex.caseName!, c.slateT, c.muted, fs),
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: ex.form ?? '',
                      style: TextStyle(
                          fontSize: fs * 16.8,
                          fontWeight: ex.plain ? FontWeight.w600 : FontWeight.w700,
                          color: c.pali)),
                  if ((ex.context ?? '').isNotEmpty)
                    TextSpan(
                        text: ' (${ex.context})',
                        style: TextStyle(fontSize: fs * 16, fontWeight: FontWeight.w600, color: c.pali)),
                ])),
                if ((ex.glossTh ?? '').isNotEmpty) Text(ex.glossTh!, style: TextStyle(fontSize: fs * 16, color: c.muted)),
              ],
            ),
          ),
      ], key: const Key('sec-declension')));
    }

    if (v.showNote) {
      out.add(_sec('หมายเหตุ', c, fs, [Text(v.note, style: _body(c, fs))], key: const Key('sec-note')));
    }

    if (e.seeAlso.isNotEmpty) {
      out.add(_sec('คำที่เกี่ยวข้อง', c, fs, [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in e.seeAlso) _chip(s, c, fs, () => _search(s)),
        ]),
      ]));
    }

    // ท้ายรายละเอียด: ที่มาในหนังสือ · อ้างอิง · แจ้งคำผิด
    final vol = e.source.volumes;
    final foot = TextStyle(fontSize: fs * 14, color: c.faint, height: 1.4);
    out.add(Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line2))),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 6,
        children: [
          if (vol != null || e.source.page != null)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.menu_book_rounded, size: fs * 16, color: c.faint),
              const SizedBox(width: 5),
              Text(
                  [
                    if (vol != null) 'ธรรมบท ภาค ${thaiDigits(vol)}',
                    if (e.source.page != null) 'หน้า ${_thaiNum(e.source.page!)}',
                  ].join(' · '),
                  style: foot),
            ]),
          if (v.ref.isNotEmpty)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.bookmark_rounded, size: fs * 16, color: c.faint),
              const SizedBox(width: 5),
              Flexible(child: Text('อ้างอิง ${v.ref}', style: foot)),
            ]),
          // แจ้งคำผิด → บอทตรวจกับหนังสือแล้วแก้ข้อมูลให้ (ต้องต่อเน็ต)
          InkWell(
            key: const Key('report-open'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => ReportSheet.show(context, e),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.flag_rounded, size: fs * 16, color: c.p),
                const SizedBox(width: 5),
                Text('แจ้งคำผิด', style: foot.copyWith(color: c.p, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ],
      ),
    ));
    return out;
  }

  /// โครงสร้างคำ: ชิ้น + ชิ้น + … = หัวคำ (ขึ้นบรรทัดใหม่เองเมื่อไม่พอ)
  Widget _equation(DictionaryEntry e, List<EqPart> parts, CardPalette c, double fs) {
    Widget plus(String s) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(s, style: TextStyle(fontSize: fs * 17, fontWeight: FontWeight.w700, color: c.faint)),
        );
    Widget box({required Widget child, required Color bg, Border? border}) => Container(
          constraints: BoxConstraints(minWidth: fs * 64),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: border),
          child: child,
        );
    final items = <Widget>[];
    for (var i = 0; i < parts.length; i++) {
      final p = parts[i];
      final tc = c.toneColors(p.tone);
      if (i > 0) items.add(plus('+'));
      items.add(box(
        bg: tc[0],
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(p.part,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: fs * 18.4, fontWeight: FontWeight.w700, color: c.pali, height: 1.45)),
          if (p.role.isNotEmpty)
            Text(p.role,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: fs * 12, fontWeight: FontWeight.w600, color: tc[1], height: 1.4)),
          if (p.meaning.isNotEmpty)
            Text('“${p.meaning}”',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: fs * 12.8, color: c.muted, height: 1.4)),
          if (p.note.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: fs * 150),
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(p.note,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: fs * 11.6, color: c.faint, height: 1.35)),
              ),
            ),
        ]),
      ));
    }
    items.add(Row(mainAxisSize: MainAxisSize.min, children: [
      plus('='),
      const SizedBox(width: 6),
      box(
        bg: c.pTint,
        border: Border.all(color: c.pBorder, width: 2),
        child: Text(e.headword,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: fs * 18.4, fontWeight: FontWeight.w700, color: c.pali, height: 1.45)),
      ),
    ]));
    return Wrap(
      key: const Key('equation'),
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 8,
      children: items,
    );
  }

  Widget _circle(Widget child, Color bg, double fs) => Container(
        width: fs * 24,
        height: fs * 24,
        margin: EdgeInsets.only(top: fs * 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: child,
      );

  Widget _opRow(Widget lead, Widget text, double fs) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          lead,
          const SizedBox(width: 10),
          Expanded(child: text),
        ]),
      );

  Widget _chip(String label, CardPalette c, double fs, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.line),
          ),
          child: Text(label, style: TextStyle(fontSize: fs * 15.5, fontWeight: FontWeight.w600, color: c.pali)),
        ),
      );

  /// ทำตัวกิริยาศัพท์ตามขั้นตอน (ตาราง) + ฐานกิริยา · หมวดธาตุ — ต้องต่อเน็ต (ข้อมูลอยู่บนเว็บ)
  List<Widget> _dhatuSections(DictionaryEntry entry, CardPalette c, double fs) {
    if (_rootPart(entry) == null) return const [];
    final note = TextStyle(fontSize: fs * 13, color: c.faint);
    if (_dhatuState == 'loading') {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Row(children: [
            SizedBox(
                width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: c.p)),
            const SizedBox(width: 8),
            Text('กำลังโหลดฐานกิริยา…', style: note),
          ]),
        ),
      ];
    }
    if (_dhatuState == 'error') {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              setState(() => _dhatuState = 'idle');
              _loadDhatuBase();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Icon(Icons.wifi_off_rounded, size: 15, color: c.faint),
                const SizedBox(width: 6),
                Expanded(child: Text('ฐานกิริยาและตารางทำตัวต้องต่ออินเทอร์เน็ต · แตะเพื่อลองใหม่', style: note)),
              ]),
            ),
          ),
        ),
      ];
    }
    if (_dhatuState != 'done' || _dhatu == null) return const [];
    return [
      if (_dhatu!.steps != null)
        _sec('ทำตัวกิริยาศัพท์ ตามขั้นตอน (ตาราง)', c, fs,
            [DhatuBaseSections.stepsBody(context, _dhatu!.steps!, fs, c)]),
      if (_dhatu!.base != null)
        _sec('ฐานกิริยา · หมวดธาตุ', c, fs, [DhatuBaseSections.baseBody(context, _dhatu!.base!, fs, c, _search)]),
    ];
  }
}
