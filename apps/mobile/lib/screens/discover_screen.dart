import 'package:flutter/material.dart';
import 'package:localization/localization.dart';

/// Optional Discover module — strictly available ONLY to 18+, email-verified users
/// with NO active partner (enforced server-side and in Firestore Security Rules).
class DiscoverScreen extends StatefulWidget {
  final DuoLocale locale;
  final VoidCallback onBilateralMatchConfirmed;

  const DiscoverScreen({
    super.key,
    required this.locale,
    required this.onBilateralMatchConfirmed,
  });

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  bool _profileHidden = false;
  int _minAge = 20;
  int _maxAge = 35;

  @override
  Widget build(BuildContext context) {
    final isFa = widget.locale == DuoLocale.fa;
    return Scaffold(
      appBar: AppBar(
        title: Text(DuoStrings.t('nav_discover', widget.locale)),
        actions: [
          IconButton(
            tooltip: isFa ? 'مخفی کردن پروفایل' : 'Hide Profile',
            icon: Icon(_profileHidden ? Icons.visibility_off_rounded : Icons.visibility_rounded),
            onPressed: () => setState(() => _profileHidden = !_profileHidden),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isFa ? 'فیلترهای آشنایی (۱۸+ و افراد بدون پارتنر فعال)' : 'Discovery Filters (18+, Single Users Only)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isFa
                        ? 'بازه سنی: $_minAge تا $_maxAge سال • ایمیل، شماره تماس و موقعیت دقیق هرگز نمایش داده نمی‌شود.'
                        : 'Age range: $_minAge–$_maxAge • Email, phone number, and exact location are never exposed.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  RangeSlider(
                    min: 18,
                    max: 70,
                    values: RangeValues(_minAge.toDouble(), _maxAge.toDouble()),
                    onChanged: (v) => setState(() {
                      _minAge = v.start.round();
                      _maxAge = v.end.round();
                    }),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _profileHidden,
                    onChanged: (v) => setState(() => _profileHidden = v),
                    title: Text(isFa ? 'مخفی‌سازی پروفایل من در نتایج جدید' : 'Hide my profile from new Discover results'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isFa ? 'اتصال با دعوت‌نامه یا تطابق دوطرفه' : 'Connect via Invitation or Mutual Match',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isFa
                        ? 'ایجاد فضای دونفره نیازمند تایید صریح هر دو طرف و قفل اتمیک سمت سرور است.'
                        : 'Creating a couple space requires explicit bilateral consent and atomic backend verification.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: widget.onBilateralMatchConfirmed,
                    icon: const Icon(Icons.qr_code_2_rounded),
                    label: Text(isFa ? 'تایید اتصال دوطرفه (دعوت‌نامه معتبر)' : 'Confirm Bilateral Connection'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
