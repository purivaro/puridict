// หน้าหลักต้องไม่ล้น (แถบลายเหลือง-ดำ) บนจอเล็ก ตัวอักษรขยาย และตอนแป้นพิมพ์ขึ้น
// เดิมแถว [ธรรมบท][บาลี-ไทย][ไทย-บาลี][มังคลัตถ] เบียดจนล้นบนมือถือเล็ก (หลวงพี่ทัก ๗ ธ.ค. ๖๙)
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:puridict/models/dictionary_entry.dart';
import 'package:puridict/screens/home_screen.dart';
import 'package:puridict/services/dictionary_service.dart';
import 'package:puridict/theme/app_theme.dart';
import 'package:puridict/theme/theme_manager.dart';

class _Svc extends ChangeNotifier implements DictionaryService {
  _Svc({this.searchPerformed = false, this.filteredEntries = const [], this.recentSearches = const []});
  @override
  final bool searchPerformed;
  @override
  final List<DictionaryEntry> filteredEntries;
  @override
  final List<String> recentSearches;
  @override
  bool get loading => false;
  @override
  String? get error => null;
  @override
  String get book => 'dhammapada';
  @override
  String get dictionaryType => 'paliThai';
  @override
  bool get showRecentSearches => false;
  @override
  List<DictionaryEntry> get favorites => const [];
  @override
  String get searchQuery => searchPerformed ? 'อาโรเปตฺวา' : '';
  @override
  DataUpdateStatus get updateStatus => DataUpdateStatus.idle;
  @override
  double get fontSize => 1.2;
  @override
  bool isFavorite(DictionaryEntry entry) => false;
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

DictionaryEntry _entry() => DictionaryEntry.fromJson(
    jsonDecode(File('test/fixtures/entry_อาโรเปตฺวา.json').readAsStringSync()) as Map<String, dynamic>);

Future<void> _pump(WidgetTester tester, DictionaryService svc,
    {required double w, required double h, double scale = 1.0, double keyboard = 0, bool dark = false}) async {
  tester.view.physicalSize = Size(w * 3, h * 3);
  tester.view.devicePixelRatio = 3;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
  tester.view.padding = const FakeViewPadding(top: 47 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<DictionaryService>.value(value: svc),
      Provider<ThemeManager>.value(value: ThemeManager(isDarkMode: dark, toggleTheme: () {})),
    ],
    child: MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: const HomeScreen(),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Sarabun')
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Bold.ttf'));
    await loader.load();
  });

  for (final w in [320.0, 375.0, 393.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('หน้าแรก กว้าง $w ตัวอักษร ×$scale ไม่ล้น', (tester) async {
        await _pump(tester, _Svc(recentSearches: const ['ธมฺม', 'อาโรเปตฺวา']), w: w, h: 760, scale: scale);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('book-mungkala')), findsOneWidget);
        expect(find.byKey(const Key('dir-thaiPali')), findsOneWidget);
        final g = Platform.environment['HOME_SHOTS'];
        if (g != null && scale == 1.0 && w == 320) {
          await expectLater(find.byType(HomeScreen), matchesGoldenFile(Uri.file('$g/home-320-idle.png')));
        }
        // ช่องพิมพ์ต้องกว้างพอ แม้จอเล็กสุด
        expect(tester.getSize(find.byType(TextField)).width, greaterThan(140));
      });
      testWidgets('ผลค้น กว้าง $w ตัวอักษร ×$scale ไม่ล้น', (tester) async {
        await _pump(tester, _Svc(searchPerformed: true, filteredEntries: [_entry()]), w: w, h: 760, scale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('พบ ๑ รายการ'), findsOneWidget);
        final g = Platform.environment['HOME_SHOTS'];
        if (g != null && w == 320) {
          await expectLater(find.byType(HomeScreen), matchesGoldenFile(Uri.file('$g/home-320-results-$scale.png')));
        }
      });
    }
  }

  testWidgets('จอเล็ก 320×568 แป้นพิมพ์ขึ้น ไม่ล้น', (tester) async {
    await _pump(tester, _Svc(recentSearches: const ['ธมฺม']), w: 320, h: 568, keyboard: 260);
    expect(tester.takeException(), isNull);
    await _pump(tester, _Svc(searchPerformed: true, filteredEntries: [_entry()]), w: 320, h: 568, keyboard: 260);
    expect(tester.takeException(), isNull);
  });

  testWidgets('โหมดมืด กว้าง 320 ไม่ล้น', (tester) async {
    await _pump(tester, _Svc(), w: 320, h: 700, dark: true);
    expect(tester.takeException(), isNull);
  });
}
