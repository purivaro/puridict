import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/dictionary_entry.dart';

/// แจ้งคำผิดของรายการพจนานุกรม → content_reports บนเว็บบาลีธันเดอร์ (API เดียวกับเว็บ PuriDict)
/// book = 90 = พจนานุกรม PuriDict · pali_id = id รายการ (v14-… / v58-…)
/// บอทของหลวงพี่ตรวจกับหนังสือต้นฉบับ แล้วแก้ข้อมูลให้ (แอปได้ข้อมูลใหม่ผ่านการอัปเดตข้อมูลออนไลน์)
class ReportService {
  static const int dictBook = 90;
  static final Uri endpoint =
      Uri.https('thunder.purivaro.com', '/page/dhammabot/api/mobile/report_issue.php');
  static const Duration _timeout = Duration(seconds: 15);

  /// หัวข้อ → category ของ API (ชุดเดียวกับเว็บ)
  static const Map<String, String> categories = {
    'pali': 'ตัวสะกดบาลี / หัวคำ',
    'thai': 'ความหมาย',
    'gloss': 'ธาตุ · ปัจจัย · โครงสร้างคำ',
    'other': 'อื่น ๆ',
  };

  static const Map<String, String> _errors = {
    'too_many_reports': 'แจ้งเข้ามาถี่เกินไป ขอให้รอสักครู่แล้วส่งใหม่อีกครั้ง',
    'invalid_place': 'ไม่พบรายการนี้ในพจนานุกรมบนเว็บ ลองอัปเดตข้อมูลแล้วแจ้งอีกครั้ง',
    'invalid_category': 'เลือกหัวข้อที่ผิดก่อนส่ง',
  };
  static const String networkError = 'ส่งไม่สำเร็จ ตรวจการเชื่อมต่ออินเทอร์เน็ตแล้วลองอีกครั้ง';

  static String _platform() {
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'iOS';
    if (defaultTargetPlatform == TargetPlatform.android) return 'Android';
    if (defaultTargetPlatform == TargetPlatform.macOS) return 'macOS';
    return '';
  }

  static Map<String, dynamic> payload(
    DictionaryEntry e, {
    required String category,
    String suggestion = '',
    String note = '',
  }) {
    final thai = [e.glossTh, e.meaningsOriginal ?? '']
        .where((s) => s.trim().isNotEmpty)
        .join('\n— ต้นฉบับ: ');
    final os = _platform();
    return {
      'book': dictBook,
      'page': (e.source.page ?? 0) > 0 ? e.source.page : 1,
      'page_label': 'PuriDict',
      'pali_id': e.id,
      'row_kind': 'dict',
      'category': category,
      'word': e.headword,
      'suggestion': suggestion.trim(),
      'note': note.trim(),
      'snapshot_pali': e.headword,
      'snapshot_thai': thai,
      'device': 'แอป PuriDict${os.isEmpty ? '' : ' · $os'}',
      'app_version': 'puridict app',
    };
  }

  /// null = ส่งสำเร็จ · ไม่งั้นคืนข้อความผิดพลาดภาษาไทย
  static Future<String?> send(Map<String, dynamic> body, {http.Client? client}) async {
    final c = client ?? http.Client();
    try {
      final resp = await c
          .post(endpoint,
              headers: {'Content-Type': 'application/json'}, body: jsonEncode(body))
          .timeout(_timeout);
      Map<String, dynamic> data = const {};
      try {
        data = jsonDecode(resp.body) as Map<String, dynamic>;
      } catch (_) {}
      if (resp.statusCode == 200 && data['ok'] == true) return null;
      return _errors[data['error']] ?? networkError;
    } catch (_) {
      return networkError;
    } finally {
      if (client == null) c.close();
    }
  }
}
