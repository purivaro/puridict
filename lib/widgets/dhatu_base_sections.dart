import 'package:flutter/material.dart';

/// ส่วน "วิธีทำตัว ตามขั้นตอน" และ "ฐานกิริยา · หมวดธาตุ" ของการ์ด — แบบเดียวกับหน้าเว็บ PuriDict
/// (ResultCard.js ฝั่งเว็บ) ข้อมูลจาก DhatuBaseService
class DhatuBaseSections {
  DhatuBaseSections._();

  static const stepsAccent = Color(0xFFC2410C);
  static const baseAccent = Color(0xFF0F766E);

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

  static TextStyle _note(BuildContext context, double fs) => TextStyle(
        fontSize: fs * 12.5,
        height: 1.5,
        color: Theme.of(context).textTheme.bodySmall?.color,
      );

  // ─── วิธีทำตัว ตามขั้นตอน ───────────────────────────────────

  static Widget stepsBody(
      BuildContext context, Map<String, dynamic> v, double fs, bool isDark) {
    final changedColor = isDark ? const Color(0xFFFDBA74) : stepsAccent;
    final ruleColor = isDark ? const Color(0xFF5EEAD4) : baseAccent;
    final roles = _strings(v['roles']);
    final border = Theme.of(context).dividerColor.withOpacity(0.5);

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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: child,
        );

    final table = Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder.all(color: border, width: 0.8),
      children: [
        TableRow(
          decoration: BoxDecoration(color: stepsAccent.withOpacity(isDark ? 0.18 : 0.08)),
          children: [
            for (final r in [...roles, 'กฎ'])
              cell(Text(r,
                  style: TextStyle(
                      fontSize: fs * 12.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? const Color(0xFFFDBA74) : stepsAccent))),
          ],
        ),
        for (final row in rows)
          TableRow(children: [
            for (final c in row.key)
              cell(RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontFamily: 'Sarabun',
                    fontSize: fs * 16,
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                  children: [
                    for (var i = 0; i < c.length; i++) ...[
                      TextSpan(
                        text: _s(c[i]['text']),
                        style: TextStyle(
                          color: c[i]['changed'] == true ? changedColor : null,
                          fontWeight: c[i]['changed'] == true ? FontWeight.w700 : null,
                          decoration: c[i]['struck'] == true ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (i < c.length - 1) const TextSpan(text: ' '),
                    ],
                  ],
                ),
              )),
            cell(ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 90, maxWidth: 200),
              child: Text(row.value, style: TextStyle(fontSize: fs * 12.5, color: ruleColor)),
            )),
          ]),
      ],
    );

    final result = v['result'] is Map ? Map<String, dynamic>.from(v['result'] as Map) : null;
    final vacaka = _vacaka[_s(v['vacaka'])] ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(TextSpan(children: [
          TextSpan(text: '(${_s(v['formula'])}) ', style: TextStyle(fontSize: fs * 15)),
          if (_s(v['gloss']).isNotEmpty)
            TextSpan(text: 'แปลว่า ${_s(v['gloss'])}', style: _note(context, fs)),
        ])),
        const SizedBox(height: 8),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: table),
        if (result != null) ...[
          const SizedBox(height: 8),
          Text.rich(TextSpan(style: TextStyle(fontSize: fs * 15), children: [
            const TextSpan(text: '→ '),
            TextSpan(
                text: _strings(result['forms']).join(' '),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            if (_s(result['gloss']).isNotEmpty) TextSpan(text: ' ${_s(result['gloss'])}'),
            if (vacaka.isNotEmpty) TextSpan(text: '  · $vacaka', style: _note(context, fs)),
          ])),
        ],
        if (_s(v['explain']).isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(_s(v['explain']), style: TextStyle(fontSize: fs * 13.5, height: 1.55)),
        ],
        if (_s(v['book_issue']).isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('หมายเหตุ: ${_s(v['book_issue'])}', style: _note(context, fs)),
        ],
        const SizedBox(height: 8),
        Text('ตัวหนาสีส้ม = ส่วนที่เปลี่ยน · ขีดฆ่า = ถูกลบ · ที่มา: ทำตัวกิริยาศัพท์ ตามขั้นตอน (PaliDict)',
            style: _note(context, fs).copyWith(fontSize: fs * 11)),
      ],
    );
  }

  // ─── ฐานกิริยา · หมวดธาตุ ───────────────────────────────────

  /// [wordPaccaya] = ปัจจัยของคำที่กำลังดู (จากโครงสร้างคำ) — ใช้เลือกบรรทัดฐานที่ตรงกับคำนี้
  static Widget baseBody(BuildContext context, Map<String, dynamic> b, double fs,
      bool isDark, void Function(String word) onSearch,
      {List<String> wordPaccaya = const []}) {
    final eqColor = isDark ? const Color(0xFF5EEAD4) : baseAccent;
    final pacColor = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    final head = _ganaHead[_s(b['gana'])] ?? '';
    final prefixes = _strings(b['prefixes']);
    final niggahita = b['niggahita_agama'] != null && '${b['niggahita_agama']}' != '0';

    // ฐานหลายรูปจากปัจจัยเดียวกันรวมบรรทัดเดียว (คม + อ = คม / คจฺฉ)
    // หมวดที่ลงปัจจัยได้หลายตัว (จุราทิคณะ เณ ณย) แสดงเฉพาะฐานที่ตรงกับปัจจัยของคำนี้
    // (อาโรเปตฺวา ลง เณ → ไม่แสดง อาโรปย ของ ณย) · ไม่ตรงสักตัว = แสดงทุกฐานเหมือนเดิม
    final own = wordPaccaya.map((p) => p.replaceAll(' ', '')).toSet();
    var bases = _maps(b['bases']);
    final matched =
        bases.where((x) => own.contains(_s(x['paccaya']).replaceAll(' ', ''))).toList();
    if (matched.isNotEmpty) bases = matched;
    final eqs = <String, List<String>>{};
    for (final x in bases) {
      final p = _s(x['paccaya']).isEmpty ? '?' : _s(x['paccaya']);
      eqs.putIfAbsent(p, () => []).add(_s(x['base']));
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

    Widget listTitle(String t) => Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(t,
              style: _note(context, fs).copyWith(fontWeight: FontWeight.w700)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF134E4A) : const Color(0xFFCCFBF1),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                    color: isDark ? baseAccent : const Color(0xFF99F6E4)),
              ),
              child: Text(
                '${head.isNotEmpty ? 'หมวด $head · ' : ''}${_s(b['gana_th'])}',
                style: TextStyle(
                    fontSize: fs * 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFF99F6E4) : const Color(0xFF115E59)),
              ),
            ),
            if (_s(b['gana_paccaya']).isNotEmpty)
              Text('ปัจจัยประจำหมวด ${_s(b['gana_paccaya'])}', style: _note(context, fs)),
          ],
        ),
        const SizedBox(height: 8),
        for (final e in eqs.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text.rich(TextSpan(style: TextStyle(fontSize: fs * 16), children: [
              TextSpan(text: [...prefixes, _s(b['citation'])].join(' + ')),
              if (niggahita) const TextSpan(text: ' + ํ'),
              const TextSpan(text: ' + '),
              TextSpan(text: e.key, style: TextStyle(color: pacColor, fontWeight: FontWeight.w700)),
              const TextSpan(text: ' = '),
              TextSpan(
                  text: e.value.join(' / '),
                  style: TextStyle(color: eqColor, fontWeight: FontWeight.w700)),
            ])),
          ),
        if (_s(b['meaning_th']).isNotEmpty)
          Text('ความหมายตามหนังสือ: ${_s(b['meaning_th'])}', style: _note(context, fs)),
        if (b['prefix_match'] == false)
          Text('แสดงรูปธาตุเปล่า — ยังไม่พบรายการที่มีบทหน้าตรงกับคำนี้',
              style: _note(context, fs)),
        if (_strings(b['other_ganas']).isNotEmpty)
          Text('ธาตุนี้ลง${_strings(b['other_ganas']).join(' ')}ได้ด้วย',
              style: _note(context, fs)),
        if (forms.isNotEmpty) ...[
          listTitle('รูปสำเร็จ'),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              for (final g in forms.entries)
                Text.rich(TextSpan(children: [
                  TextSpan(text: '${g.key}. ', style: _note(context, fs).copyWith(fontWeight: FontWeight.w700)),
                  TextSpan(text: g.value.join(' '), style: TextStyle(fontSize: fs * 15)),
                ])),
            ],
          ),
        ],
        if (nama.isNotEmpty) ...[
          listTitle('นามกิตก์จากธาตุนี้'),
          for (final g in nama.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('${g.key}${taddhita.contains(g.key) ? ' (ตัทธิต)' : ''}',
                      style: _note(context, fs).copyWith(fontWeight: FontWeight.w700)),
                  for (final w in g.value)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onSearch(w),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: eqColor.withOpacity(0.5)),
                        ),
                        child: Text(w, style: TextStyle(fontSize: fs * 14.5, color: eqColor)),
                      ),
                    ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 6),
        Text('ที่มา: ฐานกิริยา PaliDict',
            style: _note(context, fs).copyWith(fontSize: fs * 11)),
      ],
    );
  }
}
