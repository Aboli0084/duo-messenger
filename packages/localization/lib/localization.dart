library localization;

enum DuoLocale { fa, en }

enum DuoCalendarType { jalali, gregorian }

class JalaliDate {
  final int year;
  final int month;
  final int day;

  const JalaliDate(this.year, this.month, this.day);

  /// Standard Gregorian to Jalali (Shamsi) astronomical algorithm.
  factory JalaliDate.fromDateTime(DateTime dt) {
    int gy = dt.year;
    final int gm = dt.month;
    final int gd = dt.day;

    const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    int jy = (gy <= 1600) ? 0 : 979;
    gy -= (gy <= 1600) ? 621 : 1600;
    final int gy2 = (gm > 2) ? (gy + 1) : gy;
    int days = (365 * gy) +
        ((gy2 + 3) ~/ 4) -
        ((gy2 + 99) ~/ 100) +
        ((gy2 + 399) ~/ 400) -
        80 +
        gd +
        gdm[gm - 1];
    jy += 33 * (days ~/ 12053);
    days %= 12053;
    jy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      jy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    final int jm = (days < 186) ? 1 + (days ~/ 31) : 7 + ((days - 186) ~/ 30);
    final int jd = 1 + ((days < 186) ? (days % 31) : ((days - 186) % 30));
    return JalaliDate(jy, jm, jd);
  }

  static const _faMonths = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  String formatPersian() =>
      '${DuoStrings.toPersianDigits(day.toString())} ${_faMonths[month - 1]} ${DuoStrings.toPersianDigits(year.toString())}';
}

class DuoStrings {
  static bool isRtl(DuoLocale locale) => locale == DuoLocale.fa;

  static String toPersianDigits(String input) {
    const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    var out = input;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(en[i], fa[i]);
    }
    return out;
  }

  static String formatDate(DateTime dt, DuoLocale locale, DuoCalendarType cal) {
    if (cal == DuoCalendarType.jalali) {
      final j = JalaliDate.fromDateTime(dt);
      return locale == DuoLocale.fa
          ? j.formatPersian()
          : '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}';
    }
    final iso = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    return locale == DuoLocale.fa ? toPersianDigits(iso) : iso;
  }

  static const Map<String, Map<DuoLocale, String>> _dict = {
    'app_name': {DuoLocale.fa: 'دوئو', DuoLocale.en: 'DUO'},
    'tagline': {
      DuoLocale.fa: 'فضای خصوصی و امن برای دو نفر',
      DuoLocale.en: 'A private, encrypted space for two',
    },
    'nav_chat': {DuoLocale.fa: 'گفتگو', DuoLocale.en: 'Chat'},
    'nav_couple_space': {DuoLocale.fa: 'فضای دونفره', DuoLocale.en: 'Couple Space'},
    'nav_memories': {DuoLocale.fa: 'خاطرات', DuoLocale.en: 'Memories'},
    'nav_discover': {DuoLocale.fa: 'آشنایی', DuoLocale.en: 'Discover'},
    'nav_settings': {DuoLocale.fa: 'تنظیمات', DuoLocale.en: 'Settings'},
    'status_p2p': {DuoLocale.fa: 'متصل مستقیم (P2P رمزنگاری‌شده)', DuoLocale.en: 'Direct P2P Encrypted'},
    'status_offline_queue': {DuoLocale.fa: 'در صف امن آفلاین', DuoLocale.en: 'Queued Encrypted Offline'},
    'status_offline': {DuoLocale.fa: 'آفلاین — ذخیره محلی فعال', DuoLocale.en: 'Offline — Local Queue Active'},
    'voice_message': {DuoLocale.fa: 'پیام صوتی (تا ۵ دقیقه)', DuoLocale.en: 'Voice Message (up to 5m)'},
    'round_video': {DuoLocale.fa: 'ویدیوی دایره‌ای (تا ۶۰ ثانیه)', DuoLocale.en: 'Round Video (up to 60s)'},
    'unpair_action': {DuoLocale.fa: 'قطع ارتباط و پاکسازی داده‌های مشترک', DuoLocale.en: 'Unpair & Erase Shared Data'},
    'e2ee_badge': {DuoLocale.fa: 'رمزنگاری سرتاسری فعال', DuoLocale.en: 'End-to-End Encrypted'},
  };

  static String t(String key, DuoLocale locale) =>
      _dict[key]?[locale] ?? _dict[key]?[DuoLocale.en] ?? key;
}
