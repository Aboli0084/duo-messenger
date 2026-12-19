import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import '../state/duo_store.dart';

class _DiscoverCandidate {
  final String uid;
  final String name;
  final String username;
  final int age;
  final String approxCity;
  final String bio;
  final List<String> languages;
  final List<String> interests;
  final List<Color> palette;

  const _DiscoverCandidate({
    required this.uid,
    required this.name,
    required this.username,
    required this.age,
    required this.approxCity,
    required this.bio,
    required this.languages,
    required this.interests,
    required this.palette,
  });
}

/// Tinder-inspired Browse + Search + Requests Discover Module (18+ Single Users Only).
/// Never exposes email, phone, device IDs, or exact location.
class DiscoverHubScreen extends StatefulWidget {
  final DuoStore store;
  const DiscoverHubScreen({super.key, required this.store});

  @override
  State<DiscoverHubScreen> createState() => _DiscoverHubScreenState();
}

class _DiscoverHubScreenState extends State<DiscoverHubScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  double _dragX = 0;
  String _searchQuery = '';
  RangeValues _ageRange = const RangeValues(18, 40);

  // Sample development catalog for UI verification before live Firestore Discover index is connected.
  static const List<_DiscoverCandidate> _catalog = [
    _DiscoverCandidate(
      uid: 'cand-1',
      name: 'سارا',
      username: 'sara_art',
      age: 25,
      approxCity: 'تهران (حدودی)',
      bio: 'علاقه‌مند به عکاسی آنالوگ، کافه‌گردی آرام و فیلم‌های کلاسیک.',
      languages: ['فارسی', 'English'],
      interests: ['عکاسی', 'سینما', 'کتاب', 'سفر'],
      palette: [Color(0xFF4A3548), Color(0xFF1F1926)],
    ),
    _DiscoverCandidate(
      uid: 'cand-2',
      name: 'آرش',
      username: 'arash_dev',
      age: 27,
      approxCity: 'شیراز (حدودی)',
      bio: 'طراح محصول، عاشق کوهنوردی، قهوه دمی و موسیقی بی‌کلام.',
      languages: ['فارسی', 'English'],
      interests: ['کوهنوردی', 'طراحی', 'موسیقی', 'قهوه'],
      palette: [Color(0xFF283C4F), Color(0xFF131D28)],
    ),
    _DiscoverCandidate(
      uid: 'cand-3',
      name: 'نیلوفر',
      username: 'niloo_arch',
      age: 24,
      approxCity: 'اصفهان (حدودی)',
      bio: 'معمار، عاشق طراحی مینیمال، آشپزی آخر هفته و پیاده‌روی عصر.',
      languages: ['فارسی'],
      interests: ['معماری', 'آشپزی', 'هنر', 'پادکست'],
      palette: [Color(0xFF4F342C), Color(0xFF1E1513)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  List<_DiscoverCandidate> get _eligibleBrowse => _catalog
      .where((c) =>
          !widget.store.blockedUids.contains(c.uid) &&
          !widget.store.passedUids.contains(c.uid) &&
          !widget.store.likedUids.contains(c.uid) &&
          c.age >= _ageRange.start.round() &&
          c.age <= _ageRange.end.round())
      .toList();

  void _likeCandidate(_DiscoverCandidate c) {
    setState(() {
      widget.store.likedUids.add(c.uid);
      _dragX = 0;
    });
    _showMutualMatchDialog(c);
  }

  void _passCandidate(_DiscoverCandidate c) {
    setState(() {
      widget.store.passedUids.add(c.uid);
      _dragX = 0;
    });
  }

  void _showMutualMatchDialog(_DiscoverCandidate c) {
    final isFa = widget.store.isFa;
    bool bilateralApproved = false;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(isFa ? 'تطابق دوطرفه (Mutual Match)' : 'Mutual Match'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DuoAvatar(name: c.name, size: 74, gradient: c.palette),
              const SizedBox(height: 12),
              Text(
                isFa
                    ? 'شما و ${c.name} علاقه‌مندی متقابل دارید. برای ایجاد فضای دونفره ۱-به-۱، تایید نهایی دوطرفه لازم است.'
                    : 'You and ${c.name} matched! Bilateral final confirmation is required to create your private 1-to-1 space.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: bilateralApproved,
                onChanged: (v) => setDlg(() => bilateralApproved = v ?? false),
                title: Text(
                  isFa ? 'تایید نهایی اتصال (خروج خودکار از Discover)' : 'Confirm final pairing (exits Discover)',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'فعلاً نه' : 'Not Now')),
            FilledButton(
              onPressed: bilateralApproved
                  ? () {
                      Navigator.pop(ctx);
                      widget.store.pairWithPartner(c.name);
                    }
                  : null,
              child: Text(isFa ? 'تایید و شروع چت خصوصی' : 'Confirm & Start Chat'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;

    return Scaffold(
      appBar: AppBar(
        title: Text(isFa ? 'آشنایی (Discover ۱۸+)' : 'Discover (18+ Single)'),
        actions: [
          IconButton(
            tooltip: isFa ? 'مخفی‌سازی پروفایل من' : 'Hide My Profile',
            icon: Icon(store.discoverProfileHidden ? Icons.visibility_off_rounded : Icons.visibility_rounded),
            onPressed: store.toggleDiscoverHidden,
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: isFa ? 'مرور (Swipe)' : 'Browse'),
            Tab(text: isFa ? 'جستجو و فیلتر' : 'Search'),
            Tab(text: isFa ? 'درخواست‌ها' : 'Requests'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildBrowseDeck(isFa),
          _buildSearchTab(isFa),
          _buildRequestsTab(isFa),
        ],
      ),
    );
  }

  Widget _buildBrowseDeck(bool isFa) {
    final deck = _eligibleBrowse;
    if (deck.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore_outlined, size: 52, color: DuoColors.darkAccent),
              const SizedBox(height: 14),
              Text(
                isFa ? 'پروفایل جدیدی در این بازه فیلتر نمانده است' : 'No more profiles match your current filters',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => setState(() {
                  widget.store.passedUids.clear();
                  widget.store.likedUids.clear();
                }),
                child: Text(isFa ? 'بازنشانی مرور' : 'Reset Browse Deck'),
              ),
            ],
          ),
        ),
      );
    }

    final top = deck.first;
    final angle = (_dragX / 450).clamp(-0.22, 0.22);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) => setState(() => _dragX += d.delta.dx),
                  onHorizontalDragEnd: (_) {
                    if (_dragX > 100) {
                      _likeCandidate(top);
                    } else if (_dragX < -100) {
                      _passCandidate(top);
                    } else {
                      setState(() => _dragX = 0);
                    }
                  },
                  child: Transform.translate(
                    offset: Offset(_dragX, 0),
                    child: Transform.rotate(
                      angle: angle,
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: top.palette,
                          ),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Instagram/Tinder Story-style top indicator bars
                            Row(
                              children: List.generate(
                                3,
                                (idx) => Expanded(
                                  child: Container(
                                    height: 3,
                                    margin: const EdgeInsets.symmetric(horizontal: 3),
                                    decoration: BoxDecoration(
                                      color: idx == 0 ? Colors.white : Colors.white.withValues(alpha: 0.28),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.42),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.near_me_rounded, size: 12, color: Colors.white70),
                                      const SizedBox(width: 5),
                                      Text(top.approxCity, style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_horiz_rounded, color: Colors.white),
                                  onSelected: (v) {
                                    if (v == 'block') {
                                      setState(() => widget.store.blockedUids.add(top.uid));
                                    }
                                    if (v == 'report') {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(isFa ? 'گزارش ایمنی ثبت شد' : 'Safety report submitted')),
                                      );
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(value: 'report', child: Text(isFa ? 'گزارش پروفایل' : 'Report Profile')),
                                    PopupMenuItem(
                                      value: 'block',
                                      child: Text(isFa ? 'مسدود کردن (Block)' : 'Block User',
                                          style: const TextStyle(color: DuoColors.crimson)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (_dragX.abs() > 35) ...[
                              const SizedBox(height: 16),
                              Align(
                                alignment: _dragX > 0 ? Alignment.centerLeft : Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: _dragX > 0 ? DuoColors.emerald : DuoColors.crimson,
                                      width: 2.5,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _dragX > 0 ? 'LIKE' : 'PASS',
                                    style: TextStyle(
                                      color: _dragX > 0 ? DuoColors.emerald : DuoColors.crimson,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const Spacer(),
                            // Frosted Glass Bottom Profile Sheet Overlay (Tinder/Hinge 2026 style)
                            DuoGlass(
                              borderRadius: BorderRadius.circular(22),
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      DuoAvatar(name: top.name, size: 52, gradient: [DuoColors.darkAccent, top.palette.first]),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${top.name}، ${top.age}',
                                              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                                            ),
                                            Text('@${top.username}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(top.bio, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.45)),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: top.interests
                                        .map((tag) => Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.14),
                                                borderRadius: BorderRadius.circular(99),
                                              ),
                                              child: Text(tag, style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                                            ))
                                        .toList(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Tactile Tinder-style Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _circleAction(
                    icon: Icons.close_rounded,
                    color: DuoColors.crimson,
                    tooltip: 'Pass',
                    onTap: () => _passCandidate(top),
                  ),
                  _circleAction(
                    icon: Icons.send_rounded,
                    color: DuoColors.indigo,
                    tooltip: isFa ? 'درخواست مستقیم' : 'Direct Request',
                    onTap: () {
                      setState(() => widget.store.directRequestedUids.add(top.uid));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isFa ? 'درخواست اتصال مستقیم (اعتبار ۷ روز) ارسال شد' : 'Direct request sent (7d TTL)')),
                      );
                    },
                  ),
                  _circleAction(
                    icon: Icons.favorite_rounded,
                    color: DuoColors.emerald,
                    tooltip: 'Like',
                    onTap: () => _likeCandidate(top),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleAction({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.14),
            border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
      ),
    );
  }

  Widget _buildSearchTab(bool isFa) {
    final results = _catalog.where((c) {
      if (widget.store.blockedUids.contains(c.uid)) return false;
      final q = _searchQuery.toLowerCase();
      final matchesQ = q.isEmpty ||
          c.username.toLowerCase().contains(q) ||
          c.name.toLowerCase().contains(q) ||
          c.interests.any((i) => i.toLowerCase().contains(q));
      return matchesQ && c.age >= _ageRange.start.round() && c.age <= _ageRange.end.round();
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: isFa ? 'جستجو با نام کاربری یا علایق...' : 'Search by username or interests...',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(isFa
                ? 'بازه سنی: ${_ageRange.start.round()} تا ${_ageRange.end.round()} سال'
                : 'Age Range: ${_ageRange.start.round()}–${_ageRange.end.round()}'),
          ],
        ),
        RangeSlider(
          min: 18,
          max: 60,
          values: _ageRange,
          onChanged: (v) => setState(() => _ageRange = v),
        ),
        const SizedBox(height: 8),
        for (final c in results)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                leading: DuoAvatar(name: c.name, gradient: c.palette),
                title: Text('${c.name} (${c.age}) • @${c.username}'),
                subtitle: Text('${c.approxCity} • ${c.interests.join("، ")}'),
                trailing: FilledButton.tonal(
                  onPressed: () => _showMutualMatchDialog(c),
                  child: Text(isFa ? 'درخواست' : 'Connect'),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRequestsTab(bool isFa) {
    final sent = _catalog.where((c) => widget.store.directRequestedUids.contains(c.uid)).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (sent.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                isFa
                    ? 'هنوز درخواست مستقیمی ارسال نشده است. درخواست‌ها پس از ۷ روز منقضی می‌شوند.'
                    : 'No direct requests sent yet. Pending requests automatically expire after 7 days.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          for (final c in sent)
            Card(
              child: ListTile(
                leading: DuoAvatar(name: c.name, gradient: c.palette),
                title: Text(c.name),
                subtitle: Text(isFa ? 'در انتظار تایید دوطرفه (اعتبار ۷ روز)' : 'Awaiting bilateral consent (7d TTL)'),
                trailing: FilledButton(
                  onPressed: () => widget.store.pairWithPartner(c.name),
                  child: Text(isFa ? 'تایید اتصال' : 'Approve'),
                ),
              ),
            ),
      ],
    );
  }
}
