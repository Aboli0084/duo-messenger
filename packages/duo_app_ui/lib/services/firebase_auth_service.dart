import 'dart:convert';
import 'dart:io';

class FirebaseAuthResult {
  final bool ok;
  final String? idToken;
  final String? refreshToken;
  final String? localId;
  final bool emailVerified;
  final String? errorCode;

  const FirebaseAuthResult({
    required this.ok,
    this.idToken,
    this.refreshToken,
    this.localId,
    this.emailVerified = false,
    this.errorCode,
  });
}

/// Real cross-platform Firebase Auth REST client (Android, iOS, Windows, macOS, Linux)
/// using dart:io HttpClient — zero native plugin build friction.
class FirebaseAuthService {
  String apiKey;
  static const String _base = 'https://identitytoolkit.googleapis.com/v1';

  FirebaseAuthService({required String apiKey}) : apiKey = apiKey.trim();

  bool get isConfigured => apiKey.trim().isNotEmpty;

  /// Dynamically loads the public Firebase Web API Key from our Cloudflare Worker `/v1/client-config`
  /// whenever `--dart-define=DUO_FIREBASE_API_KEY` was omitted or empty in CI.
  Future<void> bootstrapFromWorker(String workerBaseUrl) async {
    if (isConfigured) return;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('${workerBaseUrl.replaceAll(RegExp(r'/+$'), '')}/v1/client-config');
      final req = await client.getUrl(uri);
      final res = await req.close();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
        final key = (data['firebaseWebApiKey'] as String? ?? '').trim();
        if (key.isNotEmpty) {
          apiKey = key;
        }
      }
    } catch (_) {
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _post(String endpoint, Map<String, dynamic> body) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = Uri.parse('$_base/$endpoint?key=${apiKey.trim()}');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
      final res = await req.close();
      final text = await res.transform(utf8.decoder).join();
      final data = (jsonDecode(text) as Map<String, dynamic>?) ?? {};
      data['_status'] = res.statusCode;
      return data;
    } finally {
      client.close(force: true);
    }
  }

  Future<FirebaseAuthResult> signUp(String email, String password) async {
    if (!isConfigured) {
      return const FirebaseAuthResult(ok: false, errorCode: 'NOT_CONFIGURED');
    }
    try {
      final data = await _post('accounts:signUp', {
        'email': email,
        'password': password,
        'returnSecureToken': true,
      });
      if ((data['_status'] as int? ?? 500) >= 400) {
        final err = (data['error'] as Map<String, dynamic>?)?['message'] as String? ?? 'SIGNUP_FAILED';
        return FirebaseAuthResult(ok: false, errorCode: err);
      }
      return FirebaseAuthResult(
        ok: true,
        idToken: data['idToken'] as String?,
        refreshToken: data['refreshToken'] as String?,
        localId: data['localId'] as String?,
        emailVerified: false,
      );
    } catch (_) {
      return const FirebaseAuthResult(ok: false, errorCode: 'NETWORK_ERROR');
    }
  }

  Future<FirebaseAuthResult> signIn(String email, String password) async {
    if (!isConfigured) {
      return const FirebaseAuthResult(ok: false, errorCode: 'NOT_CONFIGURED');
    }
    try {
      final data = await _post('accounts:signInWithPassword', {
        'email': email,
        'password': password,
        'returnSecureToken': true,
      });
      if ((data['_status'] as int? ?? 500) >= 400) {
        final err = (data['error'] as Map<String, dynamic>?)?['message'] as String? ?? 'LOGIN_FAILED';
        return FirebaseAuthResult(ok: false, errorCode: err);
      }
      final idToken = data['idToken'] as String?;
      final verified = idToken != null ? await isEmailVerified(idToken) : false;
      return FirebaseAuthResult(
        ok: true,
        idToken: idToken,
        refreshToken: data['refreshToken'] as String?,
        localId: data['localId'] as String?,
        emailVerified: verified,
      );
    } catch (_) {
      return const FirebaseAuthResult(ok: false, errorCode: 'NETWORK_ERROR');
    }
  }

  /// Triggers Firebase to send a REAL verification link email to the user's inbox.
  Future<String?> sendVerificationEmail(String idToken) async {
    if (!isConfigured) return 'NOT_CONFIGURED';
    try {
      final data = await _post('accounts:sendOobCode', {
        'requestType': 'VERIFY_EMAIL',
        'idToken': idToken,
      });
      if ((data['_status'] as int? ?? 500) >= 400) {
        return (data['error'] as Map<String, dynamic>?)?['message'] as String? ?? 'SEND_EMAIL_FAILED';
      }
      return null;
    } catch (_) {
      return 'NETWORK_ERROR';
    }
  }

  Future<bool> isEmailVerified(String idToken) async {
    if (!isConfigured) return false;
    try {
      final data = await _post('accounts:lookup', {'idToken': idToken});
      final users = data['users'] as List<dynamic>? ?? [];
      if (users.isEmpty) return false;
      return (users.first as Map<String, dynamic>)['emailVerified'] as bool? ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Exchanges a Firebase refreshToken for a fresh idToken (critical after email verification
  /// so the JWT contains `email_verified: true` for Firestore Security Rules).
  Future<String?> refreshIdToken(String refreshToken) async {
    if (!isConfigured || refreshToken.isEmpty) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = Uri.parse('https://securetoken.googleapis.com/v1/token?key=${apiKey.trim()}');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'grant_type': 'refresh_token',
        'refresh_token': refreshToken,
      }));
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final text = await res.transform(utf8.decoder).join();
      final data = jsonDecode(text) as Map<String, dynamic>;
      return data['id_token'] as String?;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    if (!isConfigured) return 'NOT_CONFIGURED';
    try {
      final data = await _post('accounts:sendOobCode', {
        'requestType': 'PASSWORD_RESET',
        'email': email,
      });
      if ((data['_status'] as int? ?? 500) >= 400) {
        return (data['error'] as Map<String, dynamic>?)?['message'] as String? ?? 'RESET_FAILED';
      }
      return null;
    } catch (_) {
      return 'NETWORK_ERROR';
    }
  }

  static String localizeError(String code, {required bool isFa}) {
    if (code.contains('EMAIL_EXISTS')) {
      return isFa ? 'این ایمیل قبلاً ثبت شده است. از بخش «ورود» وارد شوید.' : 'This email is already registered. Please sign in.';
    }
    if (code.contains('INVALID_LOGIN_CREDENTIALS') || code.contains('INVALID_PASSWORD') || code.contains('EMAIL_NOT_FOUND')) {
      return isFa ? 'ایمیل یا رمز عبور اشتباه است.' : 'Invalid email or password.';
    }
    if (code.contains('OPERATION_NOT_ALLOWED')) {
      return isFa ? 'ورود با ایمیل در تنظیمات پروژه فعال نشده است.' : 'Email/Password sign-in is not enabled on the backend.';
    }
    if (code.contains('TOO_MANY_ATTEMPTS')) {
      return isFa ? 'تعداد تلاش‌ها زیاد بود؛ چند دقیقه دیگر امتحان کنید.' : 'Too many attempts. Please try again later.';
    }
    if (code.contains('NETWORK_ERROR')) {
      return isFa ? 'خطای اتصال به اینترنت (در صورت نیاز VPN را بررسی کنید).' : 'Network error. Check your internet connection.';
    }
    if (code.contains('NOT_CONFIGURED')) {
      return isFa ? 'کلید احراز هویت در این بیلد تنظیم نشده است.' : 'Authentication key is not configured in this build.';
    }
    return isFa ? 'خطا در احراز هویت: $code' : 'Authentication error: $code';
  }
}
