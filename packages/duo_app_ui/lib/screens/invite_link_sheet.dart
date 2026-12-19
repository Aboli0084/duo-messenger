import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/duo_store.dart';

/// Opens the Personal Invite Link + QR Code + Direct Partner Connection Sheet.
/// Accessible anytime from Discover and Profile/Settings for single users.
void showPersonalInviteSheet(BuildContext context, DuoStore store) {
  final isFa = store.isFa;
  final linkCtrl = TextEditingController();
  final nameCtrl = TextEditingController();
  bool consent = false;
  String? error;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.only(
          left: 14,
          right: 14,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 14,
        ),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const DuoLogo(size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isFa ? 'لینک دعوت شخصی و اتصال مستقیم' : 'Personal Invite Link & Direct Pair',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Center(child: DuoQrMatrix(data: store.personalInviteLink, size: 148)),
                const SizedBox(height: 12),
                // Copyable Personal Invite Link box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? DuoColors.darkSurfaceElevated
                        : DuoColors.lightSurfaceMuted,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          store.personalInviteLink,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: store.personalInviteLink));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isFa
                                  ? 'لینک شخصی شما کپی شد — برای پارتنرتان ارسال کنید'
                                  : 'Personal invite link copied — share it with your partner'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: Text(isFa ? 'کپی لینک' : 'Copy'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 28),
                Text(
                  isFa ? 'لینک یا کد پارتنر خود را دارید؟' : 'Have your partner’s link or code?',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: linkCtrl,
                  decoration: InputDecoration(
                    hintText: isFa ? 'لینک یا کد دعوت (مثلاً DUO-A1B2C3D4)' : 'Paste invite link or DUO-XXXXXXXX code',
                    prefixIcon: const Icon(Icons.link_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    hintText: isFa ? 'نام پارتنر شما' : 'Partner display name',
                    prefixIcon: const Icon(Icons.favorite_border_rounded),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: consent,
                  onChanged: (v) => setSheet(() => consent = v ?? false),
                  title: Text(
                    isFa ? 'تایید رضایت دوطرفه برای اتصال خصوصی ۱-به-۱' : 'Confirm bilateral consent for 1-to-1 space',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(error!, style: const TextStyle(color: DuoColors.crimson, fontSize: 12)),
                  ),
                DuoGradientButton(
                  label: isFa ? 'اتصال مستقیم به پارتنر' : 'Connect Directly with Partner',
                  icon: Icons.link_rounded,
                  onPressed: consent
                      ? () {
                          final code = DuoStore.parseInviteCode(linkCtrl.text);
                          if (code == null) {
                            setSheet(() => error = isFa
                                ? 'لینک یا کد دعوت معتبر نیست (باید شامل DUO- باشد)'
                                : 'Invalid invite link or code (must contain DUO-...)');
                            return;
                          }
                          if (code == store.inviteCode) {
                            setSheet(() => error = isFa
                                ? 'نمی‌توانید به کد دعوت خودتان متصل شوید'
                                : 'You cannot pair with your own invite code');
                            return;
                          }
                          Navigator.pop(ctx);
                          store.pairWithPartner(
                            nameCtrl.text.trim().isEmpty
                                ? (isFa ? 'پارتنر من' : 'My Partner')
                                : nameCtrl.text.trim(),
                          );
                        }
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
