import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:localization/localization.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DuoDesktopApp());
}

/// Independent 3-pane Desktop Client (Windows, macOS, Linux):
/// Pane 1: Compact Navigation Rail (72px)
/// Pane 2: Module / Thread / Local Search Context Sidebar (300px)
/// Pane 3: Main Encrypted Workspace + Optional Right Inspector (Media / Device Sync / Safety Number)
class DuoDesktopApp extends StatefulWidget {
  const DuoDesktopApp({super.key});

  @override
  State<DuoDesktopApp> createState() => _DuoDesktopAppState();
}

class _DuoDesktopAppState extends State<DuoDesktopApp> {
  DuoLocale _locale = DuoLocale.fa;
  ThemeMode _themeMode = ThemeMode.dark;
  int _selectedRail = 0;
  bool _pairedDesktop = true;
  bool _showInspector = true;

  @override
  Widget build(BuildContext context) {
    final isRtl = DuoStrings.isRtl(_locale);
    return MaterialApp(
      title: 'DUO Desktop',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: DuoTheme.light(fontFamily: isRtl ? 'Vazirmatn' : 'Inter'),
      darkTheme: DuoTheme.dark(fontFamily: isRtl ? 'Vazirmatn' : 'Inter'),
      builder: (context, child) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _pairedDesktop ? _buildThreePaneShell() : _buildQrPairingScreen(),
    );
  }

  Widget _buildQrPairingScreen() {
    final isFa = _locale == DuoLocale.fa;
    return Scaffold(
      body: Center(
        child: Card(
          child: Container(
            width: 440,
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.qr_code_2_rounded, size: 120),
                const SizedBox(height: 16),
                Text(
                  isFa ? 'اتصال امن دسکتاپ مستقل DUO' : 'Pair Independent DUO Desktop',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  isFa
                      ? 'کد QR را با گوشی اصلی اسکن و تایید کنید. کلید رمزنگاری مستقل روی این دستگاه تولید می‌شود.'
                      : 'Scan and confirm on your primary phone. An independent cryptographic identity is enrolled for this desktop.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => setState(() => _pairedDesktop = true),
                  child: Text(isFa ? 'تایید اتصال دستگاه' : 'Complete Device Enrollment'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThreePaneShell() {
    final isFa = _locale == DuoLocale.fa;
    return Scaffold(
      body: Row(
        children: [
          // Pane 1: Navigation Rail
          NavigationRail(
            selectedIndex: _selectedRail,
            onDestinationSelected: (i) => setState(() => _selectedRail = i),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: const Text('D', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: IconButton(
                    tooltip: 'Toggle Theme',
                    icon: Icon(_themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                    onPressed: () => setState(() {
                      _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
                    }),
                  ),
                ),
              ),
            ),
            destinations: [
              NavigationRailDestination(
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                label: Text(DuoStrings.t('nav_chat', _locale)),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.auto_awesome_mosaic_outlined),
                label: Text(DuoStrings.t('nav_couple_space', _locale)),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(DuoStrings.t('nav_memories', _locale)),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.tune_rounded),
                label: Text(DuoStrings.t('nav_settings', _locale)),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          // Pane 2: Context Sidebar (300px)
          SizedBox(
            width: 300,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: isFa ? 'جستجوی محلی FTS5...' : 'Local FTS5 Search...',
                    ),
                  ),
                ),
                ListTile(
                  selected: true,
                  leading: const CircleAvatar(child: Icon(Icons.lock_outline_rounded)),
                  title: Text(isFa ? 'فضای خصوصی دو نفره' : 'Private Couple Space'),
                  subtitle: Text(DuoStrings.t('status_p2p', _locale)),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() {
                            _locale = _locale == DuoLocale.fa ? DuoLocale.en : DuoLocale.fa;
                          }),
                          child: Text(_locale == DuoLocale.fa ? 'English' : 'فارسی'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Toggle Inspector',
                        icon: const Icon(Icons.dock_rounded),
                        onPressed: () => setState(() => _showInspector = !_showInspector),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          // Pane 3: Active Workspace
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
                  ),
                  child: Row(
                    children: [
                      Text(
                        DuoStrings.t('app_name', _locale),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 12),
                      DuoTransportPill(label: DuoStrings.t('status_p2p', _locale), isP2P: true),
                      const Spacer(),
                      IconButton(icon: const Icon(Icons.call_outlined), onPressed: () {}),
                      IconButton(icon: const Icon(Icons.videocam_outlined), onPressed: () {}),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield_outlined, size: 48, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(height: 12),
                        Text(DuoStrings.t('e2ee_badge', _locale), style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Text(
                          isFa
                              ? 'دسکتاپ مستقل با کلید اختصاصی و همگام‌سازی خودکار پیام‌ها'
                              : 'Independent desktop client with dedicated cryptographic identity and per-device sync',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Optional Pane 4: Right Inspector
          if (_showInspector) ...[
            const VerticalDivider(width: 1),
            SizedBox(
              width: 280,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    isFa ? 'امنیت و همگام‌سازی' : 'Security & Sync',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.fingerprint_rounded),
                    title: Text(isFa ? 'اثر انگشت کلید E2EE' : 'E2EE Safety Number'),
                    subtitle: const Text('Verified via QR'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.laptop_mac_rounded),
                    title: Text(isFa ? 'وضعیت دسکتاپ' : 'Desktop Status'),
                    subtitle: Text(isFa ? 'مستقل از آنلاین بودن گوشی' : 'Operates independently'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => setState(() => _pairedDesktop = false),
                    child: Text(isFa ? 'لغو دسترسی این دسکتاپ' : 'Revoke This Desktop'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
