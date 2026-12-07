import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:puridict/main.dart' as app;

/// การ์ดแบบใหม่ในแอปจริง (ฐานข้อมูลจริง · โหลดฐานกิริยาจากเน็ตจริง) + เก็บภาพไว้ตรวจด้วยตา
///
/// รัน: flutter drive --driver=test_driver/integration_test.dart \
///        --target=integration_test/card_flow_test.dart -d <simulator>
/// ภาพไปที่ build/screenshots/card-*.png
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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

  Future<void> search(WidgetTester tester, String word) async {
    await tester.enterText(find.byType(TextField).first, word);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('search-go')));
    await pumpFor(tester, 4000);
  }

  Future<void> waitFor(WidgetTester tester, Finder f, {int seconds = 20}) async {
    for (var i = 0; i < seconds * 4; i++) {
      if (f.evaluate().isNotEmpty) return;
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  testWidgets('การ์ดแบบใหม่: เปิดรายละเอียด · ฐานกิริยาออนไลน์ · ดาว · แจ้งคำผิด · คำที่เกี่ยวข้อง', (tester) async {
    app.main();
    await waitReady(tester);
    await binding.convertFlutterSurfaceToImage();

    await search(tester, 'อาโรเปตฺวา');
    await binding.takeScreenshot('card-1-results');

    // เปิดรายละเอียดของการ์ดแรก
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded).first);
    await pumpFor(tester, 500);
    expect(find.byKey(const Key('sec-structure')), findsWidgets);
    expect(find.byKey(const Key('sec-ops')), findsWidgets);

    // ฐานกิริยาโหลดจากเซิร์ฟเวอร์จริง
    await waitFor(tester, find.text('ฐานกิริยา · หมวดธาตุ'));
    expect(find.text('ฐานกิริยา · หมวดธาตุ'), findsOneWidget, reason: 'โหลดฐานกิริยาจากเน็ตไม่สำเร็จ');
    await binding.takeScreenshot('card-2-open-top');

    await tester.scrollUntilVisible(find.byKey(const Key('report-open')).first, 200,
        scrollable: find.byType(Scrollable).first);
    await pumpFor(tester, 500);
    await binding.takeScreenshot('card-3-open-bottom');

    // ดาว: บันทึกคำแล้วไอคอนเปลี่ยน → กดซ้ำเพื่อคืนค่าเดิม
    final star = find.byIcon(Icons.star_outline_rounded).first;
    await tester.ensureVisible(star);
    await tester.tap(star);
    await pumpFor(tester, 750);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    await binding.takeScreenshot('card-4-starred');
    await tester.tap(find.byIcon(Icons.star_rounded).first);
    await pumpFor(tester, 750);

    // แจ้งคำผิด เปิดแผง แล้วยกเลิก (ไม่ส่งจริง)
    await tester.ensureVisible(find.byKey(const Key('report-open')).first);
    await tester.tap(find.byKey(const Key('report-open')).first);
    await pumpFor(tester, 1000);
    expect(find.text('ผิดตรงไหน'), findsOneWidget);
    await binding.takeScreenshot('card-5-report-sheet');
    await tester.tap(find.text('ยกเลิก'));
    await pumpFor(tester, 1000);
    expect(find.text('ผิดตรงไหน'), findsNothing);

    // แตะคำในส่วนนามกิตก์จากธาตุนี้ → ค้นคำนั้น
    final chip = find.text('อาโรปนํ').first;
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await pumpFor(tester, 4000);
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller?.text, 'อาโรปนํ');
    await binding.takeScreenshot('card-6-chip-search');
  });
}
