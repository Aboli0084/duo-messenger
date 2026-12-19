library duo_app_ui;

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:localization/localization.dart';
import 'screens/auth_pairing_screen.dart';
import 'screens/couple_space_hub.dart';
import 'screens/discover_screen.dart';
import 'screens/messenger_screen.dart';
import 'screens/settings_hub.dart';
import 'state/duo_store.dart';

export 'state/duo_store.dart';

/// Unified 2026 Flagship Application Shell for DUO Mobile & Desktop.
/// - Mobile: Floating Frosted-Glass Bottom Dock (Instagram/iOS minimalism)
/// - Desktop: Sleek OLED 3-Pane Telegram/Linear Workspace
class DuoApplication extends StatefulWidget {
  final bool preferDesktopLayout;
  const DuoApplication({super.key, this.preferDesktopLayout = false});

  @override
  State<DuoApplication> createState() => _DuoApplicationState();
}

class _DuoApplicationState extends State<DuoApplication> {
  final DuoStore _store = DuoStore();
  int _navIndex = 0;
  bool _showInspector = false;

  @override
  void initState() {
    super.initState();
    _store.initialize();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final isRtl = DuoStrings.isRtl(_store.locale);
        return MaterialApp(
          title: DuoStrings.t('app_name', _store.locale),
          debugShowCheckedModeBanner: false,
          themeMode: _store.themeMode,
          theme: DuoTheme.light(),
          darkTheme: DuoTheme.dark(),
          builder: (context, child) => Directionality(
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: _buildRoot(),
        );
      },
    );
  }

  Widget _buildRoot() {
    if (_store.isPinLocked) {
      return PinLockScreen(store: _store);
    }
    if (!_store.isAuthenticated) {
      return AuthOnboardingScreen(store: _store);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final useDesktop = constraints.maxWidth >= 900;
        return useDesktop ? _buildDesktopThreePane(context, constraints.maxWidth) : _buildMobileShell(context);
      },
    );
  }

  List<Widget> _buildPages({bool allowInspectorToggle = false}) {
    if (_store.hasActivePartner) {
      return [
        MessengerScreen(
          store: _store,
          onToggleInspector: allowInspectorToggle ? () => setState(() => _showInspector = !_showInspector) : null,
        ),
        CoupleSpaceHubScreen(store: _store),
        CoupleSpaceHubScreen(store: _store, openMemoriesDirectly: true),
        SettingsHubScreen(store: _store),
      ];
    }
    return [
      DiscoverHubScreen(store: _store),
      SettingsHubScreen(store: _store),
    ];
  }

  Widget _buildMobileShell(BuildContext context) {
    final pages = _buildPages();
    final safeIdx = _navIndex.clamp(0, pages.length - 1);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tabs = _store.hasActivePartner
        ? [
            (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, DuoStrings.t('nav_chat', _store.locale)),
            (Icons.grid_view_outlined, Icons.grid_view_rounded, DuoStrings.t('nav_couple_space', _store.locale)),
            (Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, DuoStrings.t('nav_memories', _store.locale)),
            (Icons.person_outline_rounded, Icons.person_rounded, DuoStrings.t('nav_settings', _store.locale)),
          ]
        : [
            (Icons.local_fire_department_outlined, Icons.local_fire_department_rounded, DuoStrings.t('nav_discover', _store.locale)),
            (Icons.person_outline_rounded, Icons.person_rounded, DuoStrings.t('nav_settings', _store.locale)),
          ];

    return Scaffold(
      extendBody: true,
      body: Padding(
        padding: EdgeInsets.only(bottom: safeIdx == 0 && _store.hasActivePartner ? 0 : 76),
        child: IndexedStack(index: safeIdx, children: pages),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: DuoGlass(
            borderRadius: BorderRadius.circular(999),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(tabs.length, (i) {
                final (icon, activeIcon, label) = tabs[i];
                final active = i == safeIdx;
                return GestureDetector(
                  onTap: () => setState(() => _navIndex = i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.symmetric(horizontal: active ? 16 : 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: active ? DuoColors.brandGradient : null,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          active ? activeIcon : icon,
                          size: 21,
                          color: active
                              ? Colors.white
                              : (isDark ? DuoColors.darkInkMuted : DuoColors.lightInkMuted),
                        ),
                        if (active) ...[
                          const SizedBox(width: 7),
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopThreePane(BuildContext context, double viewportWidth) {
    final pages = _buildPages(allowInspectorToggle: true);
    final safeIdx = _navIndex.clamp(0, pages.length - 1);
    final isFa = _store.isFa;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final railTabs = _store.hasActivePartner
        ? [
            (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, DuoStrings.t('nav_chat', _store.locale)),
            (Icons.grid_view_outlined, Icons.grid_view_rounded, DuoStrings.t('nav_couple_space', _store.locale)),
            (Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, DuoStrings.t('nav_memories', _store.locale)),
            (Icons.tune_rounded, Icons.tune_rounded, DuoStrings.t('nav_settings', _store.locale)),
          ]
        : [
            (Icons.local_fire_department_outlined, Icons.local_fire_department_rounded, DuoStrings.t('nav_discover', _store.locale)),
            (Icons.tune_rounded, Icons.tune_rounded, DuoStrings.t('nav_settings', _store.locale)),
          ];

    return Scaffold(
      body: Row(
        children: [
          // Pane 1: Ultra-Clean Minimal Icon Rail (68px)
          Container(
            width: 68,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0C0C10) : Colors.white,
              border: Border(
                right: BorderSide(color: Theme.of(context).dividerColor),
                left: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 18),
                const DuoLogo(size: 40),
                const SizedBox(height: 26),
                for (var i = 0; i < railTabs.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Tooltip(
                      message: railTabs[i].$3,
                      child: InkWell(
                        onTap: () => setState(() => _navIndex = i),
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: safeIdx == i ? DuoColors.brandGradient : null,
                            color: safeIdx == i ? null : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            safeIdx == i ? railTabs[i].$2 : railTabs[i].$1,
                            size: 21,
                            color: safeIdx == i
                                ? Colors.white
                                : (isDark ? DuoColors.darkInkMuted : DuoColors.lightInkMuted),
                          ),
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                IconButton(
                  tooltip: isFa ? 'تغییر زبان' : 'Language',
                  icon: const Icon(Icons.language_rounded, size: 20),
                  onPressed: () => _store.setLocale(isFa ? DuoLocale.en : DuoLocale.fa),
                ),
                IconButton(
                  tooltip: isFa ? 'پوسته' : 'Theme',
                  icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20),
                  onPressed: () => _store.setTheme(isDark ? ThemeMode.light : ThemeMode.dark),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),

          // Pane 2: Sleek Telegram-style Context Sidebar (276px)
          Container(
            width: 276,
            color: Theme.of(context).colorScheme.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 14, 14),
                  child: Row(
                    children: [
                      const Text('DUO', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                      const Spacer(),
                      IconButton(
                        tooltip: isFa ? 'پنل جزئیات' : 'Inspector',
                        icon: Icon(_showInspector ? Icons.view_sidebar_rounded : Icons.view_sidebar_outlined, size: 19),
                        onPressed: () => setState(() => _showInspector = !_showInspector),
                      ),
                    ],
                  ),
                ),
                if (_store.hasActivePartner) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: InkWell(
                      onTap: () => setState(() => _navIndex = 0),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: safeIdx == 0
                              ? (isDark ? DuoColors.darkSurfaceElevated : DuoColors.lightSurfaceMuted)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: safeIdx == 0 ? Theme.of(context).dividerColor : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          children: [
                            DuoAvatar(
                              name: _store.partnerDisplayName.isEmpty ? 'P' : _store.partnerDisplayName,
                              size: 44,
                              showOnlineDot: true,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _store.partnerDisplayName.isEmpty
                                        ? (isFa ? 'پارتنر من' : 'My Partner')
                                        : _store.partnerDisplayName,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _store.messages.isEmpty
                                        ? DuoStrings.t('e2ee_badge', _store.locale)
                                        : _store.messages.last.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      isFa ? 'فضای دونفره' : 'COUPLE SPACE',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: DuoColors.darkInkMuted),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _sidebarStatTile(Icons.auto_awesome_outlined, isFa ? 'خاطرات مشترک' : 'Memories', '${_store.memories.length}', () => setState(() => _navIndex = 2)),
                  _sidebarStatTile(Icons.checklist_rounded, isFa ? 'لیست‌های مشترک' : 'Shared Lists', '${_store.sharedList.length}', () => setState(() => _navIndex = 1)),
                  _sidebarStatTile(Icons.mail_lock_outlined, isFa ? 'نامه‌های خصوصی' : 'Letters', '${_store.letters.length}', () => setState(() => _navIndex = 1)),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? DuoColors.darkSurfaceElevated : DuoColors.lightSurfaceMuted,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isFa ? 'حالت آشنایی (Discover)' : 'Discover Active',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isFa
                                ? 'برای شروع فضای دونفره ۱-به-۱، از Discover یا کد دعوت QR استفاده کنید.'
                                : 'Browse Discover or accept a QR invite to start your private 1-to-1 space.',
                            style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    DuoStrings.formatDate(DateTime.now(), _store.locale, _store.calendar),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11.5, color: DuoColors.darkInkMuted),
                  ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),

          // Pane 3: Main Workspace
          Expanded(
            child: IndexedStack(index: safeIdx, children: pages),
          ),

          // Pane 4: Sleek Right Inspector (only when partnered, toggled on, and viewport wide enough)
          if (_showInspector && _store.hasActivePartner && viewportWidth >= 1120) ...[
            const VerticalDivider(width: 1),
            Container(
              width: 264,
              color: Theme.of(context).colorScheme.surface,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Text(
                    isFa ? 'امنیت سرتاسری' : 'ENCRYPTION',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: DuoColors.darkInkMuted),
                  ),
                  const SizedBox(height: 16),
                  Center(child: DuoQrMatrix(data: _store.safetyFingerprint, size: 136)),
                  const SizedBox(height: 12),
                  Text(
                    _store.safetyFingerprint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5, color: DuoColors.darkInkMuted),
                  ),
                  const Divider(height: 28),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.verified_user_outlined, color: DuoColors.emerald, size: 19),
                    title: Text(isFa ? 'رمزنگاری فعال' : 'E2EE Verified', style: const TextStyle(fontSize: 13)),
                    subtitle: const Text('X25519 • XChaCha20', style: TextStyle(fontSize: 11)),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.call_outlined, size: 19),
                    title: Text(isFa ? 'تاریخچه تماس‌ها' : 'Call History', style: const TextStyle(fontSize: 13)),
                    subtitle: Text('${_store.callHistory.length}', style: const TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sidebarStatTile(IconData icon, String title, String count, VoidCallback onTap) {
    return ListTile(
      dense: true,
      horizontalTitleGap: 10,
      leading: Icon(icon, size: 18, color: DuoColors.darkAccent),
      title: Text(title, style: const TextStyle(fontSize: 13.5)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: DuoColors.darkAccent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(count, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: DuoColors.darkAccent)),
      ),
      onTap: onTap,
    );
  }
}
