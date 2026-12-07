import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:puridict/services/dictionary_service.dart';
import 'package:puridict/widgets/dictionary_card.dart' show CardPalette;

/// แผงค้นล่าสุด — เปิดจากปุ่มนาฬิกาบนแถบหัวตอนดูผลค้น (หน้าแรกมีแผงนี้อยู่แล้ว)
class RecentSearches extends StatelessWidget {
  const RecentSearches({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<DictionaryService>(context);
    final c = CardPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 14),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).cardColor : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.pBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, size: 17, color: c.faint),
              const SizedBox(width: 7),
              Expanded(
                  child: Text('ค้นล่าสุด',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.head))),
              if (service.recentSearches.isNotEmpty)
                TextButton(
                  onPressed: service.clearRecentSearches,
                  child: Text('ล้าง', style: TextStyle(color: c.p, fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              IconButton(
                tooltip: 'ปิด',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, size: 20, color: c.faint),
                onPressed: service.toggleRecentSearches,
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (service.recentSearches.isEmpty)
            Text('ยังไม่มีคำที่ค้น', style: TextStyle(color: c.faint))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in service.recentSearches.take(12))
                  Material(
                    color: c.pTint,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        service.setSearchQuery(s);
                        service.toggleRecentSearches();
                        service.performSearch();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                        child: Text(s,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.pali)),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
