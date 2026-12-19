import 'dart:io';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:localization/localization.dart';
import '../services/media_hardware_service.dart';
import '../state/duo_store.dart';
import 'watch_together_screen.dart';

/// Full Interactive Couple Space Hub — All 8 dedicated working modules backed by persistent DuoStore:
/// 1) Shared Memories  2) Relationship Timeline  3) Moments & Countdowns  4) Shared Space Lists
/// 5) Private Letters  6) Daily Questions (no scoring)  7) Optional Mood Check-In  8) Date Planner
class CoupleSpaceHubScreen extends StatelessWidget {
  final DuoStore store;
  final bool openMemoriesDirectly;

  const CoupleSpaceHubScreen({
    super.key,
    required this.store,
    this.openMemoriesDirectly = false,
  });

  @override
  Widget build(BuildContext context) {
    if (openMemoriesDirectly) {
      return _MemoriesModulePage(store: store);
    }

    final isFa = store.isFa;
    final items = [
      (
        Icons.photo_library_outlined,
        DuoColors.darkAccent,
        isFa ? 'خاطرات مشترک' : 'Shared Memories',
        '${store.memories.length} ${isFa ? 'خاطره ثبت‌شده' : 'saved memories'}',
        () => _open(context, _MemoriesModulePage(store: store)),
      ),
      (
        Icons.timeline_rounded,
        DuoColors.indigo,
        isFa ? 'خط زمانی رابطه' : 'Relationship Timeline',
        '${store.timeline.length} ${isFa ? 'رویداد مهم' : 'milestones'}',
        () => _open(context, _TimelineModulePage(store: store)),
      ),
      (
        Icons.hourglass_top_rounded,
        DuoColors.amber,
        isFa ? 'لحظه‌ها و شمارش معکوس' : 'Moments & Countdowns',
        '${store.moments.length} ${isFa ? 'مناسبت پیش‌رو' : 'upcoming dates'}',
        () => _open(context, _MomentsModulePage(store: store)),
      ),
      (
        Icons.checklist_rounded,
        DuoColors.emerald,
        isFa ? 'فضای مشترک و لیست‌ها' : 'Shared Space Lists',
        '${store.sharedList.length} ${isFa ? 'مورد فعال' : 'items'}',
        () => _open(context, _SharedListsModulePage(store: store)),
      ),
      (
        Icons.mail_lock_outlined,
        DuoColors.rose,
        isFa ? 'نامه‌های خصوصی' : 'Private Letters',
        '${store.letters.length} ${isFa ? 'نامه رمزنگاری‌شده' : 'encrypted letters'}',
        () => _open(context, _LettersModulePage(store: store)),
      ),
      (
        Icons.forum_outlined,
        DuoColors.indigo,
        isFa ? 'سوال روزانه' : 'Daily Questions',
        isFa ? 'کارت گفتگو بدون قضاوت' : 'Conversation cards (no scoring)',
        () => _open(context, _DailyQuestionsModulePage(store: store)),
      ),
      (
        Icons.wb_sunny_outlined,
        DuoColors.amber,
        isFa ? 'ثبت حال‌وهوا (اختیاری)' : 'Mood Check-In (Optional)',
        store.moods.isEmpty ? (isFa ? 'اختیاری' : 'Optional') : store.moods.first.mood,
        () => _open(context, _MoodModulePage(store: store)),
      ),
      (
        Icons.event_available_outlined,
        DuoColors.emerald,
        isFa ? 'برنامه‌ریز قرار' : 'Date Planner',
        '${store.datePlans.length} ${isFa ? 'برنامه قرار' : 'date plans'}',
        () => _open(context, _DatePlannerModulePage(store: store)),
      ),
      (
        Icons.brush_outlined,
        DuoColors.darkAccent,
        isFa ? 'تخته نقاشی دونفره' : 'Shared Minimal Sketch',
        isFa ? 'بوم سیاه مینیمال' : 'Minimal black canvas',
        () => _open(context, _SketchModulePage(store: store)),
      ),
      (
        Icons.auto_graph_rounded,
        DuoColors.darkAccentBlue,
        isFa ? 'خلاصه سالگرد (Wrapped)' : 'DUO Wrapped (Local)',
        isFa ? 'آمار ۱۰۰٪ محلی رابطه' : '100% on-device summary',
        () => _open(context, _WrappedModulePage(store: store)),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(isFa ? 'فضای دونفره' : 'Couple Space', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: CustomScrollView(
        slivers: [
          // Featured Bento Hero Card (Matches Nano Banana Approved Mockup)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF281822), Color(0xFF14141D)],
                  ),
                  border: Border.all(color: DuoColors.darkAccent.withValues(alpha: 0.32)),
                  boxShadow: [
                    BoxShadow(
                      color: DuoColors.darkAccent.withValues(alpha: 0.14),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const DuoLogo(size: 54),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.partnerDisplayName.isEmpty
                                ? (isFa ? 'فضای خصوصی دو نفره' : 'Together on DUO')
                                : '${store.userDisplayName.isEmpty ? 'You' : store.userDisplayName} & ${store.partnerDisplayName}',
                            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${store.memories.length} ${isFa ? 'خاطره' : 'memories'} • ${store.letters.length} ${isFa ? 'نامه' : 'letters'} • ${store.sharedList.length} ${isFa ? 'لیست' : 'items'}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Featured Full-Width Watch Together Cinema Card inside Couple Space
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => _open(context, WatchTogetherScreen(store: store)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: DuoColors.emerald.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(Icons.theaters_rounded, color: DuoColors.emerald, size: 25),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isFa ? 'سینمای دونفره (تماشای هم‌زمان ویدیو)' : 'Watch Together Cinema',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isFa
                                    ? 'لینک فیلم آنلاین بفرستید و هم‌زمان با تماس تصویری ببینید'
                                    : 'Paste any online video stream & watch live with video call',
                                style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.play_arrow_rounded, color: DuoColors.emerald, size: 26),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final (icon, accent, title, subtitle, onTap) = items[i];
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Icon(icon, color: accent, size: 24),
                            ),
                            const Spacer(),
                            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).brightness == Brightness.dark
                                    ? DuoColors.darkInkMuted
                                    : DuoColors.lightInkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: items.length,
              ),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

// 1. SHARED MEMORIES (Instagram-style visual card album)
class _MemoriesModulePage extends StatefulWidget {
  final DuoStore store;
  const _MemoriesModulePage({required this.store});

  @override
  State<_MemoriesModulePage> createState() => _MemoriesModulePageState();
}

class _MemoriesModulePageState extends State<_MemoriesModulePage> {
  final MediaHardwareService _hardware = MediaHardwareService();
  bool _onlyFav = false;

  @override
  void dispose() {
    _hardware.dispose();
    super.dispose();
  }

  void _addMemoryDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = widget.store.isFa ? 'سفر' : 'Travel';
    String? pickedImg;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(widget.store.isFa ? 'ثبت خاطره جدید' : 'Add Shared Memory'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: InputDecoration(labelText: widget.store.isFa ? 'عنوان خاطره' : 'Title')),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: InputDecoration(labelText: widget.store.isFa ? 'توضیح خاطره' : 'Description'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await _hardware.pickRealImage();
                  if (p != null) setDlg(() => pickedImg = p);
                },
                icon: const Icon(Icons.photo_outlined, size: 18),
                label: Text(pickedImg == null
                    ? (widget.store.isFa ? 'انتخاب عکس واقعی از گالری' : 'Pick Real Photo')
                    : (widget.store.isFa ? 'عکس انتخاب شد ✓' : 'Photo Selected ✓')),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.isFa ? 'انصراف' : 'Cancel')),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                widget.store.addMemory(MemoryEntry(
                  id: 'mem-${DateTime.now().millisecondsSinceEpoch}',
                  title: titleCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  category: category,
                  imageLocalPath: pickedImg,
                  date: DateTime.now(),
                  colorSeed: widget.store.memories.length,
                ));
                Navigator.pop(ctx);
              },
              child: Text(widget.store.isFa ? 'ذخیره' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final isFa = widget.store.isFa;
        final list = _onlyFav
            ? widget.store.memories.where((m) => m.favorite).toList()
            : widget.store.memories;
        const gradients = [
          [Color(0xFF4A3138), Color(0xFF1F161D)],
          [Color(0xFF283A4E), Color(0xFF121A24)],
          [Color(0xFF3F3728), Color(0xFF1B1813)],
          [Color(0xFF264038), Color(0xFF121E1B)],
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text(isFa ? 'خاطرات مشترک' : 'Shared Memories'),
            actions: [
              IconButton(
                icon: Icon(_onlyFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: _onlyFav ? DuoColors.rose : null),
                onPressed: () => setState(() => _onlyFav = !_onlyFav),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addMemoryDialog,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(isFa ? 'خاطره جدید' : 'Add Memory'),
          ),
          body: list.isEmpty
              ? Center(child: Text(isFa ? 'اولین خاطره مشترک را ثبت کنید' : 'Add your first shared memory'))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 280,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.92,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final m = list[i];
                    final pal = gradients[m.colorSeed % gradients.length];
                    final hasPhoto = m.imageLocalPath != null && File(m.imageLocalPath!).existsSync();
                    return Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: hasPhoto ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: pal),
                        image: hasPhoto
                            ? DecorationImage(
                                image: FileImage(File(m.imageLocalPath!)),
                                fit: BoxFit.cover,
                                colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: 0.35), BlendMode.darken),
                              )
                            : null,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(99)),
                                child: Text(m.category, style: const TextStyle(color: Colors.white, fontSize: 11)),
                              ),
                              const Spacer(),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: Icon(m.favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                    color: m.favorite ? DuoColors.rose : Colors.white70),
                                onPressed: () => widget.store.toggleMemoryFavorite(m.id),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(m.title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(m.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                          const SizedBox(height: 10),
                          Text(
                            DuoStrings.formatDate(m.date, widget.store.locale, widget.store.calendar),
                            style: const TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

// 2. RELATIONSHIP TIMELINE
class _TimelineModulePage extends StatelessWidget {
  final DuoStore store;
  const _TimelineModulePage({required this.store});

  @override
  Widget build(BuildContext context) {
    final isFa = store.isFa;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(isFa ? 'خط زمانی رابطه' : 'Relationship Timeline')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            final t = TextEditingController();
            final n = TextEditingController();
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(isFa ? 'رویداد جدید در خط زمانی' : 'New Milestone'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: t, decoration: InputDecoration(labelText: isFa ? 'عنوان (مثلاً اولین دیدار)' : 'Title')),
                    const SizedBox(height: 10),
                    TextField(controller: n, decoration: InputDecoration(labelText: isFa ? 'یادداشت' : 'Note')),
                  ],
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'انصراف' : 'Cancel')),
                  FilledButton(
                    onPressed: () {
                      if (t.text.trim().isEmpty) return;
                      store.addTimelineMilestone(TimelineMilestone(
                        id: 'tl-${DateTime.now().millisecondsSinceEpoch}',
                        title: t.text.trim(),
                        note: n.text.trim(),
                        date: DateTime.now(),
                      ));
                      Navigator.pop(ctx);
                    },
                    child: Text(isFa ? 'ثبت' : 'Save'),
                  ),
                ],
              ),
            );
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(isFa ? 'رویداد جدید' : 'Add Milestone'),
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(18),
          itemCount: store.timeline.length,
          itemBuilder: (context, i) {
            final item = store.timeline[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: DuoColors.indigo, child: Icon(Icons.star_rounded, color: Colors.white, size: 18)),
                  title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${item.note}\n${DuoStrings.formatDate(item.date, store.locale, store.calendar)}'),
                  isThreeLine: true,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// 3. MOMENTS & COUNTDOWNS
class _MomentsModulePage extends StatelessWidget {
  final DuoStore store;
  const _MomentsModulePage({required this.store});

  @override
  Widget build(BuildContext context) {
    final isFa = store.isFa;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(isFa ? 'لحظه‌ها و شمارش معکوس' : 'Moments & Countdowns')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            final t = TextEditingController();
            int daysAhead = 30;
            showDialog<void>(
              context: context,
              builder: (ctx) => StatefulBuilder(
                builder: (ctx, setDlg) => AlertDialog(
                  title: Text(isFa ? 'مناسبت جدید' : 'Add Countdown Moment'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: t, decoration: InputDecoration(labelText: isFa ? 'عنوان (تولد، سالگرد...)' : 'Title (Birthday, Anniversary...)')),
                      const SizedBox(height: 12),
                      Text(isFa ? 'فاصله تا رویداد: $daysAhead روز آینده' : 'In $daysAhead days'),
                      Slider(
                        min: 1,
                        max: 365,
                        value: daysAhead.toDouble(),
                        onChanged: (v) => setDlg(() => daysAhead = v.round()),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'انصراف' : 'Cancel')),
                    FilledButton(
                      onPressed: () {
                        if (t.text.trim().isEmpty) return;
                        store.addMoment(MomentCountdown(
                          id: 'mo-${DateTime.now().millisecondsSinceEpoch}',
                          title: t.text.trim(),
                          kind: 'Special',
                          targetDate: DateTime.now().add(Duration(days: daysAhead)),
                        ));
                        Navigator.pop(ctx);
                      },
                      child: Text(isFa ? 'ذخیره' : 'Save'),
                    ),
                  ],
                ),
              ),
            );
          },
          icon: const Icon(Icons.add_alarm_rounded),
          label: Text(isFa ? 'مناسبت جدید' : 'New Moment'),
        ),
        body: store.moments.isEmpty
            ? Center(child: Text(isFa ? 'تولد یا سالگردی ثبت نشده است' : 'No countdown moments yet'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: store.moments.length,
                itemBuilder: (_, i) {
                  final m = store.moments[i];
                  final diff = m.targetDate.difference(DateTime.now()).inDays;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: DuoColors.amber.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$diff ${isFa ? 'روز' : 'd'}',
                            style: const TextStyle(color: DuoColors.amber, fontWeight: FontWeight.w800),
                          ),
                        ),
                        title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(DuoStrings.formatDate(m.targetDate, store.locale, store.calendar)),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// 4. SHARED SPACE LISTS (Notes, Shopping, Tasks, Travel, Movies, Books, Goals, Wishlists)
class _SharedListsModulePage extends StatefulWidget {
  final DuoStore store;
  const _SharedListsModulePage({required this.store});

  @override
  State<_SharedListsModulePage> createState() => _SharedListsModulePageState();
}

class _SharedListsModulePageState extends State<_SharedListsModulePage> {
  String _selectedType = 'shopping';
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFa = widget.store.isFa;
    final cats = [
      ('shopping', isFa ? 'خرید' : 'Shopping'),
      ('tasks', isFa ? 'کارها' : 'Tasks'),
      ('notes', isFa ? 'یادداشت' : 'Notes'),
      ('travel', isFa ? 'سفر' : 'Travel'),
      ('movies', isFa ? 'فیلم' : 'Movies'),
      ('books', isFa ? 'کتاب' : 'Books'),
      ('goals', isFa ? 'اهداف' : 'Goals'),
    ];

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final items = widget.store.sharedList.where((e) => e.listType == _selectedType).toList();
        return Scaffold(
          appBar: AppBar(title: Text(isFa ? 'فضای مشترک' : 'Shared Space')),
          body: Column(
            children: [
              SizedBox(
                height: 54,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  children: cats
                      .map((c) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              label: Text(c.$2),
                              selected: _selectedType == c.$1,
                              onSelected: (_) => setState(() => _selectedType = c.$1),
                            ),
                          ))
                      .toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        decoration: InputDecoration(hintText: isFa ? 'مورد جدید اضافه کنید...' : 'Add new shared item...'),
                        onSubmitted: (_) => _add(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: _add, child: const Icon(Icons.add_rounded)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final item = items[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: CheckboxListTile(
                          value: item.done,
                          onChanged: (_) => widget.store.toggleSharedListItem(item.id),
                          title: Text(
                            item.title,
                            style: TextStyle(decoration: item.done ? TextDecoration.lineThrough : null),
                          ),
                          secondary: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            onPressed: () => widget.store.removeSharedListItem(item.id),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _add() {
    if (_input.text.trim().isEmpty) return;
    widget.store.addSharedListItem(_selectedType, _input.text.trim());
    _input.clear();
  }
}

// 5. PRIVATE LETTERS (Scheduled & Locked)
class _LettersModulePage extends StatelessWidget {
  final DuoStore store;
  const _LettersModulePage({required this.store});

  @override
  Widget build(BuildContext context) {
    final isFa = store.isFa;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(isFa ? 'نامه‌های خصوصی' : 'Private Letters')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            final t = TextEditingController();
            final b = TextEditingController();
            bool lockFuture = false;
            showDialog<void>(
              context: context,
              builder: (ctx) => StatefulBuilder(
                builder: (ctx, setDlg) => AlertDialog(
                  title: Text(isFa ? 'نوشتن نامه خصوصی' : 'Write Private Letter'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: t, decoration: InputDecoration(labelText: isFa ? 'عنوان نامه' : 'Title')),
                      const SizedBox(height: 10),
                      TextField(controller: b, maxLines: 4, decoration: InputDecoration(labelText: isFa ? 'متن نامه...' : 'Letter content...')),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: lockFuture,
                        onChanged: (v) => setDlg(() => lockFuture = v ?? false),
                        title: Text(isFa ? 'قفل به عنوان کپسول زمان' : 'Seal as locked letter', style: const TextStyle(fontSize: 12.5)),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'انصراف' : 'Cancel')),
                    FilledButton(
                      onPressed: () {
                        if (t.text.trim().isEmpty) return;
                        store.addLetter(PrivateLetter(
                          id: 'lt-${DateTime.now().millisecondsSinceEpoch}',
                          title: t.text.trim(),
                          body: b.text.trim(),
                          createdAt: DateTime.now(),
                          locked: lockFuture,
                        ));
                        Navigator.pop(ctx);
                      },
                      child: Text(isFa ? 'ذخیره نامه' : 'Seal & Save'),
                    ),
                  ],
                ),
              ),
            );
          },
          icon: const Icon(Icons.edit_note_rounded),
          label: Text(isFa ? 'نامه جدید' : 'New Letter'),
        ),
        body: store.letters.isEmpty
            ? Center(child: Text(isFa ? 'هنوز نامه‌ای نوشته نشده است' : 'No private letters yet'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: store.letters.length,
                itemBuilder: (ctx, i) {
                  final l = store.letters[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: ListTile(
                        leading: Icon(l.locked ? Icons.lock_rounded : Icons.mail_outline_rounded, color: DuoColors.rose),
                        title: Text(l.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(DuoStrings.formatDate(l.createdAt, store.locale, store.calendar)),
                        onTap: () => showDialog<void>(
                          context: ctx,
                          builder: (d) => AlertDialog(
                            title: Text(l.title),
                            content: SingleChildScrollView(child: Text(l.body)),
                            actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(isFa ? 'بستن' : 'Close'))],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// 6. DAILY QUESTIONS (No relationship scoring or judgment)
class _DailyQuestionsModulePage extends StatefulWidget {
  final DuoStore store;
  const _DailyQuestionsModulePage({required this.store});

  @override
  State<_DailyQuestionsModulePage> createState() => _DailyQuestionsModulePageState();
}

class _DailyQuestionsModulePageState extends State<_DailyQuestionsModulePage> {
  int _index = 0;
  final _answerCtrl = TextEditingController();

  @override
  void dispose() {
    _answerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFa = widget.store.isFa;
    final questions = [
      ...widget.store.customQuestions,
      isFa ? 'بهترین لحظه آرامش‌بخش این هفته برای تو چه بود؟' : 'What was your calmest moment this week?',
      isFa ? 'اگر فردا یک سفر دوروزه برویم، کجا را انتخاب می‌کنی؟' : 'If we took a 2-day trip tomorrow, where would you go?',
      isFa ? 'کدام کار کوچک من بیشتر از همه حالت را خوب می‌کند؟' : 'Which small daily gesture makes you feel most appreciated?',
    ];
    final current = questions[_index % questions.length];
    final saved = widget.store.questionAnswers[current];

    return Scaffold(
      appBar: AppBar(title: Text(isFa ? 'سوال روزانه' : 'Daily Questions')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      isFa ? 'کارت گفتگو (بدون امتیازدهی)' : 'Conversation Card (No Scoring)',
                      style: const TextStyle(color: DuoColors.darkAccent, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      current,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.45),
                    ),
                    if (saved != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: DuoColors.emerald.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('${isFa ? 'پاسخ ثبت‌شده شما:' : 'Your saved answer:'}\n$saved'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _answerCtrl,
              maxLines: 3,
              decoration: InputDecoration(hintText: isFa ? 'پاسخ خود را بنویسید...' : 'Write your answer...'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton(
                  onPressed: () => setState(() {
                    _index++;
                    _answerCtrl.clear();
                  }),
                  child: Text(isFa ? 'کارت بعدی' : 'Next Card'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    if (_answerCtrl.text.trim().isEmpty) return;
                    widget.store.saveQuestionAnswer(current, _answerCtrl.text.trim());
                    _answerCtrl.clear();
                    setState(() {});
                  },
                  child: Text(isFa ? 'ثبت پاسخ' : 'Save Answer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// 7. OPTIONAL MOOD CHECK-IN
class _MoodModulePage extends StatefulWidget {
  final DuoStore store;
  const _MoodModulePage({required this.store});

  @override
  State<_MoodModulePage> createState() => _MoodModulePageState();
}

class _MoodModulePageState extends State<_MoodModulePage> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFa = widget.store.isFa;
    final moods = isFa
        ? ['آرام', 'سپاسگزار', 'پرانرژی', 'خسته', 'متفکر', 'دلتنگ']
        : ['Calm', 'Grateful', 'Energetic', 'Tired', 'Thoughtful', 'Cozy'];

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(isFa ? 'ثبت حال‌وهوا (اختیاری)' : 'Optional Mood Check-In')),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            TextField(
              controller: _note,
              decoration: InputDecoration(hintText: isFa ? 'یادداشت کوتاه اختیاری...' : 'Optional short note...'),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: moods
                  .map((m) => ActionChip(
                        label: Text(m),
                        onPressed: () {
                          widget.store.addMood(m, _note.text.trim());
                          _note.clear();
                        },
                      ))
                  .toList(),
            ),
            const SizedBox(height: 20),
            for (final e in widget.store.moods)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.wb_sunny_outlined, color: DuoColors.amber),
                    title: Text(e.mood, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(e.note.isEmpty
                        ? DuoStrings.formatDate(e.createdAt, widget.store.locale, widget.store.calendar)
                        : '${e.note} • ${DuoStrings.formatDate(e.createdAt, widget.store.locale, widget.store.calendar)}'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// 8. DATE PLANNER
class _DatePlannerModulePage extends StatelessWidget {
  final DuoStore store;
  const _DatePlannerModulePage({required this.store});

  @override
  Widget build(BuildContext context) {
    final isFa = store.isFa;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(isFa ? 'برنامه‌ریز قرار' : 'Date Planner')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            final t = TextEditingController();
            final p = TextEditingController();
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(isFa ? 'پیشنهاد قرار جدید' : 'Propose a Date'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: t, decoration: InputDecoration(labelText: isFa ? 'فعالیت (مثلاً شام، سینما)' : 'Activity')),
                    const SizedBox(height: 10),
                    TextField(controller: p, decoration: InputDecoration(labelText: isFa ? 'مکان' : 'Place')),
                  ],
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'انصراف' : 'Cancel')),
                  FilledButton(
                    onPressed: () {
                      if (t.text.trim().isEmpty) return;
                      store.addDatePlan(DatePlan(
                        id: 'dp-${DateTime.now().millisecondsSinceEpoch}',
                        title: t.text.trim(),
                        place: p.text.trim(),
                        when: DateTime.now().add(const Duration(days: 2)),
                      ));
                      Navigator.pop(ctx);
                    },
                    child: Text(isFa ? 'ثبت پیشنهاد' : 'Propose'),
                  ),
                ],
              ),
            );
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(isFa ? 'پیشنهاد قرار' : 'Propose Date'),
        ),
        body: store.datePlans.isEmpty
            ? Center(child: Text(isFa ? 'هنوز قراری ثبت نشده است' : 'No date plans proposed yet'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: store.datePlans.length,
                itemBuilder: (_, i) {
                  final d = store.datePlans[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: Icon(
                          d.status == 'confirmed' ? Icons.check_circle_rounded : Icons.event_outlined,
                          color: d.status == 'confirmed' ? DuoColors.emerald : DuoColors.indigo,
                        ),
                        title: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${d.place} • ${DuoStrings.formatDate(d.when, store.locale, store.calendar)}'),
                        trailing: FilledButton.tonal(
                          onPressed: () => store.upvoteDatePlan(d.id),
                          child: Text('👍 ${d.votes}'),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}


// 9. SHARED MINIMAL SKETCH / DOODLE CANVAS (LIVE 2-DEVICE SYNCED)
class _SketchModulePage extends StatefulWidget {
  final DuoStore store;
  const _SketchModulePage({required this.store});

  @override
  State<_SketchModulePage> createState() => _SketchModulePageState();
}

class _SketchModulePageState extends State<_SketchModulePage> {
  final List<double> _activeStroke = [];

  @override
  Widget build(BuildContext context) {
    final isFa = widget.store.isFa;
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(isFa ? 'تخته نقاشی دونفره زنده' : 'Live Shared Sketch'),
          actions: [
            IconButton(
              tooltip: isFa ? 'پاک کردن بوم برای هر دو' : 'Clear Canvas',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: widget.store.clearSketchCanvas,
            ),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth > 0 ? constraints.maxWidth : 1.0;
            final h = constraints.maxHeight > 0 ? constraints.maxHeight : 1.0;
            return GestureDetector(
              onPanStart: (d) {
                _activeStroke
                  ..clear()
                  ..add((d.localPosition.dx / w).clamp(0.0, 1.0))
                  ..add((d.localPosition.dy / h).clamp(0.0, 1.0));
                setState(() {});
              },
              onPanUpdate: (d) {
                _activeStroke
                  ..add((d.localPosition.dx / w).clamp(0.0, 1.0))
                  ..add((d.localPosition.dy / h).clamp(0.0, 1.0));
                setState(() {});
              },
              onPanEnd: (_) {
                if (_activeStroke.length >= 4) {
                  widget.store.addSketchStroke(List<double>.from(_activeStroke));
                }
                _activeStroke.clear();
                setState(() {});
              },
              child: CustomPaint(
                size: Size(w, h),
                painter: _SketchPainter(
                  strokes: widget.store.sketchStrokes,
                  activeStroke: _activeStroke,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  final List<List<double>> strokes;
  final List<double> activeStroke;
  _SketchPainter({required this.strokes, required this.activeStroke});

  void _drawNormalized(Canvas canvas, Size size, List<double> pts, Paint paint) {
    for (int i = 0; i + 3 < pts.length; i += 2) {
      canvas.drawLine(
        Offset(pts[i] * size.width, pts[i + 1] * size.height),
        Offset(pts[i + 2] * size.width, pts[i + 3] * size.height),
        paint,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.2;
    for (final s in strokes) {
      _drawNormalized(canvas, size, s, paint);
    }
    if (activeStroke.length >= 4) {
      _drawNormalized(canvas, size, activeStroke, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SketchPainter oldDelegate) => true;
}

// 10. 100% ON-DEVICE DUO WRAPPED (ANNIVERSARY SUMMARY)
class _WrappedModulePage extends StatelessWidget {
  final DuoStore store;
  const _WrappedModulePage({required this.store});

  @override
  Widget build(BuildContext context) {
    final isFa = store.isFa;
    final stats = [
      (isFa ? 'پیام‌های خصوصی' : 'Private Messages', '${store.messages.length}'),
      (isFa ? 'خاطرات مشترک' : 'Shared Memories', '${store.memories.length}'),
      (isFa ? 'نامه‌های خصوصی' : 'Private Letters', '${store.letters.length}'),
      (isFa ? 'تماس‌های ثبت‌شده' : 'Logged Calls', '${store.callHistory.length}'),
      (isFa ? 'رویدادهای خط زمانی' : 'Timeline Milestones', '${store.timeline.length}'),
      (isFa ? 'قرارهای ثبت‌شده' : 'Date Plans', '${store.datePlans.length}'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(isFa ? 'خلاصه سالگرد (۱۰۰٪ محلی)' : 'DUO Wrapped (On-Device)')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const DuoLogo(size: 56),
                  const SizedBox(height: 14),
                  Text(
                    isFa ? 'آمار خصوصی فضای دونفره شما' : 'Your Private Space Summary',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isFa ? 'محاسبه‌شده کاملاً روی دستگاه شما' : 'Computed 100% locally on your device',
                    style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: stats.length,
            itemBuilder: (_, i) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(stats[i].$1, style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted)),
                    Text(stats[i].$2, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
