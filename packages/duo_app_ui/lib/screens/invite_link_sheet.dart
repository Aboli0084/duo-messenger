import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/duo_store.dart';

/// Dedicated full-screen Direct Pairing & Personal Invite Link Tab (Tab 2 for single users).
/// Includes permanent Personal Invite Link, 1-hour Burn-After-Use Invite Link, QR Code, and Direct Code Entry.
class PairDirectScreen extends StatefulWidget {
  final DuoStore store;
  const PairDirectScreen({super.key, required this.store});

  @override
  State<PairDirectScreen> createState() => _PairDirectScreenState();
}

class _PairDirectScreenState extends State<PairDirectScreen> {
  final _linkCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _consent = false;
  String? _error;

  @override
  void dispose() {
    _linkCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;
    final activeCode = store.burnInviteCode ?? store.inviteCode;
    final activeLink = 'https://duo-admin.pages.dev/invite/$activeCode';

    return Scaffold(
      appBar: AppBar(
        title: Text(isFa ? 'اتصال مستقیم' : 'Direct Connect', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // QR & Personal Link
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      DuoQrMatrix(data: activeLink, size: 156),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? DuoColors.darkSurfaceElevated
                              : DuoColors.lightSurfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                activeLink,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                Clipboard.setData(ClipboardData(text: activeLink));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(isFa ? 'لینک دعوت کپی شد' : 'Invite link copied')),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                store.generateBurnAfterUseInvite();
                              },
                              icon: const Icon(Icons.local_fire_department_outlined, size: 17),
                              label: Text(
                                store.burnInviteCode != null
                                    ? (isFa ? 'لینک ۱ ساعته فعال شد' : '1h Burn Link Active')
                                    : (isFa ? 'ساخت لینک یک‌بارمصرف (۱ ساعته)' : 'Create 1h Burn-After-Use Link'),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Enter Partner Link/Code
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isFa ? 'وارد کردن لینک یا کد پارتنر' : 'Enter Partner Link or Code',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _linkCtrl,
                        decoration: InputDecoration(
                          hintText: isFa ? 'لینک یا کد DUO-XXXXXXXX' : 'Paste invite link or DUO-XXXXXXXX',
                          prefixIcon: const Icon(Icons.link_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          hintText: isFa ? 'نام پارتنر' : 'Partner Name',
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _consent,
                        onChanged: (v) => setState(() => _consent = v ?? false),
                        title: Text(
                          isFa ? 'تایید اتصال خصوصی ۱-به-۱' : 'Confirm private 1-to-1 connection',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(_error!, style: const TextStyle(color: DuoColors.crimson, fontSize: 12)),
                        ),
                      DuoGradientButton(
                        label: isFa ? 'اتصال به پارتنر' : 'Connect',
                        onPressed: _consent
                            ? () {
                                final code = DuoStore.parseInviteCode(_linkCtrl.text);
                                if (code == null) {
                                  setState(() => _error = isFa ? 'کد دعوت معتبر نیست' : 'Invalid invite code');
                                  return;
                                }
                                if (code == store.inviteCode || code == store.burnInviteCode) {
                                  setState(() => _error = isFa ? 'کد خودتان قابل استفاده نیست' : 'Cannot use your own code');
                                  return;
                                }
                                HapticFeedback.mediumImpact();
                                store.pairWithPartner(
                                  _nameCtrl.text.trim().isEmpty
                                      ? (isFa ? 'پارتنر من' : 'My Partner')
                                      : _nameCtrl.text.trim(),
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the same Personal Invite & Direct Pair experience as a modal sheet when invoked from Profile/Discover.
void showPersonalInviteSheet(BuildContext context, DuoStore store) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => PairDirectScreen(store: store)));
}
