// ตรรกะแสดงผลรายละเอียดคำ — ยกจากหน้าเว็บ /dict/ (pali-thunder: pali/page/dict/js/dict-app.js) ทีละบรรทัด
// ทุกอย่างตัด/เลือกจากข้อความเดิมของพจนานุกรม ไม่แต่งคำบาลีเพิ่ม
// แก้ที่นี่ต้องตรงกับเว็บเสมอ — เทสต์ test/entry_view_test.dart เทียบผลกับฟังก์ชันจริงของเว็บ
import 'package:puridict/models/dictionary_entry.dart';

const _th = '๐๑๒๓๔๕๖๗๘๙';

/// เลขอารบิก → เลขไทย
String thaiDigits(Object? n) =>
    (n ?? '').toString().replaceAllMapped(RegExp(r'\d'), (m) => _th[int.parse(m[0]!)]);

/// เลขเต็มความกว้าง (４３) ที่ติดมาจากการถอดหนังสือ → เลขไทย
String fw(String? t) => (t ?? '')
    .replaceAllMapped(RegExp('[０-９]'), (m) => _th[m[0]!.codeUnitAt(0) - 0xff10]);

/// หมายเหตุที่รวมจากสองภาคด้วย " | " และซ้ำกันเอง → เก็บข้อความไม่ซ้ำ
String cleanNote(String? t) {
  final seen = <String>{};
  final out = <String>[];
  for (final x in fw(t).split(RegExp(r'\s*\|\s*'))) {
    final v = x.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (v.isNotEmpty && seen.add(v)) out.add(v);
  }
  return out.join(' | ');
}

class VibPart {
  final String part, name;
  const VibPart(this.part, this.name);
}

class FormSteps {
  List<String> ops = [];
  String result = '';
  String upasagga = '';
  VibPart? vib;
  String ref = '';
}

T? _first<T>(Iterable<T> it) {
  for (final x in it) {
    return x;
  }
  return null;
}

const _ops = r'(?:แล้ว\s*)?(?:แปลง|ลบ|ลง|พฤทธิ|วิการ|รัสสะ|ทีฆะ|ซ้อน|ด้วยอำนาจ|สำเร็จรูป|ได้รูป)';

/// ข้อความเดิมของพจนานุกรม (meanings_original) → ขั้นทำตัว · ถ้อยคำเดิมทุกตัว
FormSteps? formSteps(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  var t = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  final out = FormSteps();
  final ref = RegExp(r'\[([^\]]*หน้า[^\]]*)\]').firstMatch(t);
  if (ref != null) {
    out.ref = ref[1]!.trim();
    t = t.replaceFirst(ref[0]!, ' ').trim();
  }
  final up = RegExp(r'(?:ด้วยอำนาจอุปสัค|อยู่หน้า)\s*แปลว่า\s*([^+]+?)\s*(?:\+|$)').firstMatch(t);
  if (up != null) out.upasagga = up[1]!.trim();
  final vb = RegExp(r'\+\s*(\S+)\s+(\S+?)\s?วิภัตติ').firstMatch(t);
  if (vb != null) out.vib = VibPart(vb[1]!, '${vb[2]!}วิภัตติ');
  // สูตรย่อในวงเล็บ (กร + โอ + อนฺติ …) ไม่ใช่ลำดับส่วนประกอบ
  t = t.replaceAll(RegExp(r'\([^()]*\+[^()]*\)?'), ' ').replaceAll(RegExp(r'\s+'), ' ');
  final resM = RegExp(r'(^|\s)(?:สำเร็จรูป|ได้รูป)').firstMatch(t);
  final resAt = resM?.start ?? -1;
  final plus = t.lastIndexOf('+', resAt < 0 ? t.length : resAt);
  if (plus < 0) return out;
  var tail = t.substring(plus + 1);
  final m = RegExp('(^|\\s)($_ops)(?!อุปสัค)').firstMatch(tail);
  if (m == null) return out;
  tail = tail.substring(m.start + m[1]!.length).replaceFirst(RegExp(r'\s+ดู\s+\S+.*$'), '').trim();
  var segs = tail
      .split(RegExp('\\s(?=$_ops(?!อุปสัค))'))
      .map((s) => s.trim().replaceFirst(RegExp(r'[,，]+$'), ''))
      .where((s) => s.isNotEmpty)
      .toList();
  final ri = segs.indexWhere((s) => RegExp(r'^(?:สำเร็จรูป|ได้รูป)').hasMatch(s));
  if (ri >= 0) {
    // ผลคือคำเดียวหลัง "เป็น" — ข้อความต่อท้าย (แจกเหมือน … เช่น …) มีหัวข้อของมันอยู่แล้ว
    out.result = segs[ri].replaceFirst(RegExp(r'^(?:สำเร็จรูป|ได้รูป)\s*(?:เป็น)?\s*'), '').split(RegExp(r'\s'))[0];
    segs = segs.sublist(0, ri);
  }
  // "ด้วยอำนาจ เณ ปัจจัย" เป็นเงื่อนไขของขั้นถัดไป — รวมเข้าด้วยกัน
  final merged = <String>[];
  for (var i = 0; i < segs.length; i++) {
    if (segs[i].startsWith('ด้วยอำนาจ') &&
        i + 1 < segs.length &&
        !RegExp('\\s$_ops').hasMatch(segs[i].replaceFirst(RegExp('^ด้วยอำนาจ'), ''))) {
      segs[i + 1] = '${segs[i]} ${segs[i + 1]}';
      continue;
    }
    merged.add(segs[i]);
  }
  out.ops = merged;
  return out;
}

/// ข้อความนี้ซ้ำของที่แสดงแล้วทั้งหมดไหม — ทุกคำต้องพบในของที่แสดงแล้ว
/// คำสั้นต้องตรงทั้งคำ · คำยาว (≥ ๖ ตัว) ยอมให้เจอในข้อความที่ไม่เว้นวรรคแบบเดียวกัน
bool _covered(String? text, String? pool) {
  List<String> split(String? t) => (t ?? '')
      .split(RegExp(r'[\s+,;=]+'))
      .map((w) => w.replaceAll(RegExp(r'^[(\["“]+|[)\].;:"”]+$'), ''))
      .where((w) => w.isNotEmpty)
      .toList();
  final words = split(pool).toSet();
  final flat = (pool ?? '').replaceAll(RegExp(r'\s+'), '');
  final toks = split((text ?? '').replaceFirst(RegExp(r'^\s*วิ\.(?:\s*ว่า)?'), ' '));
  return words.isNotEmpty &&
      toks.isNotEmpty &&
      toks.every((t) => words.contains(t) || (t.length >= 6 && flat.contains(t)));
}

/// หมายเหตุซ้ำกับขั้นทำตัว/อ้างอิงที่แสดงแล้ว → ไม่ต้องแสดงอีก
bool noteIsNew(String? note, FormSteps fs) {
  final n = (note ?? '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceFirst(RegExp(r'\s*ดู\s+\S+\s*$'), '')
      .replaceAll(RegExp(r'^\[|\]$'), '')
      .trim();
  if (n.isEmpty) return false;
  final ops = fs.ops.join(' ');
  if (fs.ref.isNotEmpty && n == fs.ref) return false;
  if (ops.isNotEmpty && (ops.contains(n) || fs.ops.every((o) => n.contains(o)))) return false;
  if (ops.isNotEmpty && _covered(n, '$ops สำเร็จรูปเป็น ${fs.result}')) return false;
  return true;
}

/// บทวิเคราะห์ที่เป็นแค่ขั้นทำตัวซ้ำ (กิริยา) → ไม่แสดงซ้ำ
bool vigrahaIsNew(String? vig, FormSteps fs, String shown) {
  String sp(String? t) => (t ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  var rest = sp(vig);
  if (rest.isEmpty) return false;
  if (rest.contains('+') && !rest.contains('=') && _covered(rest, shown)) return false;
  for (final o in fs.ops) {
    rest = rest.split(sp(o)).join(' ');
  }
  if (fs.result.isNotEmpty) {
    rest = rest.replaceFirst(RegExp('(?:สำเร็จรูป|ได้รูป)\\s*(?:เป็น)?\\s*${RegExp.escape(fs.result)}'), ' ');
  }
  return RegExp(r'[^\s,.;:]').hasMatch(rest);
}

/// วิภัตติอาขยาตที่เป็นพหุวจนะแน่นอน — ยืนยันวจนะเมื่อคำแปลประธานตกเครื่องหมาย ท.
const _pluralVib = {'อนฺติ', 'อุํ', 'อึสุ', 'สุํ', 'อนฺตุ', 'เอยฺยุํ', 'สฺสนฺติ', 'สฺสํสุ', 'อนฺเต', 'อนฺตํ', 'สฺสนฺเต'};

/// คำที่ใช้คู่กัน (context เช่น "เช่น ชนา อ. ชน ท.") — บอกว่าเป็นอะไรของคำนี้
class Usage {
  final String label; // ประธาน · ผู้ทำ · ขยาย · ใช้กับ
  final bool eg; // ขึ้นต้นด้วย "เช่น"
  final String pali;
  final String th;
  final String gram; // บุรุษ + วจนะ (เฉพาะประธานของกิริยา)
  const Usage(this.label, this.eg, this.pali, this.th, this.gram);
}

Usage? usage(DictionaryEntry e, [String? vib]) {
  var c = (e.context ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (c.isEmpty) return null;
  final eg = RegExp(r'^เช่น\s').hasMatch(c);
  c = c
      .replaceFirst(RegExp(r'^(?:เช่น|ใช้กับ)\s*'), '')
      .replaceFirstMapped(RegExp(r'^\((.*)\)$'), (m) => m[1]!)
      .trim();
  final pos = e.pos.join(' ');
  final verb = RegExp(r'(^|\s)ก\.').hasMatch(pos);
  final adj = RegExp(r'(^|\s)ว\.').hasMatch(pos);
  var pali = c, th = '';
  RegExpMatch? m;
  if ((m = RegExp(r'^(.*?)\s*(?:^|\s)อ\.\s*(.+)$').firstMatch(c)) != null) {
    pali = m![1]!;
    th = 'อ. ${m[2]!}';
  } else if ((m = RegExp(r'^(.*?)\s*(อัน\S.*)$').firstMatch(c)) != null) {
    pali = m![1]!;
    th = m[2]!;
  }
  var label = 'ใช้กับ', gram = '';
  if (verb && th.startsWith('อ.')) {
    label = 'ประธาน';
    final w = pali.split(' ')[0];
    final per = RegExp(r'^(?:อหํ|มยํ|อมฺเห)$').hasMatch(w)
        ? 'อุตตมบุรุษ'
        : RegExp(r'^(?:ตฺวํ|ตุมฺเห)$').hasMatch(w)
            ? 'มัธยมบุรุษ'
            : pali.isNotEmpty
                ? 'ประถมบุรุษ'
                : '';
    final num = RegExp(r'^(?:อหํ|ตฺวํ)$').hasMatch(w)
        ? 'เอกวจนะ'
        : RegExp(r'^(?:มยํ|อมฺเห|ตุมฺเห)$').hasMatch(w) ||
                RegExp(r'(?:ท\.|\sท)\s*$').hasMatch(th) ||
                _pluralVib.contains((vib ?? '').trim())
            ? 'พหุวจนะ'
            : 'เอกวจนะ';
    gram = [per, num].where((s) => s.isNotEmpty).join(' ');
  } else if (verb && th.startsWith('อัน')) {
    label = 'ผู้ทำ';
  } else if (adj && !verb) {
    label = 'ขยาย';
  }
  return Usage(label, eg, pali.trim(), th, gram);
}

/// ชิ้นหนึ่งของโครงสร้างคำ · tone = root ธาตุ · suf ปัจจัย · pre บทหน้า/อุปสัค · vib วิภัตติ (จากข้อความ) · other
class EqPart {
  final String part, role, meaning, tone;
  String note;
  EqPart(this.part, this.role, this.meaning, this.note, this.tone);
}

List<EqPart> eqParts(DictionaryEntry e) {
  final c = e.etymology?.components;
  if (c == null) return [];
  String tone(String r) => r.contains('ธาตุ')
      ? 'root'
      : r.contains('ปัจจัย')
          ? 'suf'
          : RegExp('บทหน้า|อุปสัค').hasMatch(r)
              ? 'pre'
              : 'other';
  final fs = formSteps(e.meaningsOriginal) ?? FormSteps();
  final out = [
    for (final x in c)
      if ((x.part ?? '').isNotEmpty) EqPart(x.part!, x.role ?? '', x.meaning ?? '', x.note ?? '', tone(x.role ?? '')),
  ];
  // ธาตุที่อุปสัคเปลี่ยนความหมาย — บอกไว้ในกล่องธาตุ
  final root = _first(out.where((p) => p.tone == 'root'));
  if (root != null && fs.upasagga.isNotEmpty && !root.note.contains(fs.upasagga)) {
    root.note = 'ด้วยอำนาจอุปสัค แปลว่า ${fs.upasagga}';
  }
  // วิภัตติที่ข้อความเดิมบอกแต่ข้อมูลส่วนประกอบไม่มี
  if (fs.vib != null && !out.any((p) => p.role.contains('วิภัตติ'))) {
    out.add(EqPart(fs.vib!.part, fs.vib!.name, '', '', 'vib'));
  }
  return out;
}

/// สีป้ายหมวดคำ (ชุดเดียวกับเว็บ) — verb · adj · pron · ind · noun
String catTone(String c) {
  if (c.contains('กิริยา')) return 'verb';
  if (c.contains('คุณนาม')) return 'adj';
  if (c.contains('สัพพนาม')) return 'pron';
  if (RegExp('นิบาต|อุปสัค|อัพยย').hasMatch(c)) return 'ind';
  return 'noun';
}

/// ทุกอย่างที่หน้ารายละเอียดคำต้องใช้ — คำนวณครั้งเดียวต่อรายการ
class EntryView {
  final String ctype;
  final List<String> ops;
  final String opsResult;
  final String ref;
  final String note;
  final bool showNote;
  final bool showVigraha;
  final Usage? use;
  final List<EqPart> parts;
  final List<Example> examples;

  EntryView._(this.ctype, this.ops, this.opsResult, this.ref, this.note, this.showNote, this.showVigraha,
      this.use, this.parts, this.examples);

  factory EntryView.of(DictionaryEntry e) {
    final g = e.grammar;
    final chain = g?.compoundChain ?? const <CompoundStep>[];
    var ctype = g?.compoundType ?? '';
    if (chain.length > 1) {
      // "<ชั้นนอก> มี <ชั้นใน> เป็นภายใน"
      final outer = _first(chain.where((st) => !st.internal)) ?? chain.last;
      final inners =
          chain.where((st) => !identical(st, outer) && st.internal).map((st) => st.type).where((t) => t.isNotEmpty).toList();
      if (outer.type.isNotEmpty) {
        ctype = inners.isEmpty
            ? outer.type
            : '${outer.type} มี ${inners.length > 1 ? '${inners.sublist(0, inners.length - 1).join(' ')} และ ${inners.last}' : inners[0]} เป็นภายใน';
      }
    }
    final mo = e.meaningsOriginal ?? '';
    final raw = mo.isNotEmpty && mo != e.glossTh ? mo : '';
    final fsx = formSteps(fw(raw)) ?? FormSteps();
    final note = cleanNote(e.note);
    final ctxPali = usage(e)?.pali ?? '';
    final ps = eqParts(e);
    final vibC = _first((e.etymology?.components ?? const <EtymologyComponent>[])
        .where((c) => (c.role ?? '').contains('วิภัตติ')));
    final vibPart = (vibC?.part ?? '').isNotEmpty ? vibC!.part : fsx.vib?.part;
    return EntryView._(
      ctype,
      fsx.ops,
      fsx.result,
      fsx.ref,
      note,
      noteIsNew(note, fsx),
      vigrahaIsNew(e.vigraha, fsx, ps.map((p) => [p.part, p.role, p.meaning, p.note].join(' ')).join(' ')),
      usage(e, vibPart),
      ps,
      // ตัวอย่างที่เป็นคำเดียวกับประธานในบรรทัดคำใช้คู่ = ซ้ำ ไม่ต้องแสดงอีก
      e.examples.where((ex) => !(ctxPali.isNotEmpty && ex.form == ctxPali)).toList(),
    );
  }
}
