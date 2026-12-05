import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puridict/models/dictionary_entry.dart';
import 'package:puridict/services/report_service.dart';
import 'package:puridict/theme/app_theme.dart';
import 'package:puridict/widgets/report_sheet.dart';

DictionaryEntry _entry(String w) =>
    DictionaryEntry.fromJson(jsonDecode(File('test/fixtures/entry_$w.json').readAsStringSync()));

Future<void> _pump(WidgetTester tester, ReportSender sender) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: ReportSheet(entry: _entry('อาโรเปตฺวา'), sender: sender)),
  ));
}

Future<void> _golden(String name) async {
  final g = Platform.environment['DB_GOLDEN'];
  if (g != null) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$g-$name.png'));
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Sarabun')
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Bold.ttf'));
    await loader.load();
  });

  test('ตัวรายงาน: book 90 + id รายการ + ช่องชื่อเดียวกับเว็บ', () {
    final e = _entry('อาโรเปตฺวา');
    final p = ReportService.payload(e, category: 'thai', suggestion: '  ยกขึ้น  ', note: '');
    expect(p['book'], 90);
    expect(p['pali_id'], e.id);
    expect(p['pali_id'], startsWith('v14-'));
    expect(p['page'], greaterThan(0));
    expect(p['row_kind'], 'dict');
    expect(p['category'], 'thai');
    expect(p['word'], 'อาโรเปตฺวา');
    expect(p['suggestion'], 'ยกขึ้น');
    expect(p['snapshot_thai'], contains(e.glossTh));
    expect(ReportService.categories.keys, ['pali', 'thai', 'gloss', 'other']);
    expect(ReportService.endpoint.toString(),
        'https://thunder.purivaro.com/page/dhammabot/api/mobile/report_issue.php');
  });

  testWidgets('ส่งเปล่าไม่ได้ · ส่งแล้วขึ้นขอบคุณ', (tester) async {
    final sent = <Map<String, dynamic>>[];
    await _pump(tester, (b) async {
      sent.add(b);
      return null;
    });
    await tester.tap(find.byKey(const Key('report-send')));
    await tester.pump();
    expect(find.textContaining('ก่อนส่ง'), findsOneWidget);
    expect(sent, isEmpty);
    await _golden('report-warn');

    await tester.tap(find.text('ตัวสะกดบาลี / หัวคำ'));
    await tester.enterText(find.byKey(const Key('report-note')), 'หนังสือหน้า ๒๒');
    await tester.tap(find.byKey(const Key('report-send')));
    await tester.pumpAndSettle();
    expect(sent.single['category'], 'pali');
    expect(sent.single['note'], 'หนังสือหน้า ๒๒');
    expect(find.text('ได้รับแล้ว ขออนุโมทนา'), findsOneWidget);
    await _golden('report-done');
  });

  testWidgets('ส่งไม่สำเร็จ → บอกเหตุ ไม่ปิดแผ่น', (tester) async {
    await _pump(tester, (b) async => ReportService.networkError);
    await tester.enterText(find.byKey(const Key('report-suggestion')), 'ยกขึ้น');
    await tester.tap(find.byKey(const Key('report-send')));
    await tester.pumpAndSettle();
    expect(find.text(ReportService.networkError), findsOneWidget);
    expect(find.text('ได้รับแล้ว ขออนุโมทนา'), findsNothing);
  });
}
