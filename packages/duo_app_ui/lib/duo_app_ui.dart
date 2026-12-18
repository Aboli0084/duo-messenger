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

/// Unified Flagship Application Shell for BOTH DUO Mobile (Android/iOS) and DUO Desktop (Windows/macOS/Linux).
/// Adapts seamlessly between a tactile Mobile bottom-dock layout and a 3-pane Telegram/Linear-grade Desktop workspace.
class DuoApplication extends StatefulWidget {
  final bool preferDesktopLayout;
  const DuoApplication({super.key, this.preferDesktopLayout = false});

  @override
  State<DuoApplication> createState() => _DuoApplicationState();
}

class _DuoApplicationState extends State<DuoApplication> {
  final DuoStore _store = DuoStore();
  int _navIndex = 0;
  bool _showInspector = true;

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
        final useDesktop = widget.preferDesktopLayout || constraints.maxWidth >= 920;
        return useDesktop ? _buildDesktopThreePane(context) : _buildMobileShell();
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

  Widget _buildMobileShell() {
    final pages = _buildPages();
    final safeIdx = _navIndex.clamp(0, pages.length - 1);

    final destinations = _store.hasActivePartner
        ? [
            NavigationDestination(
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: const Icon(Icons.chat_bubble_rounded),
              label: DuoStrings.t('nav_chat', _store.locale),
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_mosaic_outlined),
              selectedIcon: const Icon(Icons.auto_awesome_mosaic_rounded),
              label: DuoStrings.t('nav_couple_space', _store.locale),
            ),
            NavigationDestination(
              icon: const Icon(Icons.photo_library_outlined),
              selectedIcon: const Icon(Icons.photo_library_rounded),
              label: DuoStrings.t('nav_memories', _store.locale),
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_rounded),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: DuoStrings.t('nav_settings', _store.locale),
            ),
          ]
        : [
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore_rounded),
              label: DuoStrings.t('nav_discover', _store.locale),
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_rounded),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: DuoStrings.t('nav_settings', _store.locale),
            ),
          ];

    return Scaffold(
      body: IndexedStack(index: safeIdx, children: pages),
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: safeIdx,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        destinations: destinations,
      ),
    );
  }

  Widget _buildDesktopThreePane(BuildContext context) {
    final pages = _buildPages(allowInspectorToggle: true);
    final safeIdx = _navIndex.clamp(0, pages.length - 1);
    final isFa = _store.isFa;

    final railDestinations = _store.hasActivePartner
        ? [
            NavigationRailDestination(
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: const Icon(Icons.chat_bubble_rounded),
              label: Text(DuoStrings.t('nav_chat', _store.locale)),
            ),
            NavigationRailDestination(
              icon: const Icon(Icons.auto_awesome_mosaic_outlined),
              selectedIcon: const Icon(Icons.auto_awesome_mosaic_rounded),
              label: Text(DuoStrings.t('nav_couple_space', _store.locale)),
            ),
            NavigationRailDestination(
              icon: const Icon(Icons.photo_library_outlined),
              selectedIcon: const Icon(Icons.photo_library_rounded),
              label: Text(DuoStrings.t('nav_memories', _store.locale)),
            ),
            NavigationRailDestination(
              icon: const Icon(Icons.tune_rounded),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: Text(DuoStrings.t('nav_settings', _store.locale)),
            ),
          ]
        : [
            NavigationRailDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore_rounded),
              label: Text(DuoStrings.t('nav_discover', _store.locale)),
            ),
            NavigationRailDestination(
              icon: const Icon(Icons.tune_rounded),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: Text(DuoStrings.t('nav_settings', _store.locale)),
            ),
          ];

    return Scaffold(
      body: Row(
        children: [
          // Pane 1: Sleek Navigation Rail
          NavigationRail(
            selectedIndex: safeIdx,
            onDestinationSelected: (i) => setState(() => _navIndex = i),
            labelType: NavigationRailLabelType.all,
            minWidth: 78,
            leading: const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: DuoAvatar(name: 'D', size: 42),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: isFa ? 'تغییر زبان' : 'Switch Language',
                        icon: const Icon(Icons.language_rounded),
                        onPressed: () => _store.setLocale(isFa ? DuoLocale.en : DuoLocale.fa),
                      ),
                      IconButton(
                        tooltip: isFa ? 'تغییر پوسته' : 'Toggle Theme',
                        icon: Icon(_store.themeMode == ThemeMode.dark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined),
                        onPressed: () => _store.setTheme(
                          _store.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            destinations: railDestinations,
          ),
          const VerticalDivider(width: 1),

          // Pane 2: Rich Context Sidebar (Partner Thread / Couple Stats / Quick Jump)
          SizedBox(
            width: 286,
            child: Container(
              color: Theme.of(context).colorScheme.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                    child: Row(
                      children: [
                        Text(
                          'DUO',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: isFa ? 'باز/بسته کردن پنل امنیت' : 'Toggle Inspector',
                          icon: const Icon(Icons.dock_rounded, size: 20),
                          onPressed: () => setState(() => _showInspector = !_showInspector),
                        ),
                      ],
                    ),
                  ),
                  if (_store.hasActivePartner) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Card(
                        child: ListTile(
                          selected: safeIdx == 0,
                          onTap: () => setState(() => _navIndex = 0),
                          leading: DuoAvatar(
                            name: _store.partnerDisplayName.isEmpty ? 'P' : _store.partnerDisplayName,
                            size: 42,
                            showOnlineDot: true,
                          ),
                          title: Text(
                            _store.partnerDisplayName.isEmpty
                                ? (isFa ? 'پارتنر من' : 'My Partner')
                                : _store.partnerDisplayName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            _store.messages.isEmpty
                                ? DuoStrings.t('e2ee_badge', _store.locale)
                                : _store.messages.last.text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        isFa ? 'خلاصه فضای دونفره' : 'COUPLE SPACE',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: DuoColors.darkInkMuted),
                      ),
                    ),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.photo_library_outlined, size: 19),
                      title: Text(isFa ? 'خاطرات ثبت‌شده' : 'Shared Memories'),
                      trailing: Text('${_store.memories.length}'),
                      onTap: () => setState(() => _navIndex = 2),
                    ),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.checklist_rounded, size: 19),
                      title: Text(isFa ? 'لیست‌های مشترک' : 'Shared Lists'),
                      trailing: Text('${_store.sharedList.length}'),
                      onTap: () => setState(() => _navIndex = 1),
                    ),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.mail_lock_outlined, size: 19),
                      title: Text(isFa ? 'نامه‌های خصوصی' : 'Private Letters'),
                      trailing: Text('${_store.letters.length}'),
                      onTap: () => setState(() => _navIndex = 1),
                    ),
                  ] else ...[
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isFa ? 'حالت بدون پارتنر فعال' : 'Single Mode (Discover Active)',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isFa
                                    ? 'می‌توانید از طریق Discover یا کد دعوت QR به یک پارتنر متصل شوید.'
                                    : 'Browse Discover or accept a QR invitation to create your 1-to-1 space.',
                                style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted),
                              ),
                            ],
                          ),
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
          ),
          const VerticalDivider(width: 1),

          // Pane 3: Main Full Interactive Workspace (Chat / Couple Space / Discover / Settings)
          Expanded(
            child: IndexedStack(index: safeIdx, children: pages),
          ),

          // Pane 4: Optional Right Security & Sync Inspector
          if (_showInspector) ...[
            const VerticalDivider(width: 1),
            SizedBox(
              width: 270,
              child: Container(
                color: Theme.of(context).colorScheme.surface,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      isFa ? 'امنیت و همگام‌سازی' : 'SECURITY & SYNC',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: DuoColors.darkInkMuted),
                    ),
                    const SizedBox(height: 14),
                    Center(child: DuoQrMatrix(data: _store.safetyFingerprint, size: 138)),
                    const SizedBox(height: 10),
                    Text(
                      _store.safetyFingerprint,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5, color: DuoColors.darkInkMuted),
                    ),
                    const Divider(height: 28),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.shield_outlined, color: DuoColors.emerald, size: 20),
                      title: Text(isFa ? 'پروتکل E2EE' : 'E2EE Cipher'),
                      subtitle: const Text('X25519 + XChaCha20-Poly1305'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.call_outlined, size: 20),
                      title: Text(isFa ? 'تاریخچه تماس‌ها' : 'Recent Calls'),
                      subtitle: Text('${_store.callHistory.length} ${isFa ? 'تماس ثبت‌شده' : 'calls logged'}'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
