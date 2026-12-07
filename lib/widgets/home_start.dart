import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:puridict/services/dictionary_service.dart';
import 'package:puridict/widgets/dictionary_card.dart' show CardPalette;

/// หน้าแรกก่อนค้น — "ลองค้นดู" (คำชุดเดียวกับหน้าเว็บ /dict/) · ค้นล่าสุด · คำที่บันทึกไว้
class HomeStart extends StatelessWidget {
  /// ค้นคำ — type = 'paliThai' | 'thaiPali' (null = คงทิศเดิม)
  final void Function(String q, String? type) onSearch;
  const HomeStart({super.key, required this.onSearch});

  /// ยกจาก tries ของ dict-app.js ตรงตัว
  static const _tries = [
    _Try('ธมฺม', 'paliThai', Icons.search_rounded, 'indigo', 'ค้นศัพท์ บาลี → ไทย'),
    _Try('พุทฺธสฺส', 'paliThai', Icons.account_tree_rounded, 'teal', 'พิมพ์รูปที่ผันแล้ว บอกศัพท์แม่ให้'),
    _Try('อาโรเปตฺวา', 'paliThai', Icons.layers_rounded, 'amber', 'หลายความหมาย + โครงสร้างคำ'),
    _Try('บ้าน', 'thaiPali', Icons.swap_horiz_rounded, 'rose', 'ค้นกลับ ไทย → บาลี'),
  ];

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<DictionaryService>(context);
    final c = CardPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final panelBg = isDark ? Theme.of(context).cardColor : Colors.white;

    List<Color> tone(String t) {
      switch (t) {
        case 'teal':
          return [c.tealT, c.teal];
        case 'amber':
          return [c.amberT, c.amber];
        case 'rose':
          return [c.roseT, c.rose];
        default:
          return [c.pTint, c.p];
      }
    }

    Widget h2(IconData icon, String text, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Icon(icon, size: 17, color: c.faint),
              const SizedBox(width: 7),
              Expanded(
                  child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.head))),
              if (trailing != null) trailing,
            ],
          ),
        );

    Widget panel(Widget child) => Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: panelBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.line),
          ),
          child: child,
        );

    Widget chip(String text, VoidCallback onTap, {bool fav = false, VoidCallback? onRemove}) => Material(
          color: fav ? c.amberT : c.pTint,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(13, 6, onRemove == null ? 13 : 4, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (fav) ...[Icon(Icons.star_rounded, size: 15, color: c.amber), const SizedBox(width: 4)],
                  Text(text,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: fav ? c.amber : c.pali)),
                  if (onRemove != null)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onRemove,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(Icons.close_rounded, size: 15, color: c.faint),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 0, 10),
          child: Text('ลองค้นดู', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.head)),
        ),
        for (final t in _tries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: panelBg,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: Key('try-${t.q}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => onSearch(t.q, t.type),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: tone(t.tone)[0], borderRadius: BorderRadius.circular(11)),
                        child: Icon(t.icon, size: 19, color: tone(t.tone)[1]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.q,
                                style: TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w700, color: c.pali, height: 1.35)),
                            Text(t.what, style: TextStyle(fontSize: 13.5, color: c.muted, height: 1.4)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: c.faint),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        panel(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            h2(Icons.history_rounded, 'ค้นล่าสุด',
                trailing: service.recentSearches.isEmpty
                    ? null
                    : InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: service.clearRecentSearches,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Text('ล้าง', style: TextStyle(fontSize: 13, color: c.p, fontWeight: FontWeight.w600)),
                        ),
                      )),
            if (service.recentSearches.isEmpty)
              Text('คำที่ค้นจะเก็บไว้ที่นี่ในเครื่องนี้ กดซ้ำได้ทันที', style: TextStyle(color: c.faint, height: 1.5))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in service.recentSearches.take(12)) chip(r, () => onSearch(r, null)),
                ],
              ),
          ],
        )),
        panel(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            h2(Icons.star_rounded, 'คำที่บันทึกไว้'),
            if (service.favorites.isEmpty)
              Text('กดดาวที่คำไหนก็ได้ เก็บไว้ทวนทีหลัง', style: TextStyle(color: c.faint, height: 1.5))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in service.favorites)
                    chip(f.headword, () => onSearch(f.headword, 'paliThai'),
                        fav: true, onRemove: () => service.toggleFavorite(f)),
                ],
              ),
          ],
        )),
      ],
    );
  }
}

class _Try {
  final String q, type, tone, what;
  final IconData icon;
  const _Try(this.q, this.type, this.icon, this.tone, this.what);
}
