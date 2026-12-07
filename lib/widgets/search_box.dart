import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:puridict/services/dictionary_service.dart';

/// ช่องค้นสีขาวที่วางบนแถบหัว — พิมพ์แล้วกดปุ่มค้นวงกลมท้ายช่อง หรือปุ่มค้นหาบนแป้นพิมพ์
/// (ทิศทางบาลี/ไทย และเล่ม อยู่นอกช่องนี้ — ช่องจะได้กว้างพอพิมพ์บนจอเล็ก)
class SearchBox extends StatefulWidget {
  const SearchBox({Key? key}) : super(key: key);

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final service = Provider.of<DictionaryService>(context, listen: false);
    _controller = TextEditingController(text: service.searchQuery);
    _focusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _clearAndFocus() {
    _controller.clear();
    Provider.of<DictionaryService>(context, listen: false).clearSearch();
    setState(() {});
    Future.delayed(const Duration(milliseconds: 50), () {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _submit(DictionaryService service) {
    FocusScope.of(context).unfocus();
    service.performSearch();
  }

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<DictionaryService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // คำค้นเปลี่ยนจากที่อื่น (แตะคำแนะนำ · ประวัติ · คำที่บันทึก) → ใส่ลงช่อง โดยคงตำแหน่งเคอร์เซอร์
    if (_controller.text != service.searchQuery && !_controller.text.contains(service.searchQuery)) {
      final pos = _controller.selection.base.offset;
      _controller.text = service.searchQuery;
      final at = (pos < 0 || pos > _controller.text.length) ? _controller.text.length : pos;
      _controller.selection = TextSelection.fromPosition(TextPosition(offset: at));
    }

    final focused = _focusNode.hasFocus;
    final fieldBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final ink = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF111827);
    final faint = isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
    final canSearch = service.searchQuery.trim().isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: 54,
      decoration: BoxDecoration(
        color: fieldBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: focused ? const Color(0xFFA5B4FC) : Colors.white.withOpacity(isDark ? 0.10 : 0.0), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Icon(Icons.search_rounded, color: faint, size: 22),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (value) {
                final cursorPos = _controller.selection.base.offset;
                service.setSearchQuery(value);
                _controller.selection = TextSelection.fromPosition(TextPosition(offset: cursorPos));
              },
              onSubmitted: (_) => _submit(service),
              style: TextStyle(fontSize: 18, color: ink, fontWeight: FontWeight.w600),
              cursorColor: const Color(0xFF4F46E5),
              decoration: InputDecoration(
                isCollapsed: true,
                hintText: service.dictionaryType == 'paliThai' ? 'พิมพ์ศัพท์บาลี เช่น ธมฺม' : 'พิมพ์คำไทย เช่น บ้าน',
                hintStyle: TextStyle(color: faint, fontSize: 16, fontWeight: FontWeight.w400),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.fromLTRB(10, 14, 4, 14),
              ),
            ),
          ),
          if (service.searchQuery.isNotEmpty)
            IconButton(
              tooltip: 'ล้างคำค้น',
              icon: Icon(Icons.close_rounded, color: faint, size: 20),
              onPressed: _clearAndFocus,
              visualDensity: VisualDensity.compact,
            ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Tooltip(
              message: 'ค้นหา',
              child: Material(
                color: canSearch ? const Color(0xFF4F46E5) : (isDark ? const Color(0xFF334155) : const Color(0xFFE0E7FF)),
                shape: const CircleBorder(),
                child: InkWell(
                  key: const Key('search-go'),
                  customBorder: const CircleBorder(),
                  onTap: canSearch ? () => _submit(service) : null,
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Icon(Icons.arrow_forward_rounded,
                        size: 22,
                        color: canSearch ? Colors.white : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF818CF8))),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
