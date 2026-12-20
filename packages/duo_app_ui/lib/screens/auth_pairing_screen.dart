import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localization/localization.dart';
import '../services/firebase_auth_service.dart';
import '../state/duo_store.dart';

class AuthOnboardingScreen extends StatefulWidget {
  final DuoStore store;
  const AuthOnboardingScreen({super.key, required this.store});

  @override
  State<AuthOnboardingScreen> createState() => _AuthOnboardingScreenState();
}

class _AuthOnboardingScreenState extends State<AuthOnboardingScreen> {
  int _step = 0; // 0: Welcome/Form, 1: Email Verify, 2: Pairing Gate
  bool _isLogin = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _handleCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _verifyCtrl = TextEditingController();
  final _partnerNameCtrl = TextEditingController();
  final _partnerCodeCtrl = TextEditingController();
  int _age = 24;
  String _gender = 'male';
  String _lookingFor = 'female';
  bool _bilateralConsent = false;
  bool _loading = false;
  String? _pendingIdToken;
  String? _pendingRefreshToken;
  String? _pendingUid;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _handleCtrl.dispose();
    _passCtrl.dispose();
    _verifyCtrl.dispose();
    _partnerNameCtrl.dispose();
    _partnerCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final store = widget.store;
    final isFa = store.isFa;
    final email = _emailCtrl.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = isFa ? 'ایمیل معتبر وارد کنید' : 'Enter a valid email address');
      return;
    }
    if (_passCtrl.text.length < 6) {
      setState(() => _error = isFa ? 'رمز عبور حداقل ۶ کاراکتر باشد' : 'Password must be at least 6 characters');
      return;
    }
    if (!_isLogin && _nameCtrl.text.trim().isEmpty) {
      setState(() => _error = isFa ? 'نام نمایشی را وارد کنید' : 'Enter your display name');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });

    await store.authService.bootstrapFromWorker(store.workerBaseUrl);

    final res = _isLogin
        ? await store.authService.signIn(email, _passCtrl.text)
        : await store.authService.signUp(email, _passCtrl.text);

    if (!mounted) return;
    if (!res.ok) {
      setState(() {
        _loading = false;
        _error = FirebaseAuthService.localizeError(res.errorCode ?? 'ERROR', isFa: isFa);
      });
      return;
    }

    _pendingIdToken = res.idToken;
    _pendingRefreshToken = res.refreshToken;
    _pendingUid = res.localId;
    store.activeIdToken = res.idToken;
    store.activeRefreshToken = res.refreshToken;

    if (res.emailVerified) {
      await store.completeSignIn(
        uid: res.localId,
        idToken: res.idToken,
        refreshToken: res.refreshToken,
        name: _nameCtrl.text.trim().isEmpty ? email.split('@').first : _nameCtrl.text.trim(),
        email: email,
        phone: _phoneCtrl.text.trim(),
        handle: _handleCtrl.text.trim().isEmpty ? email.split('@').first : _handleCtrl.text.trim(),
        age: _age,
        gender: _gender,
        lookingFor: _lookingFor,
        isNewSignUp: !_isLogin,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _step = 2;
      });
      return;
    }

    // Send real verification email to user's Gmail/inbox
    final sendErr = res.idToken != null ? await store.authService.sendVerificationEmail(res.idToken!) : 'NO_TOKEN';
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (sendErr != null) {
        _error = FirebaseAuthService.localizeError(sendErr, isFa: isFa);
      } else {
        _info = isFa
            ? 'لینک تایید واقعی به ایمیل $email ارسال شد (پوشه Spam را هم چک کنید).'
            : 'Verification link sent to $email (check Spam folder too).';
        _step = 1;
      }
    });
  }

  Future<void> _confirmVerify() async {
    final store = widget.store;
    final isFa = store.isFa;
    if (_pendingIdToken == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final verified = await store.authService.isEmailVerified(_pendingIdToken!);
    if (!mounted) return;
    setState(() => _loading = false);

    if (!verified) {
      setState(() => _error = isFa
          ? 'ایمیل شما هنوز تایید نشده است. لطفاً ابتدا روی لینک ارسال‌شده به ایمیلتان کلیک کنید.'
          : 'Your email is not verified yet. Please click the link in your inbox first.');
      return;
    }

    // Refresh Firebase JWT so `email_verified: true` is baked into the token for Firestore Security Rules!
    final freshToken = (_pendingRefreshToken != null && _pendingRefreshToken!.isNotEmpty)
        ? (await store.authService.refreshIdToken(_pendingRefreshToken!) ?? _pendingIdToken)
        : _pendingIdToken;

    await store.completeSignIn(
      uid: _pendingUid,
      idToken: freshToken,
      refreshToken: _pendingRefreshToken,
      name: _nameCtrl.text.trim().isEmpty ? _emailCtrl.text.trim().split('@').first : _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      handle: _handleCtrl.text.trim().isEmpty ? _emailCtrl.text.trim().split('@').first : _handleCtrl.text.trim(),
      age: _age,
      gender: _gender,
      lookingFor: _lookingFor,
      isNewSignUp: !_isLogin,
    );
    if (!mounted) return;
    setState(() => _step = 2);
  }

  Future<void> _forgotPassword() async {
    final isFa = widget.store.isFa;
    final email = _emailCtrl.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = isFa
          ? 'ابتدا ایمیل خود را وارد کنید تا لینک بازیابی رمز ارسال شود.'
          : 'Enter your email first to receive a password reset link.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    final err = await widget.store.authService.sendPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (err != null) {
        _error = FirebaseAuthService.localizeError(err, isFa: isFa);
      } else {
        _info = isFa
            ? 'لینک بازیابی رمز عبور به $email ارسال شد.'
            : 'Password reset link sent to $email.';
      }
    });
  }

  Future<void> _resendEmail() async {
    if (_pendingIdToken == null) return;
    final isFa = widget.store.isFa;
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await widget.store.authService.sendVerificationEmail(_pendingIdToken!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (err != null) {
        _error = FirebaseAuthService.localizeError(err, isFa: isFa);
      } else {
        _info = isFa ? 'لینک تایید مجدداً ارسال شد.' : 'Verification link resent.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Subtle warm radial ambient glow
          Positioned(
            top: -120,
            right: -80,
            child: Container(
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    DuoColors.darkAccent.withValues(alpha: isDark ? 0.16 : 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -100,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    DuoColors.indigo.withValues(alpha: isDark ? 0.14 : 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top quick bar: Language & Theme
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      const DuoLogo(size: 38),
                      const SizedBox(width: 10),
                      Text(
                        'DUO',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => store.setLocale(isFa ? DuoLocale.en : DuoLocale.fa),
                        child: Text(isFa ? 'EN' : 'فارسی'),
                      ),
                      IconButton(
                        icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                        onPressed: () => store.setTheme(isDark ? ThemeMode.light : ThemeMode.dark),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: DuoGlass(
                          borderRadius: BorderRadius.circular(28),
                          padding: const EdgeInsets.all(28),
                          child: _step == 0
                              ? _buildAuthForm(context, isFa)
                              : (_step == 1 ? _buildVerifyStep(context, isFa) : _buildPairingGate(context, isFa)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthForm(BuildContext context, bool isFa) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isFa ? 'فضای خصوصی و امن برای دو نفر' : 'One account. One private space for two.',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
        ),
        const SizedBox(height: 8),
        Text(
          isFa
              ? 'رمزنگاری سرتاسری واقعی، ارتباط مستقیم P2P، بدون سرور میانی خوانا.'
              : 'End-to-end encrypted, P2P-first messaging and Couple Space with zero plaintext cloud storage.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? DuoColors.darkInkMuted
                    : DuoColors.lightInkMuted,
              ),
        ),
        const SizedBox(height: 22),
        DuoPillSwitch(
          labels: [isFa ? 'ساخت حساب' : 'Create Account', isFa ? 'ورود' : 'Sign In'],
          selectedIndex: _isLogin ? 1 : 0,
          onChanged: (idx) => setState(() {
            _isLogin = idx == 1;
            _error = null;
          }),
        ),
        const SizedBox(height: 18),
        if (!_isLogin) ...[
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: isFa ? 'نام و نام خانوادگی' : 'Full Name',
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _handleCtrl,
            decoration: InputDecoration(
              labelText: isFa ? 'نام کاربری (@username)' : 'Username (@handle)',
              prefixIcon: const Icon(Icons.alternate_email_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: isFa ? 'شماره تماس (اختیاری)' : 'Phone Number (optional)',
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: isFa ? 'ایمیل' : 'Email Address',
            prefixIcon: const Icon(Icons.mail_outline_rounded),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passCtrl,
          obscureText: true,
          decoration: InputDecoration(
            labelText: isFa ? 'رمز عبور' : 'Password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
          ),
        ),
        if (!_isLogin) ...[
          const SizedBox(height: 14),
          Text(isFa ? 'جنسیت شما' : 'Your Gender', style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted)),
          const SizedBox(height: 6),
          DuoPillSwitch(
            labels: [isFa ? 'آقا (مرد)' : 'Male', isFa ? 'خانم (زن)' : 'Female'],
            selectedIndex: _gender == 'male' ? 0 : 1,
            onChanged: (idx) => setState(() {
              _gender = idx == 0 ? 'male' : 'female';
              _lookingFor = idx == 0 ? 'female' : 'male';
            }),
          ),
          const SizedBox(height: 12),
          Text(isFa ? 'تمایل به آشنایی با' : 'Interested In', style: const TextStyle(fontSize: 12, color: DuoColors.darkInkMuted)),
          const SizedBox(height: 6),
          DuoPillSwitch(
            labels: [isFa ? 'خانم' : 'Women', isFa ? 'آقا' : 'Men', isFa ? 'همه' : 'All'],
            selectedIndex: _lookingFor == 'female' ? 0 : (_lookingFor == 'male' ? 1 : 2),
            onChanged: (idx) => setState(() {
              _lookingFor = idx == 0 ? 'female' : (idx == 1 ? 'male' : 'any');
            }),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(isFa ? 'سن (الزام ۱۸+): $_age سال' : 'Age (18+): $_age'),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: _age > 18 ? () => setState(() => _age--) : null,
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: _age < 80 ? () => setState(() => _age++) : null,
              ),
            ],
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: DuoColors.crimson.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: DuoColors.crimson.withValues(alpha: 0.35)),
            ),
            child: Text(_error!, style: const TextStyle(color: DuoColors.crimson, fontSize: 12.5)),
          ),
        ],
        if (_info != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: DuoColors.emerald.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: DuoColors.emerald.withValues(alpha: 0.35)),
            ),
            child: Text(_info!, style: const TextStyle(color: DuoColors.emerald, fontSize: 12.5)),
          ),
        ],
        const SizedBox(height: 18),
        DuoGradientButton(
          loading: _loading,
          label: _isLogin
              ? (isFa ? 'ادامه و ورود' : 'Continue')
              : (isFa ? 'ثبت‌نام و ارسال لینک تایید ایمیل' : 'Sign Up & Send Verification Link'),
          onPressed: _submitAuth,
        ),
        if (_isLogin) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _loading ? null : _forgotPassword,
              child: Text(
                isFa ? 'فراموشی رمز عبور؟ ارسال لینک بازیابی' : 'Forgot password? Send reset link',
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVerifyStep(BuildContext context, bool isFa) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: DuoColors.brandGradient,
              boxShadow: [
                BoxShadow(
                  color: DuoColors.darkAccent.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.mark_email_unread_rounded, size: 34, color: Colors.white),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          isFa ? 'تایید ایمیل شما' : 'Verify Your Email',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: DuoColors.darkAccent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: DuoColors.darkAccent.withValues(alpha: 0.35)),
            ),
            child: Text(
              _emailCtrl.text.trim(),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: DuoColors.darkAccent),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isFa ? '۱. صندوق ورودی جیمیل (یا Spam) را باز کنید.' : '1. Open your Gmail inbox (or Spam folder).',
                style: const TextStyle(fontSize: 12.5, height: 1.6),
              ),
              Text(
                isFa ? '۲. روی لینک تایید ارسال‌شده کلیک کنید.' : '2. Tap the verification link inside the email.',
                style: const TextStyle(fontSize: 12.5, height: 1.6),
              ),
              Text(
                isFa ? '۳. به برنامه برگردید و دکمه زیر را بزنید.' : '3. Return here and tap the button below.',
                style: const TextStyle(fontSize: 12.5, height: 1.6),
              ),
            ],
          ),
        ),
        if (_info != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: DuoColors.emerald.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_info!, textAlign: TextAlign.center, style: const TextStyle(color: DuoColors.emerald, fontSize: 12)),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: DuoColors.crimson.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: DuoColors.crimson, fontSize: 12)),
          ),
        ],
        const SizedBox(height: 20),
        DuoGradientButton(
          loading: _loading,
          icon: Icons.verified_rounded,
          label: isFa ? 'تایید کردم، بررسی کن و وارد شو' : 'I Verified — Check & Continue',
          onPressed: _confirmVerify,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _loading ? null : _resendEmail,
                child: Text(isFa ? 'ارسال مجدد لینک' : 'Resend Link', style: const TextStyle(fontSize: 12.5)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _step = 0;
                          _error = null;
                        }),
                child: Text(isFa ? 'تغییر ایمیل' : 'Change Email', style: const TextStyle(fontSize: 12.5)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPairingGate(BuildContext context, bool isFa) {
    final store = widget.store;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isFa ? 'اتصال به پارتنر (قفل ۱-به-۱)' : 'Connect Your Partner (1-to-1 Lock)',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          isFa
              ? 'کد دعوت امن خود را برای پارتنرتان بفرستید یا کد او را وارد کنید. همچنین می‌توانید به بخش Discover بروید.'
              : 'Share your QR invite code or enter your partner’s code with bilateral consent — or browse Discover first.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        Center(child: DuoQrMatrix(data: store.inviteCode, size: 152)),
        const SizedBox(height: 10),
        Center(
          child: ActionChip(
            avatar: const Icon(Icons.copy_rounded, size: 16),
            label: Text(store.inviteCode, style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1)),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: store.inviteCode));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isFa ? 'کد دعوت کپی شد' : 'Invite code copied')),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _partnerNameCtrl,
          decoration: InputDecoration(
            labelText: isFa ? 'نام پارتنر' : 'Partner Display Name',
            prefixIcon: const Icon(Icons.favorite_border_rounded),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _partnerCodeCtrl,
          decoration: InputDecoration(
            labelText: isFa ? 'کد دعوت پارتنر (اختیاری)' : 'Partner Invite Token (optional)',
            prefixIcon: const Icon(Icons.qr_code_scanner_rounded),
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _bilateralConsent,
          onChanged: (v) => setState(() => _bilateralConsent = v ?? false),
          title: Text(
            isFa ? 'تایید رضایت دوطرفه و ایجاد فضای خصوصی ۱-به-۱' : 'Confirm bilateral consent for private 1-to-1 space',
            style: const TextStyle(fontSize: 12.5),
          ),
        ),
        const SizedBox(height: 10),
        DuoGradientButton(
          loading: _loading,
          label: isFa ? 'شروع فضای دونفره' : 'Start Private Couple Space',
          icon: Icons.favorite_rounded,
          onPressed: _bilateralConsent
              ? () async {
                  if (_partnerCodeCtrl.text.trim().isEmpty) {
                    setState(() => _error = isFa
                        ? 'لطفاً کد دعوت پارتنرتان را وارد کنید یا از دکمه پایین وارد آشنایی شوید.'
                        : 'Enter your partner’s invite code or explore Discover below.');
                    return;
                  }
                  setState(() {
                    _loading = true;
                    _error = null;
                  });
                  final res = await store.connectByInviteCode(
                    rawInput: _partnerCodeCtrl.text.trim(),
                    fallbackName: _partnerNameCtrl.text.trim(),
                  );
                  if (!mounted) return;
                  setState(() {
                    _loading = false;
                    if (!res.ok) _error = res.message;
                  });
                }
              : null,
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: store.enterDiscoverMode,
          icon: const Icon(Icons.explore_outlined),
          label: Text(isFa ? 'فعلاً پارتنر ندارم — ورود به Discover' : 'No partner yet — Explore Discover'),
        ),
      ],
    );
  }
}

class PinLockScreen extends StatefulWidget {
  final DuoStore store;
  const PinLockScreen({super.key, required this.store});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _entered = '';
  bool _wrong = false;

  void _tapDigit(String d) {
    if (_entered.length >= 4) return;
    setState(() {
      _entered += d;
      _wrong = false;
    });
    if (_entered.length == 4) {
      final ok = widget.store.unlockWithPin(_entered);
      if (!ok) {
        setState(() {
          _wrong = true;
          _entered = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFa = widget.store.isFa;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_rounded, size: 42, color: DuoColors.darkAccent),
              const SizedBox(height: 14),
              Text(
                isFa ? 'قفل امنیتی DUO' : 'DUO App Lock',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                _wrong
                    ? (isFa ? 'رمز اشتباه است، دوباره تلاش کنید' : 'Incorrect PIN, try again')
                    : (isFa ? 'پین ۴ رقمی خود را وارد کنید' : 'Enter your 4-digit PIN'),
                style: TextStyle(color: _wrong ? DuoColors.crimson : null, fontSize: 13),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  final filled = i < _entered.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? DuoColors.darkAccent : Colors.transparent,
                      border: Border.all(color: DuoColors.darkAccent, width: 1.8),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 18,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: [
                  for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'])
                    SizedBox(
                      width: 68,
                      height: 68,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(shape: const CircleBorder()),
                        onPressed: () => _tapDigit(d),
                        child: Text(d, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
