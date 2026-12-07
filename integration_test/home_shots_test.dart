import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:puridict/main.dart' as app;

/// ภาพหน้าหลักทุกสถานะ (แอปจริง) ไว้ตรวจด้วยตาตอนปรับดีไซน์ — ไม่ได้ assert อะไรมาก
///
/// รัน: flutter drive --driver=test_driver/integration_test.dart \
///        --target=integration_test/home_shots_test.dart -d <simulator> --dart-define=SHOT=after
/// ภาพไปที่ build/screenshots/home-<SHOT>-*.png
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const tag = String.fromEnvironment('SHOT', defaultValue: 'x');

  Future<void> pumpFor(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 250) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> waitReady(WidgetTester tester) async {
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      final ready = find.byType(TextField).evaluate().isNotEmpty &&
          find.textContaining('ฐานข้อมูล').evaluate().isEmpty &&
          find.byType(CircularProgressIndicator).evaluate().isEmpty;
      if (ready) return;
    }
    fail('แอพไม่พร้อม');
  }

  Future<void> shot(String name) => binding.takeScreenshot('home-$tag-$name');

  Future<void> search(WidgetTester tester, String word) async {
    // ต้องแตะช่องก่อน — ไม่มี focus แล้ว enterText ไม่เข้า (ช่องยังเป็นคำเก่า)
    await tester.tap(find.byType(TextField).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).first, word);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await pumpFor(tester, 3000);
  }

  testWidgets('ภาพหน้าหลัก', (tester) async {
    app.main();
    await waitReady(tester);
    await binding.convertFlutterSurfaceToImage();
    await pumpFor(tester, 500);
    await shot('1-idle');

    await search(tester, 'ธมฺม');
    await shot('2-results');

    await search(tester, 'พุทฺธสฺส');
    await shot('3-inflected');

    await search(tester, 'กขฅฆ');
    await shot('4-notfound');

    await tester.tap(find.byKey(const Key('book-mungkala')));
    await pumpFor(tester, 2000);
    await search(tester, 'มงฺคลํ');
    await shot('5-mungkala');

    // กลับหน้าแรก (มีค้นล่าสุดแล้ว) แล้วดูโหมดมืด
    await tester.tap(find.byKey(const Key('book-dhammapada')));
    await pumpFor(tester, 1500);
    await tester.tap(find.byTooltip('ล้างคำค้น'));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await pumpFor(tester, 1000);
    await shot('6-idle-recent');

    await tester.tap(find.byTooltip('โหมดมืด'));
    await pumpFor(tester, 1000);
    FocusManager.instance.primaryFocus?.unfocus();
    await pumpFor(tester, 800);
    await shot('7-idle-dark');
    await search(tester, 'อาโรเปตฺวา');
    await shot('8-results-dark');
    await tester.tap(find.byTooltip('โหมดสว่าง'));
    await pumpFor(tester, 500);
  });
}
