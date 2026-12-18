import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:localization/localization.dart';
import 'screens/chat_screen.dart';
import 'screens/couple_space_screen.dart';
import 'screens/discover_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DuoMobileApp());
}

class DuoMobileApp extends StatefulWidget {
  const DuoMobileApp({super.key});

  @override
  State<DuoMobileApp> createState() => _DuoMobileAppState();
}

class _DuoMobileAppState extends State<DuoMobileApp> {
  DuoLocale _locale = DuoLocale.fa;
  DuoCalendarType _calendar = DuoCalendarType.jalali;
  ThemeMode _themeMode = ThemeMode.system;
  bool _hasActivePartner = true;
  int _navIndex = 0;

  void _handleUnpair() {
    setState(() {
      _hasActivePartner = false;
      _navIndex = 0;
    });
  }

  void _handlePairConfirmed() {
    setState(() {
      _hasActivePartner = true;
      _navIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = DuoStrings.isRtl(_locale);

    return MaterialApp(
      title: DuoStrings.t('app_name', _locale),
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: DuoTheme.light(fontFamily: isRtl ? 'Vazirmatn' : 'Inter'),
      darkTheme: DuoTheme.dark(fontFamily: isRtl ? 'Vazirmatn' : 'Inter'),
      builder: (context, child) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _buildShell(),
    );
  }

  Widget _buildShell() {
    final destinations = _hasActivePartner
        ? [
            NavigationDestination(
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: const Icon(Icons.chat_bubble_rounded),
              label: DuoStrings.t('nav_chat', _locale),
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_mosaic_outlined),
              selectedIcon: const Icon(Icons.auto_awesome_mosaic_rounded),
              label: DuoStrings.t('nav_couple_space', _locale),
            ),
            NavigationDestination(
              icon: const Icon(Icons.photo_library_outlined),
              selectedIcon: const Icon(Icons.photo_library_rounded),
              label: DuoStrings.t('nav_memories', _locale),
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_rounded),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: DuoStrings.t('nav_settings', _locale),
            ),
          ]
        : [
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore_rounded),
              label: DuoStrings.t('nav_discover', _locale),
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_rounded),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: DuoStrings.t('nav_settings', _locale),
            ),
          ];

    final pages = _hasActivePartner
        ? [
            ChatScreen(locale: _locale, calendar: _calendar),
            CoupleSpaceScreen(locale: _locale, calendar: _calendar, initialTab: 0),
            CoupleSpaceScreen(locale: _locale, calendar: _calendar, initialTab: 1),
            SettingsScreen(
              locale: _locale,
              calendar: _calendar,
              themeMode: _themeMode,
              hasActivePartner: _hasActivePartner,
              onLocaleChanged: (l) => setState(() => _locale = l),
              onCalendarChanged: (c) => setState(() => _calendar = c),
              onThemeChanged: (t) => setState(() => _themeMode = t),
              onUnpairConfirmed: _handleUnpair,
            ),
          ]
        : [
            DiscoverScreen(
              locale: _locale,
              onBilateralMatchConfirmed: _handlePairConfirmed,
            ),
            SettingsScreen(
              locale: _locale,
              calendar: _calendar,
              themeMode: _themeMode,
              hasActivePartner: _hasActivePartner,
              onLocaleChanged: (l) => setState(() => _locale = l),
              onCalendarChanged: (c) => setState(() => _calendar = c),
              onThemeChanged: (t) => setState(() => _themeMode = t),
              onUnpairConfirmed: _handleUnpair,
            ),
          ];

    final safeIndex = _navIndex.clamp(0, pages.length - 1);

    return Scaffold(
      body: IndexedStack(index: safeIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (idx) => setState(() => _navIndex = idx),
        destinations: destinations,
      ),
    );
  }
}
