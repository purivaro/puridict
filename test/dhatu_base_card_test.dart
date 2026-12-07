import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:puridict/models/dictionary_entry.dart';
import 'package:puridict/services/dhatu_base_service.dart';
import 'package:puridict/services/dictionary_service.dart';
import 'package:puridict/theme/app_theme.dart';
import 'package:puridict/widgets/dictionary_card.dart';

/// การ์ดใช้แค่ isFavorite / toggleFavorite / ค้นคำ — ไม่ต้องเปิดฐานจริง
class _FakeService extends ChangeNotifier implements DictionaryService {
  final searched = <String>[];
  @override
  bool isFavorite(DictionaryEntry entry) => false;
  @override
  void setSearchQuery(String q) => searched.add(q);
  @override
  Future<void> performSearch() async {}
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

DictionaryEntry _entry(String w) =>
    DictionaryEntry.fromJson(jsonDecode(File('test/fixtures/entry_$w.json').readAsStringSync()));
DhatuBaseResult _dhatu(String w) => DhatuBaseService.fromResponse(
    jsonDecode(File('test/fixtures/dhatu_$w.json').readAsStringSync()));

Future<_FakeService> _pump(WidgetTester tester, DictionaryEntry e, {bool dark = false}) async {
  final svc = _FakeService();
  tester.view.physicalSize = const Size(1170, 3600);
  tester.view.devicePixelRatio = 3;
  await tester.pumpWidget(ChangeNotifierProvider<DictionaryService>.value(
    value: svc,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: Scaffold(
          body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: DictionaryCard(entry: e, fontSize: 1.0))),
    ),
  ));
  // เปิดรายละเอียด (ปุ่มลูกศรมุมการ์ด)
  await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded).first);
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  return svc;
}

/// ปัจจัยของคำตามที่การ์ดส่งไป (ชิ้น role = ปัจจัย + etymology.paccaya)
List<String> _pac(String w) {
  final e = _entry(w).etymology;
  return [
    for (final c in e?.components ?? const <EtymologyComponent>[])
      if (c.role == 'ปัจจัย' && (c.part ?? '').isNotEmpty) c.part!,
    ...?e?.paccaya,
  ];
}

void main() {
  test('ส่งปัจจัยของคำ (คำแรก) ให้เซิร์ฟเวอร์เลือกฐาน', () {
    expect(DhatuBaseService.cleanPaccaya(['เณ', 'ตฺวา', 'เณ ปัจจัยในกัตตุวาจก', ' ', 'ตฺวา ปัจจัย']),
        ['เณ', 'ตฺวา']);
    final u = DhatuBaseService.uriFor('รุป', ['อา'], 'อาโรเปตฺวา', ['เณ ปัจจัยในกัตตุวาจก', 'ตฺวา']);
    expect(u.host, 'thunder.purivaro.com');
    expect(u.queryParameters['paccaya'], 'เณ,ตฺวา');
    expect(u.queryParameters['prefixes'], 'อา');
  });

  setUpAll(() async {
    final loader = FontLoader('Sarabun')
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Bold.ttf'));
    await loader.load();
  });

  testWidgets('คจฺฉติ: วิธีทำตัว + ฐานกิริยา · กดนามกิตก์แล้วค้นคำนั้น', (tester) async {
    DhatuBaseService.debugSeed('คม', const [], 'คจฺฉติ', _dhatu('คจฺฉติ'), paccaya: _pac('คจฺฉติ'));
    final svc = await _pump(tester, _entry('คจฺฉติ'));
    expect(find.text('ทำตัวกิริยาศัพท์ ตามขั้นตอน (ตาราง)'), findsOneWidget);
    expect(find.text('ฐานกิริยา · หมวดธาตุ'), findsOneWidget);
    expect(find.text('แปลงที่สุดธาตุ'), findsOneWidget);
    expect(find.byKey(const Key('report-open')), findsOneWidget);   // ปุ่มแจ้งคำผิดท้ายรายละเอียด
    final g = Platform.environment['DB_GOLDEN'];
    if (g != null) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$g-gacchati.png'));
    await tester.ensureVisible(find.text('คมิตา').first);
    await tester.tap(find.text('คมิตา').first);
    expect(svc.searched, ['คมิตา']);
  });

  testWidgets('อาโรเปตฺวา: มีฐานกิริยา ไม่มีขั้นตอน (หนังสือไม่มี)', (tester) async {
    DhatuBaseService.debugSeed('รุป', const ['อา'], 'อาโรเปตฺวา', _dhatu('อาโรเปตฺวา'),
        paccaya: const ['เณ', 'ตฺวา']);
    await _pump(tester, _entry('อาโรเปตฺวา'), dark: true);
    expect(find.text('ฐานกิริยา · หมวดธาตุ'), findsOneWidget);
    expect(find.text('ทำตัวกิริยาศัพท์ ตามขั้นตอน (ตาราง)'), findsNothing);
    // ลง เณ → แสดงเฉพาะฐาน อาโรเป ไม่แสดง อาโรปย ของ ณย
    expect(find.textContaining('อาโรเป', findRichText: true), findsWidgets);
    expect(find.textContaining('อาโรปย', findRichText: true), findsNothing);
    final g = Platform.environment['DB_GOLDEN'];
    if (g != null) await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$g-aropetva-dark.png'));
  });

  testWidgets('ไม่มีเน็ต: บอกและแตะลองใหม่ได้', (tester) async {
    final j = jsonDecode(File('test/fixtures/entry_อาโรเปตฺวา.json').readAsStringSync()) as Map<String, dynamic>;
    j['headword'] = 'อาโรเปตฺวา-offline';
    DhatuBaseService.debugSeedError('รุป', const ['อา'], 'อาโรเปตฺวา-offline',
        paccaya: const ['เณ', 'ตฺวา']);
    await _pump(tester, DictionaryEntry.fromJson(j));
    expect(find.textContaining('ต้องต่ออินเทอร์เน็ต'), findsOneWidget);
    expect(find.text('ฐานกิริยา · หมวดธาตุ'), findsNothing);
  });
}
