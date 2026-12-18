import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:localization/localization.dart';
import '../state/duo_store.dart';

class SettingsHubScreen extends StatefulWidget {
  final DuoStore store;
  const SettingsHubScreen({super.key, required this.store});

  @override
  State<SettingsHubScreen> createState() => _SettingsHubScreenState();
}

class _SettingsHubScreenState extends State<SettingsHubScreen> {
  bool _backingUp = false;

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
        title: Text(isFa ? 'بکاپ رمزنگاری‌شده (Argon2id)' : 'Encrypted Backup (Argon2id)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isFa
                  ? 'رمز بازیابی مستقل خود را وارد کنید. این رمز هرگز به سرور ارسال نمی‌شود و کلید رمزنگاری روی دستگاه با Argon2id تولید می‌گردد.'
                  : 'Enter your independent recovery secret. It never leaves your device; key derivation uses Argon2id + XChaCha20-Poly1305.',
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
              final hash = await widget.store.createEncryptedBackup(secretCtrl.text);
              if (mounted) {
                setState(() => _backingUp = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isFa
                        ? 'بکاپ رمزنگاری و تایید شد (SHA-256: ${hash.substring(0, 12)}...)'
                        : 'Backup encrypted & verified (SHA-256: ${hash.substring(0, 12)}...)'),
                  ),
                );
              }
            },
            child: Text(isFa ? 'ساخت بکاپ امن' : 'Create Backup'),
          ),
        ],
      ),
    );
  }

  void _openCloudConfigDialog() {
    final workerCtrl = TextEditingController(text: widget.store.workerBaseUrl);
    final fbCtrl = TextEditingController(text: widget.store.firebaseProjectId);
    final isFa = widget.store.isFa;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'تنظیمات اتصال کلودفلر و فایربیس' : 'Cloudflare & Firebase Endpoints'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: workerCtrl,
              decoration: const InputDecoration(labelText: 'Cloudflare Worker URL (https://...)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: fbCtrl,
              decoration: const InputDecoration(labelText: 'Firebase Project ID'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'انصراف' : 'Cancel')),
          FilledButton(
            onPressed: () {
              widget.store.updateCloudConfig(workerUrl: workerCtrl.text, fbProjectId: fbCtrl.text);
              Navigator.pop(ctx);
            },
            child: Text(isFa ? 'ذخیره' : 'Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;

    return Scaffold(
      appBar: AppBar(title: Text(DuoStrings.t('nav_settings', store.locale))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Profile Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  DuoAvatar(name: store.userDisplayName.isEmpty ? 'D' : store.userDisplayName, size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.userDisplayName.isEmpty ? 'DUO User' : store.userDisplayName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '@${store.userHandle} • ${store.userEmail}',
                          style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: store.signOut,
                    child: Text(isFa ? 'خروج' : 'Sign Out'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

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
                      DropdownMenuItem(value: ThemeMode.dark, child: Text(isFa ? 'تیره (Obsidian)' : 'Dark')),
                      DropdownMenuItem(value: ThemeMode.light, child: Text(isFa ? 'روشن (Warm)' : 'Light')),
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
          const SizedBox(height: 14),

          // Security, Devices, Backup & Cloud Backend
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.pin_outlined),
                  title: Text(isFa ? 'قفل پین امنیتی برنامه' : 'App Lock PIN'),
                  subtitle: Text(store.appPin != null
                      ? (isFa ? 'فعال (۴ رقمی)' : 'Enabled (4-digit PIN)')
                      : (isFa ? 'غیرفعال' : 'Disabled')),
                  trailing: TextButton(
                    onPressed: _openPinDialog,
                    child: Text(isFa ? 'تنظیم' : 'Configure'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.devices_rounded),
                  title: Text(isFa ? 'دستگاه‌های مجاز (۱ گوشی + ۱ دسکتاپ)' : 'Authorized Devices (1 Phone + 1 Desktop)'),
                  subtitle: Text(store.desktopPaired
                      ? (isFa ? 'دسکتاپ مستقل متصل با کلید جداگانه' : 'Independent desktop paired')
                      : (isFa ? 'دسکتاپ لغو دسترسی شده' : 'Desktop revoked')),
                  trailing: TextButton(
                    onPressed: () {
                      store.desktopPaired = !store.desktopPaired;
                      store.notifyListeners();
                    },
                    child: Text(store.desktopPaired ? (isFa ? 'لغو دسکتاپ' : 'Revoke') : (isFa ? 'اتصال مجدد' : 'Re-pair')),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: Text(isFa ? 'بکاپ رمزنگاری‌شده (Argon2id)' : 'Encrypted Backup (Argon2id)'),
                  subtitle: Text(store.lastBackupHash.isEmpty
                      ? (isFa ? 'هنوز بکاپ گرفته نشده' : 'No verified checkpoint yet')
                      : 'SHA-256: ${store.lastBackupHash.substring(0, 16)}...'),
                  trailing: _backingUp
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : FilledButton.tonal(
                          onPressed: _openBackupDialog,
                          child: Text(isFa ? 'بکاپ الان' : 'Backup Now'),
                        ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: Text(isFa ? 'اتصال سرور Cloudflare / Firebase' : 'Cloudflare / Firebase Backend'),
                  subtitle: Text(store.workerBaseUrl.isEmpty
                      ? (isFa ? 'حالت محلی — کلیدهای ابری وارد نشده' : 'Local mode — endpoints not configured')
                      : store.workerBaseUrl),
                  trailing: TextButton(
                    onPressed: _openCloudConfigDialog,
                    child: Text(isFa ? 'تنظیم' : 'Edit'),
                  ),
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
                        ? 'با قطع ارتباط، تمام پیام‌ها، خاطرات و داده‌های مشترک فوری پاک می‌شوند و دسترسی به Discover دوباره باز می‌شود.'
                        : 'Disconnecting immediately revokes shared access, erases local shared data, and re-enables Discover.'),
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
}
