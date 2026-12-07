// ภาพการ์ดพจนานุกรมจากข้อมูลจริง — ใช้ตอนปรับดีไซน์ ไม่ใช่เทสต์ปกติ (ไม่ตั้ง SHOTS_DIR = ข้าม)
//
//   SHOTS_DIR=<โฟลเดอร์ที่มี <หัวคำ>.json = data_json จาก combined.sqlite> \
//   SHOTS_OUT=<โฟลเดอร์เก็บภาพ> flutter test test/card_shots_test.dart --update-goldens
//
// ได้ภาพ <หัวคำ>-closed.png · <หัวคำ>-open.png · <หัวคำ>-open-dark.png ความกว้าง 390 (แบบ iPhone)
// ตัวเลือก: SHOTS_W=320 (จอแคบ) · SHOTS_FS=1.4 (ตัวอักษรใหญ่)
// คำที่มี test/fixtures/dhatu_<หัวคำ>.json จะได้ส่วนฐานกิริยา/ตารางทำตัว (ข้อมูลที่บันทึกจากเว็บ) แทนข้อความ "ต้องต่อเน็ต"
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

class _FakeService extends ChangeNotifier implements DictionaryService {
  @override
  bool isFavorite(DictionaryEntry entry) => false;
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

final _dir = Platform.environment['SHOTS_DIR'];
final _out = Platform.environment['SHOTS_OUT'];
final _w = double.tryParse(Platform.environment['SHOTS_W'] ?? '') ?? 390;
final _fs = double.tryParse(Platform.environment['SHOTS_FS'] ?? '') ?? 1.0;

Future<void> _shot(WidgetTester tester, DictionaryEntry e, String name,
    {required bool open, bool dark = false, void Function()? seed}) async {
  seed?.call();
  tester.view.physicalSize = Size(_w * 2, 6000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ChangeNotifierProvider<DictionaryService>.value(
    value: _FakeService(),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: RepaintBoundary(
            key: const Key('shot'),
            child: Container(
              color: dark ? AppTheme.darkTheme.scaffoldBackgroundColor : AppTheme.lightTheme.scaffoldBackgroundColor,
              padding: const EdgeInsets.all(16),
              child: DictionaryCard(entry: e, fontSize: _fs, isTopResult: true),
            ),
          ),
        ),
      ),
    ),
  ));
  if (open) {
    final t = find.byIcon(Icons.keyboard_arrow_down_rounded);
    if (t.evaluate().isNotEmpty) await tester.tap(t.first);
  }
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
  await expectLater(find.byKey(const Key('shot')), matchesGoldenFile(Uri.file('$_out/$name.png')));
}

void main() {
  if (_dir == null || _out == null) {
    test('ข้าม (ไม่ได้ตั้ง SHOTS_DIR/SHOTS_OUT)', () {});
    return;
  }
  setUpAll(() async {
    final sarabun = FontLoader('Sarabun')
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Bold.ttf'));
    await sarabun.load();
    final root = Platform.environment['FLUTTER_ROOT'] ?? '/Users/purivaro/Dev/Flutters/flutter';
    final icons = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
    await icons.load();
  });
  final files = Directory(_dir!).listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final name = f.uri.pathSegments.last.replaceAll('.json', '');
    final e = DictionaryEntry.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
    final dhatu = File('test/fixtures/dhatu_$name.json');
    void Function()? seed;
    if (dhatu.existsSync()) {
      seed = () {
      final comps = e.etymology?.components ?? const <EtymologyComponent>[];
      final root = e.etymology?.verbRoot?.trim().isNotEmpty == true
          ? e.etymology!.verbRoot!.trim()
          : comps.firstWhere((c) => c.role == 'ธาตุ').part!.trim();
      DhatuBaseService.debugSeed(
          root,
          [for (final c in comps) if (c.role == 'บทหน้า' && (c.part ?? '').isNotEmpty) c.part!],
          e.headword,
          DhatuBaseService.fromResponse(jsonDecode(dhatu.readAsStringSync())),
          paccaya: [
            for (final c in comps) if (c.role == 'ปัจจัย' && (c.part ?? '').isNotEmpty) c.part!,
            ...?e.etymology?.paccaya,
          ]);
      };
    }
    testWidgets('$name ปิด', (t) => _shot(t, e, '$name-closed', open: false, seed: seed));
    testWidgets('$name เปิด', (t) => _shot(t, e, '$name-open', open: true, seed: seed));
    testWidgets('$name เปิด มืด', (t) => _shot(t, e, '$name-open-dark', open: true, dark: true, seed: seed));
  }
}
