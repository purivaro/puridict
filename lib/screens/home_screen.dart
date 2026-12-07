import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:puridict/models/dictionary_entry.dart';
import 'package:puridict/screens/info_screen.dart';
import 'package:puridict/services/dictionary_service.dart';
import 'package:puridict/theme/app_theme.dart';
import 'package:puridict/theme/theme_manager.dart';
import 'package:puridict/widgets/dictionary_card.dart';
import 'package:puridict/utils/entry_view.dart';
import 'package:puridict/widgets/home_start.dart';
import 'package:puridict/widgets/loading_skeleton.dart';
import 'package:puridict/widgets/search_box.dart';
import 'package:puridict/widgets/inflected_banner.dart';
import 'package:puridict/widgets/mungkala_card.dart';
import 'package:puridict/widgets/recent_searches.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<DictionaryService>(context);
    final themeManager = Provider.of<ThemeManager>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBgColor : AppTheme.lightBgColor,
      body: Column(
        children: [
          _buildHeader(context, service, themeManager),
          _BookSwitch(service: service),
          _UpdateBanner(service: service),
          Expanded(
            child: service.loading
                ? LoadingSkeleton()
                : service.error != null
                    ? _buildErrorMessage(context, service)
                    : service.searchPerformed
                        ? _buildResultsSection(context, service)
                        : HomeStart(onSearch: (q, type) => _go(service, q, type: type)),
          ),
        ],
      ),
    );
  }

  /// ค้นคำจากปุ่มในแอป (คำแนะนำ · ประวัติ · คำที่บันทึก · คำในการ์ด) — สลับทิศ/เล่มให้ก่อนถ้าจำเป็น
  /// changeBook/changeDictionaryType ค้นซ้ำเองเมื่อมีคำค้น จึงเรียก performSearch เฉพาะตอนไม่ได้สลับอะไร
  static void _go(DictionaryService service, String q, {String? type}) {
    service.setSearchQuery(q);
    var changed = false;
    if (service.book != 'dhammapada') {
      service.changeBook('dhammapada');
      changed = true;
    }
    if (type != null && service.dictionaryType != type) {
      service.changeDictionaryType(type);
      changed = true;
    }
    if (!changed) service.performSearch();
  }

  Widget _buildHeader(BuildContext context, DictionaryService service, ThemeManager themeManager) {
    final top = MediaQuery.of(context).padding.top;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF1E1B4B), Color(0xFF312E81)]
              : const [Color(0xFF312E81), Color(0xFF4338CA), Color(0xFF6366F1)],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF312E81).withOpacity(isDark ? 0.0 : 0.30),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(16, top + 6, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.asset('assets/icon/app_icon_small.png', width: 38, height: 38),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('PuriDict',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, height: 1.15)),
                    Text('พจนานุกรมบาลี–ไทย',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withOpacity(0.78), fontSize: 12.5, height: 1.3)),
                  ],
                ),
              ),
              // หน้าแรกมีแผงค้นล่าสุดอยู่แล้ว — ปุ่มนี้มีเฉพาะตอนดูผลค้น
              if (service.searchPerformed)
                _headerButton(
                  tooltip: 'ค้นล่าสุด',
                  icon: Icons.history_rounded,
                  active: service.showRecentSearches,
                  onTap: service.toggleRecentSearches,
                ),
              _headerButton(
                tooltip: isDark ? 'โหมดสว่าง' : 'โหมดมืด',
                icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                onTap: () => themeManager.toggleTheme(),
              ),
              _headerButton(
                tooltip: 'เกี่ยวกับแอป',
                icon: Icons.info_outline_rounded,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InfoScreen())),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _DirectionSwitch(service: service),
          const SizedBox(height: 10),
          const SearchBox(),
        ],
      ),
    );
  }

  Widget _headerButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.white.withOpacity(active ? 0.32 : 0.14),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 38, height: 38, child: Icon(icon, color: Colors.white, size: 20)),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorMessage(BuildContext context, DictionaryService service) {
    final c = CardPalette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _Panel(
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: c.roseT, borderRadius: BorderRadius.circular(16)),
                child: Icon(Icons.error_outline_rounded, color: c.rose, size: 28),
              ),
              const SizedBox(height: 12),
              Text('เปิดพจนานุกรมไม่สำเร็จ',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.head)),
              const SizedBox(height: 6),
              Text(service.error!, textAlign: TextAlign.center, style: TextStyle(color: c.muted, height: 1.5)),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: c.p),
                onPressed: () => service.loadDictionary(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('ลองใหม่'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// หัวคำ → จำนวนข้อความหมาย (homonym_index ที่ต่างกัน) ในผลค้น — ใช้ติดเลข ๑ ๒ … ที่การ์ด
  static Map<String, int> _homonymTotals(List<DictionaryEntry> entries) {
    final sets = <String, Set<int>>{};
    for (final e in entries) {
      if (e.homonymIndex != null) {
        sets.putIfAbsent(e.headword, () => <int>{}).add(e.homonymIndex!);
      }
    }
    return sets.map((k, v) => MapEntry(k, v.length));
  }

  /// ไม่พบ — บอกคำที่ค้น + ทางไปต่อ (แบบหน้าเว็บ)
  Widget _notFound(BuildContext context, String title, List<String> tips, String action, VoidCallback onAction) {
    final c = CardPalette.of(context);
    return _Panel(
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: c.pTint, borderRadius: BorderRadius.circular(16)),
            child: Icon(Icons.search_off_rounded, color: c.p, size: 28),
          ),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.head, height: 1.5)),
          const SizedBox(height: 10),
          for (final t in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(t, textAlign: TextAlign.center, style: TextStyle(color: c.muted, height: 1.5)),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: c.p,
              side: BorderSide(color: c.pBorder),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onPressed: onAction,
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: Text(action, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// แถบเหนือผล: จำนวนที่พบ + ปุ่มย่อ/ขยายตัวอักษรของการ์ด
  Widget _statsRow(BuildContext context, DictionaryService service, String label) {
    final c = CardPalette.of(context);
    Widget btn(String tip, IconData icon, double delta) => Tooltip(
          message: tip,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => service.changeFontSize(delta),
            child: SizedBox(width: 38, height: 32, child: Icon(icon, size: 18, color: c.muted)),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 0, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 13.5, color: c.muted, fontWeight: FontWeight.w600)),
          ),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark ? c.slateT : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                btn('ตัวอักษรเล็กลง', Icons.text_decrease_rounded, -0.1),
                Container(width: 1, height: 18, color: c.line),
                btn('ตัวอักษรใหญ่ขึ้น', Icons.text_increase_rounded, 0.1),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSection(BuildContext context, DictionaryService service) {
    // เล่มมังคลัตถทีปนีมีรูปผลลัพธ์ของตัวเอง (คู่บาลี-คำแปล) ไม่ใช่ entries
    if (service.book == 'mungkala') {
      return _buildMungkalaSection(context, service);
    }
    final entries = service.filteredEntries;
    if (entries.isEmpty) {
      final toThai = service.dictionaryType == 'paliThai';
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (service.showRecentSearches) const RecentSearches(),
          _notFound(
            context,
            'ไม่พบ “${service.searchQuery}”',
            [
              'ตรวจตัวสะกด และเครื่องหมายพินทุ/นิคหิต',
              'ลองพิมพ์ให้สั้นลง หรือตัดวิภัตติท้ายคำออก',
            ],
            'ลองค้นแบบ ${toThai ? 'ไทย → บาลี' : 'บาลี → ไทย'}',
            () => service.changeDictionaryType(toThai ? 'thaiPali' : 'paliThai'),
          ),
        ],
      );
    }

    final homonymTotals = _homonymTotals(entries);
    // แถบจำนวนที่พบอยู่ในส่วนที่เลื่อนได้ — จอเล็กตอนแป้นพิมพ์ขึ้นจะได้ไม่ล้น
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        children: [
          _statsRow(context, service, 'พบ ${thaiDigits(entries.length)} รายการ'),
          if (service.showRecentSearches) const RecentSearches(),
          // สะพานรูปคำผัน — ขึ้นเหนือผล เพราะเป็นข้อสรุปว่าทำไมได้คำอื่น
          if (service.inflected != null) InflectedBanner(info: service.inflected!),
          for (var i = 0; i < entries.length; i++)
            DictionaryCard(
              entry: entries[i],
              isTopResult: i == 0,
              fontSize: service.fontSize,
              homonymTotal: homonymTotals[entries[i].headword] ?? 0,
            ),
        ],
      ),
    );
  }

  /// หน้าผลของเล่มมังคลัตถทีปนี — คู่บาลี-คำแปล + ที่พบในหนังสือ
  Widget _buildMungkalaSection(BuildContext context, DictionaryService service) {
    final groups = service.mungkalaGroups;
    if (groups.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (service.showRecentSearches) const RecentSearches(),
          _notFound(
            context,
            'ไม่พบ “${service.searchQuery}” ในมังคลัตถทีปนี',
            const [],
            'ค้นในพจนานุกรมธรรมบทแทน',
            () => service.changeBook('dhammapada'),
          ),
        ],
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        // ต้อง stretch — ไม่งั้นการ์ดกว้างตามเนื้อหาแล้วถูกจัดกลาง
        // ทำให้เรียงเยื้องกันเป็นขั้นบันได (เห็นจากภาพหน้าจอซิมูเลเตอร์)
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _statsRow(context, service, 'พบ ${thaiDigits(groups.length)} สำนวน จากมังคลัตถทีปนี'),
          if (service.showRecentSearches) const RecentSearches(),
          ...groups.map((g) => MungkalaCard(group: g, fontSize: service.fontSize)),
        ],
      ),
    );
  }
}

/// กล่องพื้นขาวมุมมน ใช้ซ้ำในหน้าหลัก (ไม่พบ · ผิดพลาด · แผงบนหน้าแรก)
class _Panel extends StatelessWidget {
  final Widget child;
  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    final c = CardPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).cardColor : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
      ),
      child: child,
    );
  }
}

/// ทิศการค้น (ใช้ร่วมกันทั้งสองเล่ม) — สองปุ่มบนแถบหัว เห็นชัดว่าตอนนี้ค้นจากภาษาไหน
class _DirectionSwitch extends StatelessWidget {
  final DictionaryService service;
  const _DirectionSwitch({required this.service});

  @override
  Widget build(BuildContext context) {
    Widget seg(String type, String from, String to) {
      final on = service.dictionaryType == type;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: on ? null : () => service.changeDictionaryType(type),
            child: AnimatedContainer(
              key: Key('dir-$type'),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              height: 38,
              decoration: BoxDecoration(
                color: on ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                boxShadow: on ? const [BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(0, 2))] : null,
              ),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(from,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: on ? const Color(0xFF3730A3) : Colors.white.withOpacity(0.85))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.arrow_forward_rounded,
                            size: 16, color: on ? const Color(0xFF6366F1) : Colors.white.withOpacity(0.6)),
                      ),
                      Text(to,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: on ? const Color(0xFF3730A3) : Colors.white.withOpacity(0.85))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [seg('paliThai', 'บาลี', 'ไทย'), seg('thaiPali', 'ไทย', 'บาลี')]),
    );
  }
}

/// เลือกเล่มที่ค้น — แถบสองช่องใต้แถบหัว (ธรรมบท · มังคลัตถทีปนี)
class _BookSwitch extends StatelessWidget {
  final DictionaryService service;
  const _BookSwitch({required this.service});

  @override
  Widget build(BuildContext context) {
    final c = CardPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget seg(String book, IconData icon, String label) {
      final on = service.book == book;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: InkWell(
            key: Key('book-$book'),
            borderRadius: BorderRadius.circular(11),
            onTap: on ? null : () => service.changeBook(book),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 40,
              decoration: BoxDecoration(
                color: on ? c.pTint : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: on ? c.pBorder : Colors.transparent),
              ),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 18, color: on ? c.p : c.faint),
                      const SizedBox(width: 7),
                      Text(label,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: on ? c.p : c.muted)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).cardColor : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: c.line),
      ),
      child: Row(children: [
        seg('dhammapada', Icons.menu_book_rounded, 'ธรรมบท'),
        const SizedBox(width: 4),
        seg('mungkala', Icons.auto_stories_rounded, 'มังคลัตถทีปนี'),
      ]),
    );
  }
}

class _UpdateBanner extends StatelessWidget {
  final DictionaryService service;
  const _UpdateBanner({required this.service});

  @override
  Widget build(BuildContext context) {
    final s = service.updateStatus;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (s == DataUpdateStatus.idle || s == DataUpdateStatus.checking || s == DataUpdateStatus.error) {
      return const SizedBox.shrink();
    }
    if (s == DataUpdateStatus.applied && service.updateBannerDismissed) {
      return const SizedBox.shrink();
    }

    final isDownloading = s == DataUpdateStatus.downloading;
    final bg = isDownloading
        ? (isDark ? Colors.blueGrey.shade800 : const Color(0xFFE3F2FD))
        : (isDark ? Colors.green.shade900 : const Color(0xFFE8F5E9));
    final fg = isDownloading
        ? (isDark ? Colors.white : const Color(0xFF0D47A1))
        : (isDark ? Colors.white : const Color(0xFF1B5E20));

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            isDownloading ? Icons.cloud_download_outlined : Icons.check_circle,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isDownloading ? 'กำลังอัพเดทคำศัพท์...' : 'อัพเดทคำศัพท์เรียบร้อย',
                  style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                if (isDownloading)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: service.updateProgress > 0 ? service.updateProgress : null,
                        minHeight: 3,
                        backgroundColor: fg.withOpacity(0.15),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!isDownloading)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: Icon(Icons.close, size: 18, color: fg),
              onPressed: service.dismissUpdateBanner,
            ),
        ],
      ),
    );
  }
}
