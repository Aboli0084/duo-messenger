import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:localization/localization.dart';
import '../services/media_hardware_service.dart';
import '../state/duo_store.dart';
import 'invite_link_sheet.dart';

class SettingsHubScreen extends StatefulWidget {
  final DuoStore store;
  const SettingsHubScreen({super.key, required this.store});

  @override
  State<SettingsHubScreen> createState() => _SettingsHubScreenState();
}

class _SettingsHubScreenState extends State<SettingsHubScreen> {
  final MediaHardwareService _hardware = MediaHardwareService();
  bool _backingUp = false;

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

  void _openEditProfileScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _EditProfileScreen(store: widget.store)),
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

  String _genderText(String g, bool isFa) {
    if (g == 'male') return isFa ? 'آقا' : 'Man';
    if (g == 'female') return isFa ? 'خانم' : 'Woman';
    return isFa ? 'همه' : 'All';
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;

    return Scaffold(
      appBar: AppBar(
        title: Text(isFa ? 'پروفایل و تنظیمات' : 'Profile & Settings', style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton.icon(
            onPressed: _openEditProfileScreen,
            icon: const Icon(Icons.edit_outlined, size: 17),
            label: Text(isFa ? 'ویرایش پروفایل' : 'Edit Profile'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          // Rich Instagram/Telegram-grade User Profile Hero Card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1D1824), Color(0xFF111116)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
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
                        size: 80,
                        showOnlineDot: true,
                      ),
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  store.userDisplayName.isEmpty ? 'DUO Member' : store.userDisplayName,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '@${store.userHandle.isEmpty ? 'duo_user' : store.userHandle} • ${store.userEmail}',
                  style: const TextStyle(color: Colors.white60, fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _profileChip(
                      icon: store.userGender == 'male' ? Icons.male_rounded : Icons.female_rounded,
                      label: '${_genderText(store.userGender, isFa)} • ${store.userAge} ${isFa ? 'سال' : 'y'}',
                    ),
                    _profileChip(
                      icon: Icons.favorite_border_rounded,
                      label: '${isFa ? 'تمایل به:' : 'Seeking:'} ${_genderText(store.lookingForGender, isFa)}',
                    ),
                    if (store.userCity.isNotEmpty)
                      _profileChip(icon: Icons.location_on_outlined, label: store.userCity),
                  ],
                ),
                if (store.userBio.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    store.userBio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                  ),
                ],
                if (store.userInterests.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: store.userInterests
                        .map((tag) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: DuoColors.darkAccent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(tag, style: const TextStyle(color: DuoColors.darkAccent, fontSize: 11.5)),
                            ))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DuoGradientButton(
                        label: isFa ? 'ویرایش پروفایل' : 'Edit Profile',
                        icon: Icons.person_outline_rounded,
                        onPressed: _openEditProfileScreen,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!store.hasActivePartner) ...[
                      OutlinedButton.icon(
                        onPressed: () => showPersonalInviteSheet(context, store),
                        icon: const Icon(Icons.link_rounded, size: 17),
                        label: Text(isFa ? 'لینک دعوت' : 'Invite Link'),
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton(
                      onPressed: store.signOut,
                      child: Text(isFa ? 'خروج' : 'Sign Out'),
                    ),
                  ],
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storage_outlined),
                  title: Text(isFa ? 'مدیریت فضای ذخیره‌سازی' : 'Storage Manager'),
                  subtitle: Text('${(store.computeLocalMediaBytes() / (1024 * 1024)).toStringAsFixed(1)} MB'),
                  trailing: TextButton(onPressed: _openStorageManager, child: Text(isFa ? 'بررسی' : 'Manage')),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.data_saver_on_outlined),
                  title: Text(isFa ? 'حالت مصرف کم اینترنت (Low-Data)' : 'Low-Data Mode'),
                  value: store.lowDataMode,
                  onChanged: (_) => store.toggleLowDataMode(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.screenshot_monitor_outlined),
                  title: Text(isFa ? 'محافظت در برابر اسکرین‌شات' : 'Screenshot Protection'),
                  value: store.screenshotProtection,
                  onChanged: (_) => store.toggleScreenshotProtection(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Appearance, Language & Calendar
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
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storage_outlined),
                  title: Text(isFa ? 'مدیریت فضای ذخیره‌سازی' : 'Storage Manager'),
                  subtitle: Text('${(store.computeLocalMediaBytes() / (1024 * 1024)).toStringAsFixed(1)} MB'),
                  trailing: TextButton(onPressed: _openStorageManager, child: Text(isFa ? 'بررسی' : 'Manage')),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.data_saver_on_outlined),
                  title: Text(isFa ? 'حالت مصرف کم اینترنت (Low-Data)' : 'Low-Data Mode'),
                  value: store.lowDataMode,
                  onChanged: (_) => store.toggleLowDataMode(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.screenshot_monitor_outlined),
                  title: Text(isFa ? 'محافظت در برابر اسکرین‌شات' : 'Screenshot Protection'),
                  value: store.screenshotProtection,
                  onChanged: (_) => store.toggleScreenshotProtection(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Security, Devices & Backup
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
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storage_outlined),
                  title: Text(isFa ? 'مدیریت فضای ذخیره‌سازی' : 'Storage Manager'),
                  subtitle: Text('${(store.computeLocalMediaBytes() / (1024 * 1024)).toStringAsFixed(1)} MB'),
                  trailing: TextButton(onPressed: _openStorageManager, child: Text(isFa ? 'بررسی' : 'Manage')),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.data_saver_on_outlined),
                  title: Text(isFa ? 'حالت مصرف کم اینترنت (Low-Data)' : 'Low-Data Mode'),
                  value: store.lowDataMode,
                  onChanged: (_) => store.toggleLowDataMode(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.screenshot_monitor_outlined),
                  title: Text(isFa ? 'محافظت در برابر اسکرین‌شات' : 'Screenshot Protection'),
                  value: store.screenshotProtection,
                  onChanged: (_) => store.toggleScreenshotProtection(),
                ),
              ],
            ),
          ),

          if (store.hasActivePartner) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: DuoColors.crimson,
                side: const BorderSide(color: DuoColors.crimson),
                padding: const EdgeInsets.symmetric(vertical: 15),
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
                if (ok == true) store.unpairAndEraseShared();
              },
              icon: const Icon(Icons.link_off_rounded),
              label: Text(DuoStrings.t('unpair_action', store.locale)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _profileChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: DuoColors.darkAccent),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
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
  late String _gender;
  late String _lookingFor;
  late int _age;
  late Set<String> _interests;
  bool _saving = false;

  static const _faTags = ['سینما', 'موسیقی', 'سفر', 'عکاسی', 'کتاب', 'کافه', 'ورزش', 'طراحی', 'آشپزی', 'طبیعت'];
  static const _enTags = ['Cinema', 'Music', 'Travel', 'Photography', 'Books', 'Coffee', 'Fitness', 'Design', 'Cooking', 'Nature'];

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
    super.dispose();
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
            maxLines: 3,
            decoration: InputDecoration(labelText: isFa ? 'بیوگرافی کوتاه درباره خودتان' : 'Short Bio'),
          ),
          const SizedBox(height: 16),
          Text(isFa ? 'علایق شما' : 'Interests', style: const TextStyle(fontSize: 12.5, color: DuoColors.darkInkMuted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tags
                .map((t) => FilterChip(
                      label: Text(t),
                      selected: _interests.contains(t),
                      onSelected: (sel) => setState(() => sel ? _interests.add(t) : _interests.remove(t)),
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
