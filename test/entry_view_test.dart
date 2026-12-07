// ตรรกะรายละเอียดคำ (lib/utils/entry_view.dart) ต้องให้ผลเหมือนหน้าเว็บ /dict/ ทุกตัวอักษร
// ไฟล์เทียบแต่ละบรรทัด = {data: data_json ของรายการ, expect: ผลของฟังก์ชันจริงใน dict-app.js}
// ค่าตั้งต้นใช้ตัวอย่างที่คัดไว้ test/fixtures/entry_view_sample.jsonl · เทียบทั้งพจนานุกรม: PARITY_FILE=<expected.jsonl>
// (สร้างไฟล์เทียบด้วย tool/web_parity/web-expected.js — อ่านวิธีในไฟล์นั้น)
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puridict/models/dictionary_entry.dart';
import 'package:puridict/utils/entry_view.dart';

Map<String, Object?> _mine(DictionaryEntry e) {
  final v = EntryView.of(e);
  final u = v.use;
  return {
    'ctype': v.ctype,
    'ops': v.ops,
    'opsResult': v.opsResult,
    'ref': v.ref,
    'note': v.note,
    'showNote': v.showNote,
    'examples': v.examples.length,
    'showVigraha': v.showVigraha,
    'use': u == null ? null : {'label': u.label, 'eg': u.eg, 'pali': u.pali, 'th': u.th, 'gram': u.gram},
    'parts': [
      for (final p in v.parts) {'part': p.part, 'role': p.role, 'meaning': p.meaning, 'note': p.note, 'tone': p.tone}
    ],
  };
}

void main() {
  final path = Platform.environment['PARITY_FILE'] ?? 'test/fixtures/entry_view_sample.jsonl';
  test('ผลเหมือนหน้าเว็บทุกรายการ ($path)', () {
    final lines = File(path).readAsLinesSync().where((l) => l.trim().isNotEmpty).toList();
    expect(lines, isNotEmpty);
    final bad = <String>[];
    for (final line in lines) {
      final row = jsonDecode(line) as Map<String, dynamic>;
      final data = row['data'] as Map<String, dynamic>;
      final want = jsonEncode(row['expect']);
      final got = jsonEncode(_mine(DictionaryEntry.fromJson(data)));
      if (want != got) bad.add('${data['id']} ${data['headword']}\n  เว็บ: $want\n  แอป: $got');
    }
    if (bad.isNotEmpty) {
      fail('ไม่ตรงเว็บ ${bad.length}/${lines.length} รายการ\n${bad.take(8).join('\n')}');
    }
  });

  test('thaiDigits · fw · cleanNote', () {
    expect(thaiDigits(21), '๒๑');
    expect(fw('หน้า ４３'), 'หน้า ๔๓');
    expect(cleanNote(' ก  ข | ก ข |ค'), 'ก ข | ค');
  });
}
