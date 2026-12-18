import 'package:flutter/material.dart';
import 'package:localization/localization.dart';

class CoupleSpaceScreen extends StatelessWidget {
  final DuoLocale locale;
  final DuoCalendarType calendar;
  final int initialTab;

  const CoupleSpaceScreen({
    super.key,
    required this.locale,
    required this.calendar,
    this.initialTab = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isFa = locale == DuoLocale.fa;
    final modules = [
      (Icons.photo_album_outlined, isFa ? 'خاطرات مشترک' : 'Shared Memories',
          isFa ? 'آلبوم عکس و ویدیو با ذخیره محلی رمزنگاری‌شده' : 'Encrypted local albums & video memories'),
      (Icons.timeline_rounded, isFa ? 'خط زمانی رابطه' : 'Relationship Timeline',
          isFa ? 'اولین دیدار، تاریخ آشنایی و رویدادهای مهم' : 'Milestones, first meeting & custom events'),
      (Icons.hourglass_bottom_rounded, isFa ? 'لحظه‌ها و شمارش معکوس' : 'Moments & Countdowns',
          isFa ? 'تولدها، سالگردها و یادآورهای اختصاصی' : 'Birthdays, anniversaries & reminders'),
      (Icons.checklist_rounded, isFa ? 'فضای مشترک' : 'Shared Space',
          isFa ? 'یادداشت، لیست خرید، فیلم، کتاب، سفر و اهداف' : 'Notes, shopping, travel, movies, books & goals'),
      (Icons.mail_lock_outlined, isFa ? 'نامه‌های خصوصی' : 'Private Letters',
          isFa ? 'نامه‌های زمان‌بندی‌شده و قفل‌دار برای آینده' : 'Scheduled future-delivery & locked letters'),
      (Icons.forum_outlined, isFa ? 'سوال روزانه' : 'Daily Questions',
          isFa ? 'کارت‌های گفتگو بدون امتیازدهی و قضاوت' : 'Conversation cards without scoring or judgment'),
      (Icons.wb_sunny_outlined, isFa ? 'ثبت حال و هوا (اختیاری)' : 'Optional Mood Check-In',
          isFa ? 'اشتراک‌گذاری اختیاری حال روز با کنترل حریم خصوصی' : 'Optional daily mood with visibility controls'),
      (Icons.event_note_outlined, isFa ? 'برنامه‌ریز قرار' : 'Date Planner',
          isFa ? 'پیشنهاد فعالیت، زمان و تقویم مشترک' : 'Activity proposals, time, place & reminders'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(initialTab == 1
            ? DuoStrings.t('nav_memories', locale)
            : DuoStrings.t('nav_couple_space', locale)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 260,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.15,
        ),
        itemCount: modules.length,
        itemBuilder: (context, index) {
          final (icon, title, subtitle) = modules[index];
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$title — ${DuoStrings.t('e2ee_badge', locale)}')),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
                    const Spacer(),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
