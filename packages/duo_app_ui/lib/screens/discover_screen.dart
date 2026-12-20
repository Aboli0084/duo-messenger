import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import '../services/firestore_discover_service.dart';
import '../state/duo_store.dart';
import 'invite_link_sheet.dart';

/// 100% Real Firestore Discover Module (Zero Hardcoded Demo Users).
/// Supports Gender filtering (Men -> Women, Women -> Men, All), 18+ age range,
/// Swipeable OLED editorial cards, full Profile Details sheet, Mutual Match & Safety controls.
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
  RangeValues _ageRange = const RangeValues(18, 45);
  late String _genderFilter; // 'female' | 'male' | 'any'

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _genderFilter = 'any';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.store.refreshDiscoverProfiles();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  String _genderLabel(String g, bool isFa) {
    if (g == 'male') return isFa ? 'آقا' : 'Man';
    if (g == 'female') return isFa ? 'خانم' : 'Woman';
    return isFa ? 'همه' : 'All';
  }

  List<Color> _paletteFor(RealDiscoverUser u) {
    if (u.gender == 'female') return const [Color(0xFF422238), Color(0xFF14111B)];
    return const [Color(0xFF1E2D45), Color(0xFF101521)];
  }

  List<RealDiscoverUser> get _eligibleBrowse => widget.store.discoverUsers
      .where((c) =>
          !widget.store.blockedUids.contains(c.uid) &&
          !widget.store.passedUids.contains(c.uid) &&
          !widget.store.likedUids.contains(c.uid) &&
          (_genderFilter == 'any' || c.gender == _genderFilter) &&
          c.age >= _ageRange.start.round() &&
          c.age <= _ageRange.end.round())
      .toList();

  void _likeCandidate(RealDiscoverUser c) {
    setState(() => _dragX = 0);
    _showMutualMatchDialog(c);
  }

  void _passCandidate(RealDiscoverUser c) {
    setState(() {
      widget.store.passedUids.add(c.uid);
      _dragX = 0;
    });
  }

  void _showFullProfileSheet(RealDiscoverUser c) {
    final isFa = widget.store.isFa;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DuoAvatar(name: c.displayName, size: 64, gradient: _paletteFor(c)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${c.displayName}، ${c.age}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      Text('@${c.username} • ${_genderLabel(c.gender, isFa)}',
                          style: const TextStyle(fontSize: 12.5, color: DuoColors.darkInkMuted)),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const SizedBox(height: 16),
            if (c.approxCity.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: DuoColors.darkAccent),
                    const SizedBox(width: 6),
                    Text(c.approxCity, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            Text(
              c.bio.isEmpty ? (isFa ? 'بدون بیوگرافی' : 'No bio added yet') : c.bio,
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
            if (c.interests.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: c.interests
                    .map((i) => Chip(label: Text(i, style: const TextStyle(fontSize: 12))))
                    .toList(),
              ),
            ],
            const SizedBox(height: 18),
            DuoGradientButton(
              label: isFa ? 'ارسال درخواست اتصال مستقیم' : 'Send Direct Connection Request',
              icon: Icons.favorite_rounded,
              onPressed: () {
                Navigator.pop(ctx);
                _showMutualMatchDialog(c);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showMutualMatchDialog(RealDiscoverUser c) async {
    final isFa = widget.store.isFa;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'ارسال درخواست اتصال' : 'Send Connection Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DuoAvatar(name: c.displayName, size: 70, gradient: _paletteFor(c)),
            const SizedBox(height: 12),
            Text(
              isFa
                  ? 'درخواست اتصال خصوصی برای ${c.displayName} ارسال می‌شود. گفتگو فقط پس از تایید و قبول او باز خواهد شد.'
                  : 'A private 1-to-1 request will be sent to ${c.displayName}. Chat opens only after they accept.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isFa ? 'انصراف' : 'Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isFa ? 'ارسال درخواست' : 'Send Request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final res = await widget.store.sendDiscoverRequest(c);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.ok ? DuoColors.emerald : DuoColors.crimson,
      ),
    );
    if (res.ok) _tabs.animateTo(2);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;

    return Scaffold(
      appBar: AppBar(
        title: Text(isFa ? 'آشنایی' : 'Discover', style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: isFa ? 'لینک دعوت شخصی من / اتصال با کد' : 'My Personal Invite Link',
            icon: const Icon(Icons.qr_code_2_rounded),
            onPressed: () => showPersonalInviteSheet(context, store),
          ),
          IconButton(
            tooltip: isFa ? 'به‌روزرسانی کاربران واقعی' : 'Refresh Live Users',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => store.refreshDiscoverProfiles(),
          ),
          IconButton(
            tooltip: isFa ? 'مخفی‌سازی پروفایل من' : 'Hide My Profile',
            icon: Icon(store.discoverProfileHidden ? Icons.visibility_off_rounded : Icons.visibility_rounded),
            onPressed: store.toggleDiscoverHidden,
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: isFa ? 'مرور' : 'Browse'),
            Tab(text: isFa ? 'جستجو و فیلتر' : 'Search'),
            Tab(
              text: store.incomingRequests.isEmpty
                  ? (isFa ? 'درخواست‌ها' : 'Requests')
                  : (isFa ? 'درخواست‌ها (${store.incomingRequests.length})' : 'Requests (${store.incomingRequests.length})'),
            ),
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
    if (widget.store.loadingDiscover) {
      return const Center(child: CircularProgressIndicator());
    }

    final deck = _eligibleBrowse;
    if (deck.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: DuoGlass(
              borderRadius: BorderRadius.circular(28),
              padding: const EdgeInsets.all(26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DuoLogo(size: 56),
                  const SizedBox(height: 16),
                  Text(
                    isFa ? 'فعلاً کاربر واقعی جدیدی پیدا نشد' : 'No live profiles match right now',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  if (widget.store.discoverDiagnostic != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: DuoColors.crimson.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.store.discoverDiagnostic!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: DuoColors.crimson, fontWeight: FontWeight.w600),
                      ),
                    )
                  else if (widget.store.myProfilePublishedOk)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: DuoColors.emerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        isFa ? 'پروفایل شما در سرور آنلاین است ✓' : 'Your profile is live on server ✓',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11.5, color: DuoColors.emerald, fontWeight: FontWeight.w700),
                      ),
                    ),
                  Text(
                    isFa
                        ? 'فیلتر فعلی: ${_genderLabel(_genderFilter, true)} (${_ageRange.start.round()} تا ${_ageRange.end.round()} سال). تمام کاربران دمو حذف شده‌اند و فقط اکانت‌های واقعی ثبت‌نام‌شده نمایش داده می‌شوند.'
                        : 'Filter: ${_genderLabel(_genderFilter, false)} (${_ageRange.start.round()}–${_ageRange.end.round()}). Only real registered accounts appear here.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: DuoColors.darkInkMuted, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  DuoPillSwitch(
                    labels: [isFa ? 'خانم‌ها' : 'Women', isFa ? 'آقایان' : 'Men', isFa ? 'همه' : 'All'],
                    selectedIndex: _genderFilter == 'female' ? 0 : (_genderFilter == 'male' ? 1 : 2),
                    onChanged: (idx) => setState(() {
                      _genderFilter = idx == 0 ? 'female' : (idx == 1 ? 'male' : 'any');
                    }),
                  ),
                  const SizedBox(height: 14),
                  DuoGradientButton(
                    label: isFa ? 'لینک دعوت شخصی و اتصال مستقیم' : 'My Personal Invite Link',
                    icon: Icons.link_rounded,
                    onPressed: () => showPersonalInviteSheet(context, widget.store),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _genderFilter = 'any';
                        widget.store.passedUids.clear();
                        widget.store.likedUids.clear();
                      });
                      widget.store.refreshDiscoverProfiles();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(isFa ? 'بررسی مجدد کاربران واقعی' : 'Refresh Live Profiles'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final top = deck.first;
    final palette = _paletteFor(top);
    final angle = (_dragX / 450).clamp(-0.22, 0.22);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              // Quick Gender Preference Bar
              DuoPillSwitch(
                labels: [isFa ? 'خانم‌ها' : 'Women', isFa ? 'آقایان' : 'Men', isFa ? 'همه' : 'All'],
                selectedIndex: _genderFilter == 'female' ? 0 : (_genderFilter == 'male' ? 1 : 2),
                onChanged: (idx) => setState(() {
                  _genderFilter = idx == 0 ? 'female' : (idx == 1 ? 'male' : 'any');
                }),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GestureDetector(
                  onTap: () => _showFullProfileSheet(top),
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
                            colors: palette,
                          ),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                        ),
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${_genderLabel(top.gender, isFa)}${top.approxCity.isNotEmpty ? ' • ${top.approxCity}' : ''}',
                                    style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
                                  onPressed: () => _showFullProfileSheet(top),
                                ),
                              ],
                            ),
                            const Spacer(),
                            // Centered Portrait Monogram Spotlight (eliminates empty top void)
                            Center(
                              child: DuoAvatar(
                                name: top.displayName,
                                size: 108,
                                gradient: [DuoColors.darkAccent, palette.first],
                              ),
                            ),
                            const Spacer(),
                            DuoGlass(
                              borderRadius: BorderRadius.circular(22),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${top.displayName}، ${top.age}',
                                    style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
                                  ),
                                  Text('@${top.username}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                                  if (top.bio.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(top.bio, maxLines: 2, overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.45)),
                                  ],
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
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _circleAction(icon: Icons.close_rounded, color: DuoColors.crimson, onTap: () => _passCandidate(top)),
                  _circleAction(icon: Icons.info_outline_rounded, color: DuoColors.indigo, onTap: () => _showFullProfileSheet(top)),
                  _circleAction(icon: Icons.favorite_rounded, color: DuoColors.emerald, onTap: () => _likeCandidate(top)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleAction({required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.14),
          border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
        ),
        child: Icon(icon, color: color, size: 26),
      ),
    );
  }

  Widget _buildSearchTab(bool isFa) {
    final results = widget.store.discoverUsers.where((c) {
      if (widget.store.blockedUids.contains(c.uid)) return false;
      if (_genderFilter != 'any' && c.gender != _genderFilter) return false;
      final q = _searchQuery.toLowerCase();
      final matchesQ = q.isEmpty ||
          c.username.toLowerCase().contains(q) ||
          c.displayName.toLowerCase().contains(q) ||
          c.approxCity.toLowerCase().contains(q);
      return matchesQ && c.age >= _ageRange.start.round() && c.age <= _ageRange.end.round();
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: isFa ? 'جستجوی نام کاربری یا شهر...' : 'Search username or city...',
          ),
        ),
        const SizedBox(height: 12),
        DuoPillSwitch(
          labels: [isFa ? 'خانم‌ها' : 'Women', isFa ? 'آقایان' : 'Men', isFa ? 'همه' : 'All'],
          selectedIndex: _genderFilter == 'female' ? 0 : (_genderFilter == 'male' ? 1 : 2),
          onChanged: (idx) => setState(() {
            _genderFilter = idx == 0 ? 'female' : (idx == 1 ? 'male' : 'any');
          }),
        ),
        const SizedBox(height: 10),
        RangeSlider(
          min: 18,
          max: 60,
          values: _ageRange,
          onChanged: (v) => setState(() => _ageRange = v),
        ),
        if (results.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Text(
              isFa ? 'کاربری با این مشخصات پیدا نشد.' : 'No real users match these filters.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: DuoColors.darkInkMuted),
            ),
          )
        else
          for (final c in results)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  onTap: () => _showFullProfileSheet(c),
                  leading: DuoAvatar(name: c.displayName, gradient: _paletteFor(c)),
                  title: Text('${c.displayName} (${c.age}) • ${_genderLabel(c.gender, isFa)}'),
                  subtitle: Text('@${c.username}${c.approxCity.isNotEmpty ? ' • ${c.approxCity}' : ''}'),
                  trailing: FilledButton.tonal(
                    onPressed: () => _showMutualMatchDialog(c),
                    child: Text(isFa ? 'اتصال' : 'Connect'),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildRequestsTab(bool isFa) {
    final store = widget.store;
    final incoming = store.incomingRequests;
    final outgoing = store.outgoingRequests;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        if (incoming.isEmpty && outgoing.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                isFa
                    ? 'هیچ درخواست اتصال فعالی وجود ندارد. پس از ارسال درخواست، طرف مقابل باید آن را تایید کند تا چت باز شود.'
                    : 'No pending requests. After sending a request, the other person must accept before chat opens.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: DuoColors.darkInkMuted, height: 1.5),
              ),
            ),
          ),
        if (incoming.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              isFa ? 'درخواست‌های دریافتی (منتظر تایید شما)' : 'Incoming Requests',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: DuoColors.emerald),
            ),
          ),
          for (final req in incoming)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        DuoAvatar(name: req.partnerNameFor(store.userUid), size: 46),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(req.partnerNameFor(store.userUid), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              Text(
                                isFa ? 'درخواست ارتباط خصوصی ۱-به-۱ برای شما فرستاده است' : 'Sent you a private 1-to-1 connection request',
                                style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => store.declineOrCancelRequest(req),
                            child: Text(isFa ? 'رد کردن' : 'Decline'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () async {
                              final ok = await store.acceptIncomingRequest(req);
                              if (!mounted) return;
                              if (!ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(isFa ? 'خطا در تایید درخواست' : 'Could not accept request')),
                                );
                              }
                            },
                            child: Text(isFa ? 'قبول و شروع چت ✓' : 'Accept & Chat ✓'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
        ],
        if (outgoing.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              isFa ? 'درخواست‌های ارسالی شما (در انتظار تایید طرف مقابل)' : 'Sent Requests (Awaiting Approval)',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: DuoColors.darkInkMuted),
            ),
          ),
          for (final req in outgoing)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: DuoAvatar(name: req.partnerNameFor(store.userUid)),
                title: Text(req.partnerNameFor(store.userUid), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(isFa ? 'در انتظار تایید طرف مقابل...' : 'Waiting for their acceptance...'),
                trailing: TextButton(
                  onPressed: () => store.declineOrCancelRequest(req),
                  child: Text(isFa ? 'لغو' : 'Cancel', style: const TextStyle(color: DuoColors.crimson)),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
