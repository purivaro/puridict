import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// ฐานกิริยา · หมวดธาตุ + วิธีทำตัวตามขั้นตอน — ดึงจาก API ของเว็บตัวเดียวกับหน้าเว็บ PuriDict
/// (thunder.purivaro.com/page/dict/api/dhatu_base.php · ที่มา: หนังสือ PaliDict)
///
/// ข้อมูลส่วนนี้อยู่บนเซิร์ฟเวอร์เท่านั้น — ไม่ได้ฝังมากับแอป จึงต้องต่ออินเทอร์เน็ต
/// ส่วนอื่นของการ์ดยังทำงานออฟไลน์ได้เหมือนเดิม
class DhatuBaseResult {
  /// ฐานกิริยา (data) — null เมื่อไม่พบธาตุนี้ในหนังสือ
  final Map<String, dynamic>? base;

  /// วิธีทำตัวตามขั้นตอน (steps) — null เมื่อหนังสือไม่มีขั้นตอนของรูปนี้
  final Map<String, dynamic>? steps;

  const DhatuBaseResult({this.base, this.steps});

  bool get isEmpty => base == null && steps == null;
}

class DhatuBaseService {
  DhatuBaseService._();

  static const _host = 'thunder.purivaro.com';
  static const _path = '/page/dict/api/dhatu_base.php';
  static const _timeout = Duration(seconds: 10);

  /// แคชในหน่วยความจำ — เปิดการ์ดเดิมซ้ำไม่ต้องโหลดใหม่ (ผลที่ล้มไม่เก็บ ให้ลองใหม่ได้)
  static final Map<String, Future<DhatuBaseResult>> _cache = {};

  static String _key(String root, List<String> prefixes, String word, List<String> paccaya) =>
      '$root|${prefixes.join(',')}|$word|${paccaya.join(',')}';

  /// ปัจจัยของคำ — เอาคำแรก ("เณ ปัจจัยในกัตตุวาจก" → เณ) ไม่ซ้ำ
  static List<String> cleanPaccaya(List<String> paccaya) {
    final out = <String>[];
    for (final p in paccaya) {
      final w = p.trim().split(RegExp(r'\s+')).first;
      if (w.isNotEmpty && !out.contains(w)) out.add(w);
    }
    return out;
  }

  /// เซิร์ฟเวอร์เลือกฐานที่ตรงกับปัจจัยของคำให้ (Lexicon::basesForPaccaya — กติกาอยู่ที่เดียวกับเว็บ)
  /// อาโรเปตฺวา ลง เณ → ได้แค่ อาโรเป ไม่มี อาโรปย ของ ณย
  @visibleForTesting
  static Uri uriFor(String root, List<String> prefixes, String word, List<String> paccaya) =>
      Uri.https(_host, _path, {
        'root': root,
        'prefixes': prefixes.join(','),
        'word': word,
        'paccaya': cleanPaccaya(paccaya).join(','),
      });

  /// แปลงคำตอบของ API เป็นผล — success ไม่ใช่ true = ไม่พบ (ว่าง)
  static DhatuBaseResult fromResponse(dynamic j) {
    if (j is! Map || j['success'] != true) return const DhatuBaseResult();
    return DhatuBaseResult(
      base: j['data'] is Map ? Map<String, dynamic>.from(j['data'] as Map) : null,
      steps: j['steps'] is Map ? Map<String, dynamic>.from(j['steps'] as Map) : null,
    );
  }

  /// ใส่ผลไว้ล่วงหน้า (เทสต์ไม่มีเน็ต)
  @visibleForTesting
  static void debugSeed(String root, List<String> prefixes, String word, DhatuBaseResult r,
          {List<String> paccaya = const []}) =>
      _cache[_key(root, prefixes, word, cleanPaccaya(paccaya))] = Future.value(r);

  @visibleForTesting
  static void debugSeedError(String root, List<String> prefixes, String word,
      {List<String> paccaya = const []}) {
    final f = Future<DhatuBaseResult>.error(Exception('offline'));
    f.catchError((_) => const DhatuBaseResult()); // กัน unhandled — ผู้รอจริงยังได้ error
    _cache[_key(root, prefixes, word, cleanPaccaya(paccaya))] = f;
  }

  static Future<DhatuBaseResult> fetch({
    required String root,
    List<String> prefixes = const [],
    String word = '',
    List<String> paccaya = const [],
  }) {
    final key = _key(root, prefixes, word, cleanPaccaya(paccaya));
    return _cache.putIfAbsent(key, () async {
      try {
        final uri = uriFor(root, prefixes, word, paccaya);
        final resp = await http.get(uri).timeout(_timeout);
        if (resp.statusCode != 200) {
          throw Exception('HTTP ${resp.statusCode}');
        }
        return fromResponse(jsonDecode(utf8.decode(resp.bodyBytes)));
      } catch (e) {
        _cache.remove(key);
        rethrow;
      }
    });
  }
}
