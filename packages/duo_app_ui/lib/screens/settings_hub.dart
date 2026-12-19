import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localization/localization.dart';
import '../services/media_hardware_service.dart';
import '../state/duo_store.dart';
import 'invite_link_sheet.dart';

/// Pure Profile Screen (Instagram / Threads style) — strictly separated from Settings.
/// Tapping the top-right gear icon opens the dedicated [AppSettingsScreen].
class SettingsHubScreen extends StatefulWidget {
  final DuoStore store;
  const SettingsHubScreen({super.key, required this.store});

  @override
  State<SettingsHubScreen> createState() => _SettingsHubScreenState();
}

class _SettingsHubScreenState extends State<SettingsHubScreen> {
  final MediaHardwareService _hardware = MediaHardwareService();

  @override
  void dispose() {
    _hardware.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final path = await _hardware.pickRealImage();
    if (path != null && mounted) {
      widget.store.setAvatarPath(path);
    }
  }

  void _openEditProfileScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _EditProfileScreen(store: widget.store)),
    );
  }

  void _openSettingsScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AppSettingsScreen(store: widget.store)),
    );
  }

  String _genderText(String g, bool isFa) {
    if (g == 'male') return isFa ? 'آقا' : 'Man';
    if (g == 'female') return isFa ? 'خانم' : 'Woman';
    return isFa ? 'همه' : 'All';
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(isFa ? 'پروفایل' : 'Profile', style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: isFa ? 'تنظیمات' : 'Settings',
            icon: const Icon(Icons.settings_outlined, size: 22),
            onPressed: _openSettingsScreen,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          // Clean Monochrome Profile Card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: isDark ? DuoColors.darkSurface : DuoColors.lightSurface,
              border: Border.all(color: Theme.of(context).dividerColor, width: 0.8),
            ),
            child: Column(
              children: [
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      DuoAvatar(
                        name: store.userDisplayName.isEmpty ? 'D' : store.userDisplayName,
                        imagePath: store.avatarLocalPath,
                        size: 84,
                        showOnlineDot: true,
                      ),
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white : Colors.black,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.camera_alt_rounded,
                            size: 14,
                            color: isDark ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  store.userDisplayName.isEmpty ? 'DUO Member' : store.userDisplayName,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '@${store.userHandle.isEmpty ? 'duo_user' : store.userHandle}',
                  style: const TextStyle(color: DuoColors.darkInkMuted, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                if (store.userEmail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    store.userEmail,
                    style: const TextStyle(color: DuoColors.darkInkMuted, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _profileChip(
                      context,
                      icon: store.userGender == 'male' ? Icons.male_rounded : Icons.female_rounded,
                      label: '${_genderText(store.userGender, isFa)} • ${store.userAge} ${isFa ? 'سال' : 'y'}',
                    ),
                    _profileChip(
                      context,
                      icon: Icons.favorite_border_rounded,
                      label: '${isFa ? 'تمایل به:' : 'Seeking:'} ${_genderText(store.lookingForGender, isFa)}',
                    ),
                    if (store.userCity.isNotEmpty)
                      _profileChip(context, icon: Icons.location_on_outlined, label: store.userCity),
                  ],
                ),
                if (store.userBio.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    store.userBio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13.5, height: 1.55),
                  ),
                ],
                if (store.userInterests.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: store.userInterests
                        .map((tag) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(tag, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500)),
                            ))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: DuoGradientButton(
                        label: isFa ? 'ویرایش پروفایل' : 'Edit Profile',
                        icon: Icons.edit_outlined,
                        onPressed: _openEditProfileScreen,
                      ),
                    ),
                    if (!store.hasActivePartner) ...[
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () => showPersonalInviteSheet(context, store),
                        icon: const Icon(Icons.qr_code_rounded, size: 18),
                        label: Text(isFa ? 'لینک و QR' : 'Invite & QR'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Relationship / Connection Status Card
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Icon(
                store.hasActivePartner ? Icons.favorite_rounded : Icons.link_rounded,
                color: store.hasActivePartner ? DuoColors.emerald : null,
              ),
              title: Text(
                store.hasActivePartner
                    ? (isFa ? 'متصل به ${store.partnerDisplayName}' : 'Connected to ${store.partnerDisplayName}')
                    : (isFa ? 'کد دعوت شخصی شما' : 'Your Personal Invite Code'),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text(
                store.hasActivePartner
                    ? (isFa ? 'ارتباط خصوصی و رمزنگاری‌شده فعال است' : 'Private encrypted connection active')
                    : store.inviteCode,
                style: TextStyle(
                  fontSize: 12.5,
                  fontFamily: store.hasActivePartner ? null : 'monospace',
                  color: DuoColors.darkInkMuted,
                ),
              ),
              trailing: store.hasActivePartner
                  ? TextButton(
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(isFa ? 'قطع ارتباط با پارتنر' : 'Disconnect Partner'),
                            content: Text(isFa
                                ? 'با قطع ارتباط، دسترسی مشترک لغو شده و می‌توانید دوباره به آشنایی برگردید.'
                                : 'Disconnecting revokes shared access and lets you return to Discover.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isFa ? 'انصراف' : 'Cancel')),
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: DuoColors.crimson),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(isFa ? 'قطع ارتباط' : 'Unpair'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) store.unpairAndEraseShared();
                      },
                      child: Text(isFa ? 'قطع ارتباط' : 'Unpair', style: const TextStyle(color: DuoColors.crimson)),
                    )
                  : IconButton(
                      tooltip: isFa ? 'کپی کد' : 'Copy code',
                      icon: const Icon(Icons.copy_rounded, size: 19),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: store.inviteCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(isFa ? 'کد دعوت کپی شد' : 'Invite code copied')),
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),

          // Quick entry to dedicated Settings screen
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: const Icon(Icons.settings_outlined),
              title: Text(isFa ? 'تنظیمات برنامه' : 'App Settings', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                isFa ? 'زبان، تقویم، پوسته، امنیت، حافظه و حساب' : 'Language, calendar, theme, security & storage',
                style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _openSettingsScreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileChip(BuildContext context, {required IconData icon, required String label}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Theme.of(context).dividerColor, width: 0.7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: DuoColors.darkInkMuted),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Dedicated Settings Screen — completely separate from Profile, zero duplicate options,
/// and no manual Screenshot Protection toggle (handled automatically on View-Once messages).
class AppSettingsScreen extends StatefulWidget {
  final DuoStore store;
  const AppSettingsScreen({super.key, required this.store});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  bool _backingUp = false;

  void _openStorageManager() {
    final isFa = widget.store.isFa;
    final bytes = widget.store.computeLocalMediaBytes();
    final mb = (bytes / (1024 * 1024)).toStringAsFixed(2);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'مدیریت فضای ذخیره‌سازی' : 'Storage Manager'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isFa ? 'حجم کل مدیای محلی: $mb مگابایت' : 'Local media cache: $mb MB'),
            const SizedBox(height: 8),
            Text(
              isFa
                  ? 'تعداد پیام‌ها: ${widget.store.messages.length} • خاطرات: ${widget.store.memories.length}'
                  : 'Messages: ${widget.store.messages.length} • Memories: ${widget.store.memories.length}',
              style: const TextStyle(fontSize: 12.5, color: DuoColors.darkInkMuted),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'بستن' : 'Close')),
          FilledButton(
            onPressed: () {
              widget.store.clearMediaCacheOnly();
              Navigator.pop(ctx);
            },
            child: Text(isFa ? 'پاکسازی کش موقت' : 'Clear Temp Cache'),
          ),
        ],
      ),
    );
  }

  void _openPinDialog() {
    final ctrl = TextEditingController();
    final isFa = widget.store.isFa;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'تنظیم پین ۴ رقمی قفل برنامه' : 'Set 4-Digit App PIN'),
        content: TextField(
          controller: ctrl,
          maxLength: 4,
          keyboardType: TextInputType.number,
          obscureText: true,
          decoration: InputDecoration(hintText: isFa ? 'مثلاً 1234 (خالی برای حذف)' : 'e.g. 1234 (blank to remove)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'انصراف' : 'Cancel')),
          FilledButton(
            onPressed: () {
              final v = ctrl.text.trim();
              if (v.isEmpty || v.length == 4) {
                widget.store.setPin(v.isEmpty ? null : v);
                Navigator.pop(ctx);
              }
            },
            child: Text(isFa ? 'ذخیره' : 'Save'),
          ),
        ],
      ),
    );
  }

  void _openBackupDialog() {
    final secretCtrl = TextEditingController();
    final isFa = widget.store.isFa;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'بکاپ رمزنگاری‌شده امن' : 'Encrypted Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isFa
                  ? 'رمز بازیابی مستقل خود را وارد کنید. این رمز هرگز از دستگاه خارج نمی‌شود.'
                  : 'Enter your independent recovery secret. It never leaves your device.',
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: secretCtrl,
              obscureText: true,
              decoration: InputDecoration(labelText: isFa ? 'رمز بازیابی مستقل' : 'Recovery Secret'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'انصراف' : 'Cancel')),
          FilledButton(
            onPressed: () async {
              if (secretCtrl.text.length < 6) return;
              Navigator.pop(ctx);
              setState(() => _backingUp = true);
              await widget.store.createEncryptedBackup(secretCtrl.text);
              if (mounted) {
                setState(() => _backingUp = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(isFa ? 'بکاپ رمزنگاری و تایید شد' : 'Encrypted backup verified')),
                );
              }
            },
            child: Text(isFa ? 'ساخت بکاپ امن' : 'Create Backup'),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: DuoColors.darkInkMuted),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(isFa ? 'تنظیمات' : 'Settings', style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
          children: [
            _sectionHeader(isFa ? 'ظاهر و زبان' : 'APPEARANCE & LANGUAGE'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.language_rounded),
                    title: Text(isFa ? 'زبان برنامه' : 'Language'),
                    trailing: SegmentedButton<DuoLocale>(
                      segments: const [
                        ButtonSegment(value: DuoLocale.fa, label: Text('فارسی')),
                        ButtonSegment(value: DuoLocale.en, label: Text('EN')),
                      ],
                      selected: {store.locale},
                      onSelectionChanged: (s) => store.setLocale(s.first),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: Text(isFa ? 'تقویم' : 'Calendar'),
                    trailing: SegmentedButton<DuoCalendarType>(
                      segments: [
                        ButtonSegment(value: DuoCalendarType.jalali, label: Text(isFa ? 'شمسی' : 'Jalali')),
                        ButtonSegment(value: DuoCalendarType.gregorian, label: Text(isFa ? 'میلادی' : 'Gregorian')),
                      ],
                      selected: {store.calendar},
                      onSelectionChanged: (s) => store.setCalendar(s.first),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.contrast_rounded),
                    title: Text(isFa ? 'پوسته ظاهری' : 'Appearance'),
                    trailing: DropdownButton<ThemeMode>(
                      value: store.themeMode,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(value: ThemeMode.dark, child: Text(isFa ? 'تیره (OLED)' : 'Dark')),
                        DropdownMenuItem(value: ThemeMode.light, child: Text(isFa ? 'روشن' : 'Light')),
                        DropdownMenuItem(value: ThemeMode.system, child: Text(isFa ? 'سیستم' : 'System')),
                      ],
                      onChanged: (v) {
                        if (v != null) store.setTheme(v);
                      },
                    ),
                  ),
                ],
              ),
            ),

            _sectionHeader(isFa ? 'امنیت و حریم خصوصی' : 'SECURITY & PRIVACY'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.pin_outlined),
                    title: Text(isFa ? 'قفل پین امنیتی برنامه' : 'App Lock PIN'),
                    subtitle: Text(store.appPin != null ? (isFa ? 'فعال (۴ رقمی)' : 'Enabled') : (isFa ? 'غیرفعال' : 'Disabled')),
                    trailing: TextButton(onPressed: _openPinDialog, child: Text(isFa ? 'تنظیم' : 'Configure')),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.devices_rounded),
                    title: Text(isFa ? 'دستگاه‌های مجاز (۱ گوشی + ۱ دسکتاپ)' : 'Authorized Devices'),
                    subtitle: Text(store.desktopPaired ? (isFa ? 'دسکتاپ متصل' : 'Desktop paired') : (isFa ? 'دسکتاپ لغو شده' : 'Desktop revoked')),
                    trailing: TextButton(
                      onPressed: store.toggleDesktopPaired,
                      child: Text(store.desktopPaired ? (isFa ? 'لغو دسکتاپ' : 'Revoke') : (isFa ? 'اتصال مجدد' : 'Re-pair')),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.cloud_done_outlined),
                    title: Text(isFa ? 'بکاپ رمزنگاری‌شده امن' : 'Encrypted Backup'),
                    subtitle: Text(store.lastBackupHash.isEmpty
                        ? (isFa ? 'هنوز بکاپ گرفته نشده' : 'No verified checkpoint yet')
                        : (isFa ? 'آخرین بکاپ تاییدشده ذخیره شد' : 'Latest verified backup ready')),
                    trailing: _backingUp
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : FilledButton.tonal(onPressed: _openBackupDialog, child: Text(isFa ? 'بکاپ الان' : 'Backup Now')),
                  ),
                ],
              ),
            ),

            _sectionHeader(isFa ? 'داده و حافظه' : 'DATA & STORAGE'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.storage_outlined),
                    title: Text(isFa ? 'مدیریت فضای ذخیره‌سازی' : 'Storage Manager'),
                    subtitle: Text('${(store.computeLocalMediaBytes() / (1024 * 1024)).toStringAsFixed(1)} MB'),
                    trailing: TextButton(onPressed: _openStorageManager, child: Text(isFa ? 'بررسی' : 'Manage')),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.data_saver_on_outlined),
                    title: Text(isFa ? 'حالت کم‌مصرف اینترنت' : 'Low-Data Mode'),
                    subtitle: Text(isFa ? 'فشرده‌سازی بیشتر مدیا در اینترنت ضعیف' : 'Reduce media bandwidth on slow networks'),
                    value: store.lowDataMode,
                    onChanged: (_) => store.toggleLowDataMode(),
                  ),
                ],
              ),
            ),

            _sectionHeader(isFa ? 'حساب کاربری' : 'ACCOUNT'),
            if (store.hasActivePartner) ...[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: DuoColors.crimson,
                  side: const BorderSide(color: DuoColors.crimson),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(DuoStrings.t('unpair_action', store.locale)),
                      content: Text(isFa
                          ? 'با قطع ارتباط، دسترسی مشترک لغو و داده‌های مشترک پاک می‌شوند.'
                          : 'Disconnecting immediately revokes shared access and erases local shared data.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isFa ? 'انصراف' : 'Cancel')),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: DuoColors.crimson),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(isFa ? 'قطع ارتباط و پاکسازی' : 'Unpair & Erase'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    store.unpairAndEraseShared();
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.link_off_rounded),
                label: Text(DuoStrings.t('unpair_action', store.locale)),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: () {
                Navigator.pop(context);
                store.signOut();
              },
              icon: const Icon(Icons.logout_rounded),
              label: Text(isFa ? 'خروج از حساب کاربری' : 'Sign Out'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dedicated Full Profile & Details Editor (syncs live to Firestore public_profiles).
class _EditProfileScreen extends StatefulWidget {
  final DuoStore store;
  const _EditProfileScreen({required this.store});

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _handleCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _bioCtrl;
  final TextEditingController _customTagCtrl = TextEditingController();
  late String _gender;
  late String _lookingFor;
  late int _age;
  late Set<String> _interests;
  bool _saving = false;

  static const _faTags = [
    'سینما', 'موسیقی', 'سفر', 'عکاسی', 'کتاب', 'کافه', 'ورزش', 'طراحی',
    'آشپزی', 'طبیعت', 'گیمینگ', 'تکنولوژی', 'هنر', 'پادکست', 'رانندگی', 'شنا',
    'کوهنوردی', 'یوگا', 'حیوانات خانگی', 'مد و استایل', 'شعر و ادبیات', 'برنامه‌نویسی', 'نجوم', 'تئاتر',
  ];
  static const _enTags = [
    'Cinema', 'Music', 'Travel', 'Photography', 'Books', 'Coffee', 'Fitness', 'Design',
    'Cooking', 'Nature', 'Gaming', 'Tech', 'Art', 'Podcasts', 'Driving', 'Swimming',
    'Hiking', 'Yoga', 'Pets', 'Fashion', 'Poetry', 'Coding', 'Astronomy', 'Theater',
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.store;
    _nameCtrl = TextEditingController(text: s.userDisplayName);
    _handleCtrl = TextEditingController(text: s.userHandle);
    _cityCtrl = TextEditingController(text: s.userCity);
    _bioCtrl = TextEditingController(text: s.userBio);
    _gender = s.userGender;
    _lookingFor = s.lookingForGender;
    _age = s.userAge;
    _interests = Set<String>.from(s.userInterests);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    _cityCtrl.dispose();
    _bioCtrl.dispose();
    _customTagCtrl.dispose();
    super.dispose();
  }

  void _addCustomTag() {
    final v = _customTagCtrl.text.trim();
    if (v.isEmpty || _interests.length >= 20) return;
    setState(() {
      _interests.add(v);
      _customTagCtrl.clear();
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.store.updateUserProfile(
      displayName: _nameCtrl.text,
      handle: _handleCtrl.text,
      gender: _gender,
      lookingFor: _lookingFor,
      age: _age,
      city: _cityCtrl.text,
      bio: _bioCtrl.text,
      interests: _interests.toList(),
      languages: widget.store.isFa ? ['فارسی', 'English'] : ['English', 'Persian'],
    );
    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFa = widget.store.isFa;
    final tags = isFa ? _faTags : _enTags;

    return Scaffold(
      appBar: AppBar(title: Text(isFa ? 'ویرایش جزئیات پروفایل' : 'Edit Profile Details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(labelText: isFa ? 'نام نمایشی' : 'Display Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _handleCtrl,
            decoration: InputDecoration(labelText: isFa ? 'نام کاربری (@username)' : 'Username'),
          ),
          const SizedBox(height: 16),
          Text(isFa ? 'جنسیت شما' : 'Your Gender', style: const TextStyle(fontSize: 12.5, color: DuoColors.darkInkMuted)),
          const SizedBox(height: 6),
          DuoPillSwitch(
            labels: [isFa ? 'آقا (مرد)' : 'Man', isFa ? 'خانم (زن)' : 'Woman'],
            selectedIndex: _gender == 'male' ? 0 : 1,
            onChanged: (i) => setState(() => _gender = i == 0 ? 'male' : 'female'),
          ),
          const SizedBox(height: 14),
          Text(isFa ? 'تمایل به ارتباط با' : 'Looking For', style: const TextStyle(fontSize: 12.5, color: DuoColors.darkInkMuted)),
          const SizedBox(height: 6),
          DuoPillSwitch(
            labels: [isFa ? 'خانم‌ها' : 'Women', isFa ? 'آقایان' : 'Men', isFa ? 'همه' : 'All'],
            selectedIndex: _lookingFor == 'female' ? 0 : (_lookingFor == 'male' ? 1 : 2),
            onChanged: (i) => setState(() => _lookingFor = i == 0 ? 'female' : (i == 1 ? 'male' : 'any')),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(isFa ? 'سن: $_age سال' : 'Age: $_age'),
              const Spacer(),
              IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: _age > 18 ? () => setState(() => _age--) : null),
              IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: _age < 80 ? () => setState(() => _age++) : null),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cityCtrl,
            decoration: InputDecoration(labelText: isFa ? 'شهر تقریبی (اختیاری)' : 'Approximate City (optional)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bioCtrl,
            minLines: 3,
            maxLines: 5,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: isFa ? 'بیوگرافی کامل درباره خودتان' : 'Full Bio About You',
              hintText: isFa ? 'درباره شخصیت، علایق، کار یا سبک زندگی‌تان بنویسید...' : 'Write about your personality, lifestyle, or hobbies...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(isFa ? 'علایق شما (${_interests.length}/20)' : 'Interests (${_interests.length}/20)', style: const TextStyle(fontSize: 12.5, color: DuoColors.darkInkMuted)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customTagCtrl,
                  decoration: InputDecoration(
                    hintText: isFa ? 'علاقه دلخواه اضافه کنید (مثلاً شطرنج)...' : 'Add custom interest...',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _addCustomTag(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: _addCustomTag,
                child: Text(isFa ? 'افزودن' : 'Add'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: {...tags, ..._interests}
                .map((t) => FilterChip(
                      label: Text(t),
                      selected: _interests.contains(t),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          if (_interests.length < 20) _interests.add(t);
                        } else {
                          _interests.remove(t);
                        }
                      }),
                    ))
                .toList(),
          ),
          const SizedBox(height: 24),
          DuoGradientButton(
            loading: _saving,
            label: isFa ? 'ذخیره و همگام‌سازی پروفایل' : 'Save & Sync Profile',
            icon: Icons.check_rounded,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
