import 'package:flutter/material.dart';

import '../models/dictionary_entry.dart';
import '../services/report_service.dart';

typedef ReportSender = Future<String?> Function(Map<String, dynamic> body);

/// แผ่นแจ้งคำผิด (bottom sheet) — หัวข้อที่ผิด · ควรเป็น · อธิบายเพิ่ม
class ReportSheet extends StatefulWidget {
  final DictionaryEntry entry;
  final ReportSender sender;
  const ReportSheet({super.key, required this.entry, this.sender = ReportService.send});

  static Future<void> show(BuildContext context, DictionaryEntry entry, {ReportSender? sender}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => ReportSheet(entry: entry, sender: sender ?? ReportService.send),
    );
  }

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  String _category = 'thai';
  final _suggestion = TextEditingController();
  final _note = TextEditingController();
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _suggestion.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_suggestion.text.trim().isEmpty && _note.text.trim().isEmpty) {
      setState(() => _error = 'กรอกช่อง “ควรเป็น” หรือ “อธิบายเพิ่ม” ก่อนส่ง');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final err = await widget.sender(ReportService.payload(widget.entry,
        category: _category, suggestion: _suggestion.text, note: _note.text));
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = err;
      _sent = err == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.primaryColor;
    final muted = theme.textTheme.bodySmall?.color;
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    if (_sent) {
      return Padding(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.green.withValues(alpha: 0.15),
            child: const Icon(Icons.check_rounded, color: Colors.green, size: 30),
          ),
          const SizedBox(height: 12),
          Text('ได้รับแล้ว ขออนุโมทนา',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('ผู้ดูแลจะตรวจกับหนังสือต้นฉบับ แล้วแก้ไขให้ถูกต้อง',
              textAlign: TextAlign.center, style: TextStyle(color: muted)),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ปิด'),
          ),
        ]),
      );
    }

    InputDecoration deco(String hint) => InputDecoration(
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        );
    final label = TextStyle(fontWeight: FontWeight.w600, color: theme.textTheme.bodyLarge?.color);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Icon(Icons.flag_rounded, color: primary, size: 20),
            const SizedBox(width: 8),
            Text('แจ้งคำผิด',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: primary.withValues(alpha: 0.18)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('คำที่แจ้ง', style: TextStyle(fontSize: 12, color: muted)),
              Text(widget.entry.headword,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: primary)),
              if (widget.entry.glossTh.isNotEmpty)
                Text(widget.entry.glossTh, style: TextStyle(color: muted)),
            ]),
          ),
          const SizedBox(height: 16),
          Text('ผิดตรงไหน', style: label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final key in ReportService.categories.keys)
                ChoiceChip(
                  label: Text(ReportService.categories[key]!),
                  selected: _category == key,
                  onSelected: (_) => setState(() => _category = key),
                  showCheckmark: false,
                  // chipTheme ของแอปตั้งตัวขาวบนฟ้าไว้ใช้กับป้ายอื่น — ที่นี่ต้องเป็นตัวเลือก แบบเดียวกับเว็บ
                  backgroundColor: theme.colorScheme.surface,
                  selectedColor: primary,
                  side: BorderSide(color: _category == key ? primary : theme.dividerColor),
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                    fontFamily: 'Sarabun',
                    color: _category == key ? Colors.white : theme.textTheme.bodyLarge?.color,
                    fontWeight: _category == key ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('ควรเป็น', style: label),
          const SizedBox(height: 6),
          TextField(
            key: const Key('report-suggestion'),
            controller: _suggestion,
            minLines: 2,
            maxLines: 4,
            maxLength: 2000,
            decoration: deco('เช่น คำสะกดที่ถูก หรือความหมายที่ถูก').copyWith(counterText: ''),
          ),
          const SizedBox(height: 12),
          Text.rich(TextSpan(text: 'อธิบายเพิ่ม ', style: label, children: [
            TextSpan(text: '(ถ้ามี)', style: TextStyle(fontWeight: FontWeight.w400, color: muted)),
          ])),
          const SizedBox(height: 6),
          TextField(
            key: const Key('report-note'),
            controller: _note,
            minLines: 2,
            maxLines: 4,
            maxLength: 2000,
            decoration: deco('เช่น หนังสือหน้าไหน หรือเหตุผลที่คิดว่าผิด').copyWith(counterText: ''),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Row(children: [
              Icon(Icons.error_outline_rounded, size: 18, color: theme.colorScheme.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ),
            ]),
          ],
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(
              onPressed: _sending ? null : () => Navigator.of(context).pop(),
              child: const Text('ยกเลิก'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              key: const Key('report-send'),
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(_sending ? 'กำลังส่ง…' : 'ส่ง'),
            ),
          ]),
        ],
      ),
    );
  }
}
