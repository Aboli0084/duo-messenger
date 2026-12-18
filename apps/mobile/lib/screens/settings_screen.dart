import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:localization/localization.dart';

class SettingsScreen extends StatelessWidget {
  final DuoLocale locale;
  final DuoCalendarType calendar;
  final ThemeMode themeMode;
  final bool hasActivePartner;
  final ValueChanged<DuoLocale> onLocaleChanged;
  final ValueChanged<DuoCalendarType> onCalendarChanged;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onUnpairConfirmed;

  const SettingsScreen({
    super.key,
    required this.locale,
    required this.calendar,
    required this.themeMode,
    required this.hasActivePartner,
    required this.onLocaleChanged,
    required this.onCalendarChanged,
    required this.onThemeChanged,
    required this.onUnpairConfirmed,
  });

  @override
  Widget build(BuildContext context) {
    final isFa = locale == DuoLocale.fa;
    return Scaffold(
      appBar: AppBar(title: Text(DuoStrings.t('nav_settings', locale))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
                    selected: {locale},
                    onSelectionChanged: (s) => onLocaleChanged(s.first),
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
                    selected: {calendar},
                    onSelectionChanged: (s) => onCalendarChanged(s.first),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.contrast_rounded),
                  title: Text(isFa ? 'پوسته ظاهری' : 'Theme'),
                  trailing: DropdownButton<ThemeMode>(
                    value: themeMode,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(value: ThemeMode.system, child: Text(isFa ? 'سیستم' : 'System')),
                      DropdownMenuItem(value: ThemeMode.light, child: Text(isFa ? 'روشن' : 'Light')),
                      DropdownMenuItem(value: ThemeMode.dark, child: Text(isFa ? 'تیره' : 'Dark')),
                    ],
                    onChanged: (v) {
                      if (v != null) onThemeChanged(v);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.devices_rounded),
                  title: Text(isFa ? 'دستگاه‌های مجاز (۱ گوشی + ۱ دسکتاپ)' : 'Authorized Devices (1 Phone + 1 Desktop)'),
                  subtitle: Text(isFa ? 'اتصال دسکتاپ با QR و کلید مستقل' : 'Independent desktop QR pairing & revocation'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: Text(isFa ? 'بکاپ رمزنگاری‌شده و بازیابی (Argon2id)' : 'Encrypted Backup & Recovery (Argon2id)'),
                  subtitle: Text(isFa
                      ? 'چک‌پوینت کامل ۲۴ ساعته — کلید بازیابی هرگز به سرور ارسال نمی‌شود'
                      : '24h full checkpoints — recovery secret never sent to server'),
                ),
              ],
            ),
          ),
          if (hasActivePartner) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: DuoColors.danger,
                side: const BorderSide(color: DuoColors.danger),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(DuoStrings.t('unpair_action', locale)),
                    content: Text(isFa
                        ? 'با قطع ارتباط، دسترسی به فضای مشترک فوراً لغو می‌شود، پیام‌های در صف و بکاپ مشترک حذف می‌گردند و امکان بازگشت به Discover فراهم می‌شود.'
                        : 'Disconnecting immediately revokes shared access, purges queued messages and shared backups, and re-enables Discover.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isFa ? 'انصراف' : 'Cancel')),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: DuoColors.danger),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(isFa ? 'تایید قطع ارتباط' : 'Confirm Unpair'),
                      ),
                    ],
                  ),
                );
                if (ok == true) onUnpairConfirmed();
              },
              icon: const Icon(Icons.link_off_rounded),
              label: Text(DuoStrings.t('unpair_action', locale)),
            ),
          ],
        ],
      ),
    );
  }
}
