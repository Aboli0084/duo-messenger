library duo_app_ui;

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localization/localization.dart';
import 'screens/auth_pairing_screen.dart';
import 'screens/call_screen.dart';
import 'screens/couple_space_hub.dart';
import 'screens/discover_screen.dart';
import 'screens/invite_link_sheet.dart';
import 'screens/messenger_screen.dart';
import 'screens/settings_hub.dart';
import 'state/duo_store.dart';

export 'state/duo_store.dart';

/// DUO v4.0 — Anti-AI Monochrome Luxury Shell.
/// - Mobile: Ultra-clean 56px 3-tab Threads/Instagram monochrome bottom bar (zero expanding pills, zero overlap)
/// - Desktop: Sleek OLED 3-pane workspace with pure monochrome rail & on-demand Security Inspector
class DuoApplication extends StatefulWidget {
  final bool preferDesktopLayout;
  const DuoApplication({super.key, this.preferDesktopLayout = false});

  @override
  State<DuoApplication> createState() => _DuoApplicationState();
}

class _DuoApplicationState extends State<DuoApplication> with WidgetsBindingObserver {
  final DuoStore _store = DuoStore();
  int _navIndex = 0;
  bool _showInspector = false;
  bool _wasPaired = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store.addListener(_onStoreChanged);
    _store.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _store.isAppInBackground = state != AppLifecycleState.resumed;
  }

  void _onStoreChanged() {
    if (!_wasPaired && _store.hasActivePartner) {
      _wasPaired = true;
      if (mounted && _navIndex != 0) {
        setState(() => _navIndex = 0);
      }
    } else if (_wasPaired && !_store.hasActivePartner) {
      _wasPaired = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _store.removeListener(_onStoreChanged);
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
        SettingsHubScreen(store: _store),
      ];
    }
    return [
      DiscoverHubScreen(store: _store),
      PairDirectScreen(store: _store),
      SettingsHubScreen(store: _store),
    ];
  }

  /// Sleek 3-tab Threads / Instagram style monochrome bottom bar (56px, crisp hairline top border).
  Widget _buildMobileShell(BuildContext context) {
    final pages = _buildPages();
    final safeIdx = _navIndex.clamp(0, pages.length - 1);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFa = _store.isFa;

    final tabs = _store.hasActivePartner
        ? [
            (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, isFa ? 'گفتگو' : 'Chat'),
            (Icons.grid_view_outlined, Icons.grid_view_rounded, isFa ? 'فضای ما' : 'Space'),
            (Icons.person_outline_rounded, Icons.person_rounded, isFa ? 'پروفایل' : 'Profile'),
          ]
        : [
            (Icons.explore_outlined, Icons.explore_rounded, isFa ? 'آشنایی' : 'Discover'),
            (Icons.link_rounded, Icons.link_rounded, isFa ? 'اتصال' : 'Connect'),
            (Icons.person_outline_rounded, Icons.person_rounded, isFa ? 'پروفایل' : 'Profile'),
          ];

    return Scaffold(
      body: Column(
        children: [
          _buildConnectionNoticeBanner(context),
          Expanded(child: IndexedStack(index: safeIdx, children: pages)),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? Colors.black : Colors.white,
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor, width: 0.7)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: List.generate(tabs.length, (i) {
                final (icon, activeIcon, label) = tabs[i];
                final active = i == safeIdx;
                final activeColor = isDark ? Colors.white : Colors.black;
                final mutedColor = isDark ? const Color(0xFF636366) : const Color(0xFF8E8E93);
                return Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _navIndex = i);
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(active ? activeIcon : icon, size: 23, color: active ? activeColor : mutedColor),
                        const SizedBox(height: 3),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                            color: active ? activeColor : mutedColor,
                          ),
                        ),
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
            (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, isFa ? 'گفتگو' : 'Chat'),
            (Icons.grid_view_outlined, Icons.grid_view_rounded, isFa ? 'فضای ما' : 'Space'),
            (Icons.person_outline_rounded, Icons.person_rounded, isFa ? 'پروفایل' : 'Profile'),
          ]
        : [
            (Icons.explore_outlined, Icons.explore_rounded, isFa ? 'آشنایی' : 'Discover'),
            (Icons.link_rounded, Icons.link_rounded, isFa ? 'اتصال مستقیم' : 'Connect'),
            (Icons.person_outline_rounded, Icons.person_rounded, isFa ? 'پروفایل' : 'Profile'),
          ];

    return Scaffold(
      body: Row(
        children: [
          // Pane 1: Pure Monochrome Icon Rail (64px)
          Container(
            width: 64,
            decoration: BoxDecoration(
              color: isDark ? Colors.black : const Color(0xFFF6F6F8),
              border: Border(
                right: BorderSide(color: Theme.of(context).dividerColor, width: 0.7),
                left: BorderSide(color: Theme.of(context).dividerColor, width: 0.7),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 18),
                const DuoLogo(size: 36),
                const SizedBox(height: 24),
                for (var i = 0; i < railTabs.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Tooltip(
                      message: railTabs[i].$3,
                      child: InkWell(
                        onTap: () => setState(() => _navIndex = i),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: safeIdx == i
                                ? (isDark ? Colors.white : Colors.black)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            safeIdx == i ? railTabs[i].$2 : railTabs[i].$1,
                            size: 20,
                            color: safeIdx == i
                                ? (isDark ? Colors.black : Colors.white)
                                : (isDark ? const Color(0xFF636366) : const Color(0xFF8E8E93)),
                          ),
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                IconButton(
                  tooltip: isFa ? 'تغییر زبان' : 'Language',
                  icon: const Icon(Icons.language_rounded, size: 19),
                  onPressed: () => _store.setLocale(isFa ? DuoLocale.en : DuoLocale.fa),
                ),
                IconButton(
                  tooltip: isFa ? 'پوسته' : 'Theme',
                  icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 19),
                  onPressed: () => _store.setTheme(isDark ? ThemeMode.light : ThemeMode.dark),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),

          // Pane 2: Clean Minimal Context Sidebar (260px)
          Container(
            width: 260,
            color: Theme.of(context).colorScheme.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 12, 12),
                  child: Row(
                    children: [
                      const Text('DUO', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                      const Spacer(),
                      if (_store.hasActivePartner)
                        IconButton(
                          tooltip: isFa ? 'جزئیات امنیت' : 'Security Info',
                          icon: Icon(_showInspector ? Icons.info_rounded : Icons.info_outline_rounded, size: 19),
                          onPressed: () => setState(() => _showInspector = !_showInspector),
                        ),
                    ],
                  ),
                ),
                if (_store.hasActivePartner) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: InkWell(
                      onTap: () => setState(() => _navIndex = 0),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: safeIdx == 0
                              ? (isDark ? DuoColors.darkSurfaceElevated : DuoColors.lightSurfaceMuted)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            DuoAvatar(
                              name: _store.partnerDisplayName.isEmpty ? 'P' : _store.partnerDisplayName,
                              size: 40,
                              showOnlineDot: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _store.partnerDisplayName.isEmpty
                                        ? (isFa ? 'پارتنر من' : 'My Partner')
                                        : _store.partnerDisplayName,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                  ),
                                  Text(
                                    _store.messages.isEmpty
                                        ? (isFa ? 'آماده گفتگو' : 'Ready to chat')
                                        : _store.messages.last.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11.5, color: DuoColors.darkInkMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _sidebarTile(Icons.photo_library_outlined, isFa ? 'خاطرات' : 'Memories', '${_store.memories.length}', () => setState(() => _navIndex = 1)),
                  _sidebarTile(Icons.checklist_rounded, isFa ? 'لیست‌ها' : 'Lists', '${_store.sharedList.length}', () => setState(() => _navIndex = 1)),
                  _sidebarTile(Icons.mail_outline_rounded, isFa ? 'نامه‌ها' : 'Letters', '${_store.letters.length}', () => setState(() => _navIndex = 1)),
                ] else ...[
                  _sidebarTile(Icons.explore_outlined, isFa ? 'آشنایی' : 'Discover', '', () => setState(() => _navIndex = 0)),
                  _sidebarTile(Icons.link_rounded, isFa ? 'لینک دعوت شخصی' : 'Personal Invite Link', '', () => setState(() => _navIndex = 1)),
                ],
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    DuoStrings.formatDate(DateTime.now(), _store.locale, _store.calendar),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: DuoColors.darkInkMuted),
                  ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),

          // Pane 3: Main Workspace
          Expanded(
            child: Column(
              children: [
                _buildConnectionNoticeBanner(context),
                Expanded(child: IndexedStack(index: safeIdx, children: pages)),
              ],
            ),
          ),

          // Pane 4: On-Demand Security Inspector (only when partnered & toggled)
          if (_showInspector && _store.hasActivePartner && viewportWidth >= 1120) ...[
            const VerticalDivider(width: 1),
            Container(
              width: 248,
              color: Theme.of(context).colorScheme.surface,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    isFa ? 'امنیت سرتاسری' : 'ENCRYPTION',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: DuoColors.darkInkMuted),
                  ),
                  const SizedBox(height: 14),
                  Center(child: DuoQrMatrix(data: _store.safetyFingerprint, size: 120)),
                  const SizedBox(height: 10),
                  Text(
                    _store.safetyFingerprint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: DuoColors.darkInkMuted),
                  ),
                  const Divider(height: 24),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.verified_user_outlined, color: DuoColors.emerald, size: 18),
                    title: Text(isFa ? 'رمزنگاری فعال' : 'E2EE Verified', style: const TextStyle(fontSize: 12.5)),
                    subtitle: const Text('X25519 • XChaCha20', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConnectionNoticeBanner(BuildContext context) {
    final call = _store.incomingCall;
    if (call != null) {
      final isFa = _store.isFa;
      return Material(
        color: const Color(0xFF101820),
        child: SafeArea(
          bottom: false,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: DuoColors.emerald, width: 1.2)),
            ),
            child: Row(
              children: [
                Icon(call.isVideo ? Icons.videocam_rounded : Icons.call_rounded, color: DuoColors.emerald, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        call.callerName,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                      Text(
                        isFa
                            ? (call.isVideo ? 'تماس تصویری ورودی...' : 'تماس صوتی ورودی...')
                            : (call.isVideo ? 'Incoming video call...' : 'Incoming voice call...'),
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: DuoColors.crimson, foregroundColor: Colors.white),
                  icon: const Icon(Icons.call_end_rounded, size: 18),
                  onPressed: () => _store.dismissIncomingCall(sendDecline: true),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: DuoColors.emerald, foregroundColor: Colors.black),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  onPressed: () {
                    final accepted = call;
                    _store.dismissIncomingCall(sendDecline: false);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DuoCallScreen(
                          store: _store,
                          isVideo: accepted.isVideo,
                          incomingOffer: accepted,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    final notice = _store.connectionNotice;
    if (notice == null || notice.isEmpty) return const SizedBox.shrink();
    return Material(
      color: DuoColors.emerald,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.black, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  notice,
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.close_rounded, color: Colors.black, size: 18),
                onPressed: _store.clearConnectionNotice,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sidebarTile(IconData icon, String title, String count, VoidCallback onTap) {
    return ListTile(
      dense: true,
      horizontalTitleGap: 10,
      leading: Icon(icon, size: 18, color: DuoColors.darkInkMuted),
      title: Text(title, style: const TextStyle(fontSize: 13.5)),
      trailing: count.isEmpty
          ? null
          : Text(count, style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted)),
      onTap: onTap,
    );
  }
}
