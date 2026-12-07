import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:puridict/models/dictionary_entry.dart';
import 'package:puridict/services/dictionary_service.dart';
import 'package:puridict/theme/app_theme.dart';
import 'package:puridict/widgets/dictionary_card.dart';

/// การ์ดใช้แค่ isFavorite / toggleFavorite — ไม่ต้องเปิดฐานจริง
class _FakeService extends ChangeNotifier implements DictionaryService {
  @override
  bool isFavorite(DictionaryEntry entry) => false;
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

DictionaryEntry _e(int? idx, String gloss) => DictionaryEntry.fromJson({
      'id': 'v14-$idx',
      'headword': 'อาโรเปตฺวา',
      'homonym_index': idx,
      'gloss_th': gloss,
    });

Widget _wrap(List<Widget> cards) => ChangeNotifierProvider<DictionaryService>(
      create: (_) => _FakeService(),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: SingleChildScrollView(child: Column(children: cards))),
      ),
    );

void main() {
  setUpAll(() async {
    final loader = FontLoader('Sarabun')
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Sarabun-Bold.ttf'));
    await loader.load();
  });

  testWidgets('หลายความหมาย → ติดเลขข้อ ๑ ๒ และบอกจำนวนข้อ', (tester) async {
    await tester.pumpWidget(_wrap([
      DictionaryCard(entry: _e(1, 'ยกขึ้นแล้ว'), fontSize: 1.0, homonymTotal: 2, isTopResult: true),
      DictionaryCard(entry: _e(2, 'ยัง...ให้ยกขึ้นแล้ว'), fontSize: 1.0, homonymTotal: 2),
    ]));
    expect(find.text('๑'), findsOneWidget);
    expect(find.text('๒'), findsOneWidget);
    expect(find.text('ข้อ ๑ จาก ๒ ความหมาย'), findsOneWidget);
    expect(find.text('ข้อ ๒ จาก ๒ ความหมาย'), findsOneWidget);
    // วงเลขต้องเล็กพอดีเลข อยู่ท้ายหัวคำ — ไม่ขยายเต็มความกว้างการ์ด
    for (final el in find.ancestor(of: find.text('๑'), matching: find.byType(Tooltip)).evaluate()) {
      expect((el.renderObject as RenderBox).size.width, lessThan(40));
    }
    if (Platform.environment['HN_GOLDEN'] != null) {
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(Platform.environment['HN_GOLDEN']!));
    }
  });

  testWidgets('ความหมายเดียว → ไม่ติดเลข', (tester) async {
    await tester.pumpWidget(_wrap([
      DictionaryCard(entry: _e(1, 'ยกขึ้นแล้ว'), fontSize: 1.0, homonymTotal: 1),
    ]));
    expect(find.text('๑'), findsNothing);
    expect(find.textContaining('จาก'), findsNothing); // ความหมายเดียว ไม่บอกจำนวนข้อ
    expect(find.text('ยกขึ้นแล้ว'), findsOneWidget);
  });
}
