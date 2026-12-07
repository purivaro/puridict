import 'package:flutter/material.dart';
import 'package:puridict/widgets/dictionary_card.dart';

/// ส่วน "ทำตัวกิริยาศัพท์ ตามขั้นตอน (ตาราง)" และ "ฐานกิริยา · หมวดธาตุ" ของการ์ด — ดีไซน์เดียวกับหน้าเว็บ /dict/
/// ข้อมูลจาก DhatuBaseService (เว็บ api/dhatu_base.php)
class DhatuBaseSections {
  DhatuBaseSections._();

  static const _ganaHead = {
    'bhu': 'ภู', 'rudh': 'รุธ', 'div': 'ทิว', 'su': 'สุ',
    'ki': 'กี', 'gah': 'คห', 'tan': 'ตน', 'cur': 'จุร',
  };
  static const _vacaka = {
    'kattu': 'กัตตุวาจก', 'kamma': 'กัมมวาจก', 'bhava': 'ภาววาจก',
    'hetukattu': 'เหตุกัตตุวาจก', 'hetukamma': 'เหตุกัมมวาจก',
  };

  static List<Map<String, dynamic>> _maps(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : const [];
  static List<String> _strings(dynamic v) =>
      v is List ? v.map((e) => '$e').where((s) => s.isNotEmpty).toList() : const [];
  static String _s(dynamic v) => v == null ? '' : '$v';

  static TextStyle _faint(CardPalette c, double fs) => TextStyle(fontSize: fs * 14.5, height: 1.6, color: c.faint);
  static TextStyle _src(CardPalette c, double fs) => TextStyle(fontSize: fs * 12.8, height: 1.5, color: c.faint);
  static TextStyle _paliLine(CardPalette c, double fs) =>
      TextStyle(fontSize: fs * 16.8, height: 1.6, color: c.pali, fontWeight: FontWeight.w600);

  // ─── ทำตัวกิริยาศัพท์ ตามขั้นตอน (ตาราง) ─────────────────────

  static Widget stepsBody(BuildContext context, Map<String, dynamic> v, double fs, CardPalette c) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final changed = dark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C);
    final roles = _strings(v['roles']);

    // แต่ละแถว: ชิ้นส่วนลงคอลัมน์ตามบทบาท (ช่องเดียวมีได้หลายชิ้น)
    final rows = _maps(v['steps']).map((s) {
      final cells = List.generate(roles.length, (_) => <Map<String, dynamic>>[]);
      for (final p in _maps(s['parts'])) {
        final col = p['col'] is int ? p['col'] as int : roles.length - 1;
        if (cells.isEmpty) continue;
        cells[(col >= 0 && col < cells.length) ? col : cells.length - 1].add(p);
      }
      return MapEntry(cells, _s(s['rule']));
    }).toList();

    Widget cell(Widget child) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: child,
        );

    final table = Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder.all(color: c.line, width: 1),
      children: [
        TableRow(
          decoration: BoxDecoration(color: c.line2),
          children: [
            for (final r in [...roles, 'กฎ'])
              cell(Text(r,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: fs * 12.5, fontWeight: FontWeight.w700, color: c.muted))),
          ],
        ),
        for (final row in rows)
          TableRow(children: [
            for (final cl in row.key)
              cell(Text.rich(
                TextSpan(
                  style: TextStyle(fontSize: fs * 15.2, fontWeight: FontWeight.w700, color: c.pali),
                  children: [
                    for (var i = 0; i < cl.length; i++) ...[
                      TextSpan(
                        text: _s(cl[i]['text']),
                        style: TextStyle(
                          color: cl[i]['changed'] == true
                              ? changed
                              : cl[i]['struck'] == true
                                  ? c.faint
                                  : null,
                          fontWeight: cl[i]['changed'] == true ? FontWeight.w800 : null,
                          decoration: cl[i]['struck'] == true ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (i < cl.length - 1) const TextSpan(text: ' '),
                    ],
                  ],
                ),
                textAlign: TextAlign.center,
              )),
            cell(ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 90, maxWidth: 200),
              child: Text(row.value, style: TextStyle(fontSize: fs * 13.4, color: c.muted, height: 1.45)),
            )),
          ]),
      ],
    );

    final result = v['result'] is Map ? Map<String, dynamic>.from(v['result'] as Map) : null;
    final vacaka = _vacaka[_s(v['vacaka'])] ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(TextSpan(style: _paliLine(c, fs), children: [
          TextSpan(text: '(${_s(v['formula'])}) '),
          if (_s(v['gloss']).isNotEmpty) TextSpan(text: 'แปลว่า ${_s(v['gloss'])}', style: _faint(c, fs)),
        ])),
        const SizedBox(height: 6),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: table),
        if (result != null) ...[
          const SizedBox(height: 6),
          Text.rich(TextSpan(style: _paliLine(c, fs), children: [
            const TextSpan(text: '→ '),
            TextSpan(text: _strings(result['forms']).join(' '), style: const TextStyle(fontWeight: FontWeight.w700)),
            if (_s(result['gloss']).isNotEmpty || vacaka.isNotEmpty)
              TextSpan(
                  text: ' ${_s(result['gloss'])}${vacaka.isNotEmpty ? ' · $vacaka' : ''}', style: _faint(c, fs)),
          ])),
        ],
        if (_s(v['explain']).isNotEmpty)
          Text(_s(v['explain']), style: TextStyle(fontSize: fs * 15, height: 1.6, color: c.ink)),
        if (_s(v['book_issue']).isNotEmpty) Text('หมายเหตุ: ${_s(v['book_issue'])}', style: _src(c, fs)),
        const SizedBox(height: 4),
        Text('สีส้ม = ส่วนที่เปลี่ยน · ขีดฆ่า = ถูกลบ · ที่มา: ทำตัวกิริยาศัพท์ ตามขั้นตอน (PaliDict)', style: _src(c, fs)),
      ],
    );
  }

  // ─── ฐานกิริยา · หมวดธาตุ ───────────────────────────────────

  /// ฐานที่ได้มาเซิร์ฟเวอร์เลือกให้ตรงกับปัจจัยของคำแล้ว (DhatuBaseService ส่ง paccaya ไป)
  static Widget baseBody(BuildContext context, Map<String, dynamic> b, double fs, CardPalette c,
      void Function(String word) onSearch) {
    final head = _ganaHead[_s(b['gana'])] ?? '';
    final prefixes = _strings(b['prefixes']);
    final niggahita = b['niggahita_agama'] != null && '${b['niggahita_agama']}' != '0';

    // ฐานหลายรูปจากปัจจัยเดียวกันรวมบรรทัดเดียว (คม + อ = คม / คจฺฉ)
    final eqs = <String, List<String>>{};
    for (final x in _maps(b['bases'])) {
      final p = _s(x['paccaya']).isEmpty ? '?' : _s(x['paccaya']);
      final l = eqs.putIfAbsent(p, () => []);
      if (l.length < 9) l.add(_s(x['base']));
    }
    // รูปสำเร็จตามป้าย ป้ายละไม่เกิน 4 รูป
    final forms = <String, List<String>>{};
    for (final f in _maps(b['forms'])) {
      final l = forms.putIfAbsent(_s(f['label']), () => []);
      if (l.length < 4) l.add(_s(f['form']));
    }
    // นามกิตก์จากธาตุเดียวกัน ตามปัจจัย ไม่เกิน 5 คำ
    final nama = <String, List<String>>{};
    final taddhita = <String>{};
    for (final n in _maps(b['nama_kitaka'])) {
      final p = _s(n['paccaya']);
      final l = nama.putIfAbsent(p, () => []);
      if (l.length < 5) l.add(_s(n['form']));
      if (n['taddhita'] == true) taddhita.add(p);
    }

    Widget h4(String t) => Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(t, style: TextStyle(fontSize: fs * 12.8, fontWeight: FontWeight.w700, color: c.faint)),
        );
    Widget label(String t) => ConstrainedBox(
          constraints: BoxConstraints(minWidth: fs * 34),
          child: Text(t, style: TextStyle(fontSize: fs * 14, color: c.muted)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              decoration: BoxDecoration(color: c.tealT, borderRadius: BorderRadius.circular(6)),
              child: Text('${head.isNotEmpty ? 'หมวด $head · ' : ''}${_s(b['gana_th'])}',
                  style: TextStyle(fontSize: fs * 12, fontWeight: FontWeight.w600, color: c.teal, height: 1.6)),
            ),
            if (_s(b['gana_paccaya']).isNotEmpty)
              Text.rich(TextSpan(style: _faint(c, fs), children: [
                const TextSpan(text: 'ปัจจัยประจำหมวด '),
                TextSpan(text: _s(b['gana_paccaya']), style: TextStyle(fontWeight: FontWeight.w700, color: c.pali)),
              ])),
          ],
        ),
        const SizedBox(height: 8),
        for (final e in eqs.entries)
          Text.rich(TextSpan(style: _paliLine(c, fs), children: [
            TextSpan(text: [...prefixes, _s(b['citation'])].join(' + ')),
            if (niggahita) const TextSpan(text: ' + ํ'),
            TextSpan(text: ' + ${e.key} = '),
            TextSpan(text: e.value.join(' / '), style: const TextStyle(fontWeight: FontWeight.w700)),
          ])),
        if (_s(b['meaning_th']).isNotEmpty) Text('ความหมายตามหนังสือ: ${_s(b['meaning_th'])}', style: _faint(c, fs)),
        if (b['prefix_match'] == false)
          Text('แสดงรูปธาตุเปล่า — ยังไม่พบรายการที่มีบทหน้าตรงกับคำนี้', style: _faint(c, fs)),
        if (_strings(b['other_ganas']).isNotEmpty)
          Text('ธาตุนี้ลง${_strings(b['other_ganas']).join(' ')}ได้ด้วย', style: _faint(c, fs)),
        if (forms.isNotEmpty) ...[
          h4('รูปสำเร็จ'),
          for (final g in forms.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                label('${g.key}.'),
                Text(g.value.join(' '),
                    style: TextStyle(fontSize: fs * 16, fontWeight: FontWeight.w700, color: c.pali, height: 1.5)),
              ]),
            ),
        ],
        if (nama.isNotEmpty) ...[
          h4('นามกิตก์จากธาตุนี้'),
          for (final g in nama.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  label('${g.key}${taddhita.contains(g.key) ? ' (ตัทธิต)' : ''}'),
                  for (final w in g.value)
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => onSearch(w),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: c.line),
                        ),
                        child: Text(w,
                            style: TextStyle(fontSize: fs * 15.2, fontWeight: FontWeight.w600, color: c.pali)),
                      ),
                    ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 4),
        Text('ที่มา: ฐานกิริยา PaliDict', style: _src(c, fs)),
      ],
    );
  }
}
