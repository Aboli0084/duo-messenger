import 'dart:io';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../state/duo_store.dart';

/// Dedicated full-screen Direct Pairing & Personal Invite Link Tab (Tab 2 for single users).
/// Features:
/// - Real ISO-18004 Scannable QR Code (qr_flutter)
/// - Real Phone Camera QR Scanner (mobile_scanner)
/// - Live 2-Device Firestore Pairing via `pair_codes` & `live_pairs`
/// - Permanent Personal Link + 1-hour Burn-After-Use Invite Link
class PairDirectScreen extends StatefulWidget {
  final DuoStore store;
  const PairDirectScreen({super.key, required this.store});

  @override
  State<PairDirectScreen> createState() => _PairDirectScreenState();
}

class _PairDirectScreenState extends State<PairDirectScreen> {
  final _linkCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _consent = true;
  bool _connecting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Ensure our personal invite code is published to Firestore as soon as user visits Connect tab
    widget.store.syncPublicDiscoverProfile();
  }

  @override
  void dispose() {
    _linkCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _connectWithCode(String rawInput) async {
    setState(() {
      _connecting = true;
      _error = null;
    });
    final res = await widget.store.connectByInviteCode(
      rawInput: rawInput,
      fallbackName: _nameCtrl.text,
    );
    if (!mounted) return;
    setState(() => _connecting = false);
    if (!res.ok) {
      setState(() => _error = res.message);
      return;
    }
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: DuoColors.emerald,
        content: Text(res.message, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Future<void> _openQrScanner() async {
    final isFa = widget.store.isFa;
    if (!(Platform.isAndroid || Platform.isIOS)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isFa
              ? 'اسکن دوربین QR روی گوشی اندروید و iOS فعال است؛ روی ویندوز لینک یا کد را وارد کنید.'
              : 'Camera QR scanning is available on Android/iOS; paste the link or code on Windows.'),
        ),
      );
      return;
    }

    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => _QrCameraScannerScreen(isFa: isFa)),
    );
    if (scanned != null && scanned.isNotEmpty && mounted) {
      _linkCtrl.text = scanned;
      await _connectWithCode(scanned);
    }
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
        actions: [
          IconButton(
            tooltip: isFa ? 'اسکن QR با دوربین' : 'Scan QR with Camera',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: _openQrScanner,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Scannable QR & Personal Link
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      DuoQrMatrix(data: activeLink, size: 170),
                      const SizedBox(height: 12),
                      Text(
                        activeCode,
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 12),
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
                            child: DuoGradientButton(
                              icon: Icons.qr_code_scanner_rounded,
                              label: isFa ? 'اسکن QR پارتنر با دوربین' : 'Scan Partner QR',
                              onPressed: _openQrScanner,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            store.generateBurnAfterUseInvite();
                            store.syncPublicDiscoverProfile();
                          },
                          icon: const Icon(Icons.local_fire_department_outlined, size: 17),
                          label: Text(
                            store.burnInviteCode != null
                                ? (isFa ? 'لینک یک‌بارمصرف ۱ ساعته فعال شد' : '1h Burn Link Active')
                                : (isFa ? 'ساخت لینک یک‌بارمصرف (۱ ساعته)' : 'Create 1h Burn-After-Use Link'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Enter Partner Link/Code manually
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
                          hintText: isFa ? 'نام دلخواه برای پارتنر (اختیاری)' : 'Partner nickname (optional)',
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
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(_error!, style: const TextStyle(color: DuoColors.crimson, fontSize: 12.5)),
                        ),
                      DuoGradientButton(
                        loading: _connecting,
                        label: isFa ? 'اتصال زنده به پارتنر' : 'Connect Live',
                        onPressed: _consent && !_connecting ? () => _connectWithCode(_linkCtrl.text) : null,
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

class _QrCameraScannerScreen extends StatefulWidget {
  final bool isFa;
  const _QrCameraScannerScreen({required this.isFa});

  @override
  State<_QrCameraScannerScreen> createState() => _QrCameraScannerScreenState();
}

class _QrCameraScannerScreenState extends State<_QrCameraScannerScreen> {
  bool _handled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(widget.isFa ? 'اسکن QR کد پارتنر' : 'Scan Partner QR Code'),
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (_handled) return;
              for (final barcode in capture.barcodes) {
                final val = barcode.rawValue;
                if (val != null && val.isNotEmpty) {
                  _handled = true;
                  HapticFeedback.mediumImpact();
                  Navigator.of(context).pop(val);
                  return;
                }
              }
            },
          ),
          Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 2.5),
            ),
          ),
        ],
      ),
    );
  }
}

void showPersonalInviteSheet(BuildContext context, DuoStore store) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => PairDirectScreen(store: store)));
}
