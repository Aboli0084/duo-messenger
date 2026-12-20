import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto_core/crypto_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localization/localization.dart';
import 'package:shared_models/shared_models.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_discover_service.dart';
import '../services/live_messaging_service.dart';

class ChatMessageItem {
  final String id;
  final String senderUid; // 'me' or 'partner'
  final MessageType type;
  final MessageState state;
  final String text;
  final String? replyToId;
  final String? replyPreview;
  final int? durationSec;
  final String? fileName;
  final String? mediaLocalPath;
  final int? fileBytes;
  final bool isSilent;
  final bool isEdited;
  final bool isPinned;
  final bool isViewOnce;
  final bool viewOnceConsumed;
  final DateTime? scheduledFor;
  final DateTime? disappearsAt;
  final DateTime createdAt;
  final List<String> reactions;

  const ChatMessageItem({
    required this.id,
    required this.senderUid,
    required this.type,
    required this.state,
    required this.text,
    this.replyToId,
    this.replyPreview,
    this.durationSec,
    this.fileName,
    this.mediaLocalPath,
    this.fileBytes,
    this.isSilent = false,
    this.isEdited = false,
    this.isPinned = false,
    this.isViewOnce = false,
    this.viewOnceConsumed = false,
    this.scheduledFor,
    this.disappearsAt,
    required this.createdAt,
    this.reactions = const [],
  });

  ChatMessageItem copyWith({
    MessageState? state,
    String? text,
    String? mediaLocalPath,
    int? fileBytes,
    bool? isEdited,
    bool? isPinned,
    bool? viewOnceConsumed,
    List<String>? reactions,
  }) =>
      ChatMessageItem(
        id: id,
        senderUid: senderUid,
        type: type,
        state: state ?? this.state,
        text: text ?? this.text,
        replyToId: replyToId,
        replyPreview: replyPreview,
        durationSec: durationSec,
        fileName: fileName,
        mediaLocalPath: mediaLocalPath ?? this.mediaLocalPath,
        fileBytes: fileBytes ?? this.fileBytes,
        isSilent: isSilent,
        isEdited: isEdited ?? this.isEdited,
        isPinned: isPinned ?? this.isPinned,
        isViewOnce: isViewOnce,
        viewOnceConsumed: viewOnceConsumed ?? this.viewOnceConsumed,
        scheduledFor: scheduledFor,
        disappearsAt: disappearsAt,
        createdAt: createdAt,
        reactions: reactions ?? this.reactions,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderUid': senderUid,
        'type': type.name,
        'state': state.name,
        'text': text,
        'replyToId': replyToId,
        'replyPreview': replyPreview,
        'durationSec': durationSec,
        'fileName': fileName,
        'mediaLocalPath': mediaLocalPath,
        'fileBytes': fileBytes,
        'isSilent': isSilent,
        'isEdited': isEdited,
        'isPinned': isPinned,
        'isViewOnce': isViewOnce,
        'viewOnceConsumed': viewOnceConsumed,
        'scheduledFor': scheduledFor?.millisecondsSinceEpoch,
        'disappearsAt': disappearsAt?.millisecondsSinceEpoch,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'reactions': reactions,
      };

  factory ChatMessageItem.fromJson(Map<String, dynamic> j) => ChatMessageItem(
        id: j['id'] as String,
        senderUid: j['senderUid'] as String,
        type: MessageType.values.firstWhere((e) => e.name == j['type'], orElse: () => MessageType.text),
        state: MessageState.values.firstWhere((e) => e.name == j['state'], orElse: () => MessageState.sent),
        text: j['text'] as String? ?? '',
        replyToId: j['replyToId'] as String?,
        replyPreview: j['replyPreview'] as String?,
        durationSec: j['durationSec'] as int?,
        fileName: j['fileName'] as String?,
        mediaLocalPath: j['mediaLocalPath'] as String?,
        fileBytes: j['fileBytes'] as int?,
        isSilent: j['isSilent'] as bool? ?? false,
        isEdited: j['isEdited'] as bool? ?? false,
        isPinned: j['isPinned'] as bool? ?? false,
        isViewOnce: j['isViewOnce'] as bool? ?? false,
        viewOnceConsumed: j['viewOnceConsumed'] as bool? ?? false,
        scheduledFor: j['scheduledFor'] != null ? DateTime.fromMillisecondsSinceEpoch(j['scheduledFor'] as int) : null,
        disappearsAt: j['disappearsAt'] != null ? DateTime.fromMillisecondsSinceEpoch(j['disappearsAt'] as int) : null,
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['createdAt'] as int),
        reactions: (j['reactions'] as List<dynamic>? ?? []).cast<String>(),
      );
}

class MemoryEntry {
  final String id;
  final String title;
  final String description;
  final String category;
  final String? imageLocalPath;
  final DateTime date;
  final bool favorite;
  final int colorSeed;

  const MemoryEntry({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.imageLocalPath,
    required this.date,
    this.favorite = false,
    this.colorSeed = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'imageLocalPath': imageLocalPath,
        'date': date.millisecondsSinceEpoch,
        'favorite': favorite,
        'colorSeed': colorSeed,
      };

  factory MemoryEntry.fromJson(Map<String, dynamic> j) => MemoryEntry(
        id: j['id'] as String,
        title: j['title'] as String,
        description: j['description'] as String,
        category: j['category'] as String,
        imageLocalPath: j['imageLocalPath'] as String?,
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        favorite: j['favorite'] as bool? ?? false,
        colorSeed: j['colorSeed'] as int? ?? 0,
      );
}

class TimelineMilestone {
  final String id;
  final String title;
  final String note;
  final DateTime date;
  final bool isPrivate;

  const TimelineMilestone({
    required this.id,
    required this.title,
    required this.note,
    required this.date,
    this.isPrivate = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'note': note,
        'date': date.millisecondsSinceEpoch,
        'isPrivate': isPrivate,
      };

  factory TimelineMilestone.fromJson(Map<String, dynamic> j) => TimelineMilestone(
        id: j['id'] as String,
        title: j['title'] as String,
        note: j['note'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        isPrivate: j['isPrivate'] as bool? ?? false,
      );
}

class MomentCountdown {
  final String id;
  final String title;
  final String kind; // Birthday, Anniversary, Special
  final DateTime targetDate;

  const MomentCountdown({
    required this.id,
    required this.title,
    required this.kind,
    required this.targetDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'kind': kind,
        'targetDate': targetDate.millisecondsSinceEpoch,
      };

  factory MomentCountdown.fromJson(Map<String, dynamic> j) => MomentCountdown(
        id: j['id'] as String,
        title: j['title'] as String,
        kind: j['kind'] as String,
        targetDate: DateTime.fromMillisecondsSinceEpoch(j['targetDate'] as int),
      );
}

class SharedListItem {
  final String id;
  final String listType; // notes, shopping, tasks, travel, movies, books, goals, wishlist
  final String title;
  final bool done;

  const SharedListItem({
    required this.id,
    required this.listType,
    required this.title,
    this.done = false,
  });

  Map<String, dynamic> toJson() => {'id': id, 'listType': listType, 'title': title, 'done': done};
  factory SharedListItem.fromJson(Map<String, dynamic> j) => SharedListItem(
        id: j['id'] as String,
        listType: j['listType'] as String,
        title: j['title'] as String,
        done: j['done'] as bool? ?? false,
      );
}

class PrivateLetter {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? unlockAt;
  final bool locked;

  const PrivateLetter({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.unlockAt,
    this.locked = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'unlockAt': unlockAt?.millisecondsSinceEpoch,
        'locked': locked,
      };

  factory PrivateLetter.fromJson(Map<String, dynamic> j) => PrivateLetter(
        id: j['id'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['createdAt'] as int),
        unlockAt: j['unlockAt'] != null ? DateTime.fromMillisecondsSinceEpoch(j['unlockAt'] as int) : null,
        locked: j['locked'] as bool? ?? false,
      );
}

class MoodEntry {
  final String id;
  final String mood;
  final String note;
  final DateTime createdAt;

  const MoodEntry({required this.id, required this.mood, required this.note, required this.createdAt});

  Map<String, dynamic> toJson() => {'id': id, 'mood': mood, 'note': note, 'createdAt': createdAt.millisecondsSinceEpoch};
  factory MoodEntry.fromJson(Map<String, dynamic> j) => MoodEntry(
        id: j['id'] as String,
        mood: j['mood'] as String,
        note: j['note'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['createdAt'] as int),
      );
}

class DatePlan {
  final String id;
  final String title;
  final String place;
  final DateTime when;
  final String status; // proposed, confirmed, done
  final int votes;

  const DatePlan({
    required this.id,
    required this.title,
    required this.place,
    required this.when,
    this.status = 'proposed',
    this.votes = 1,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'place': place,
        'when': when.millisecondsSinceEpoch,
        'status': status,
        'votes': votes,
      };

  factory DatePlan.fromJson(Map<String, dynamic> j) => DatePlan(
        id: j['id'] as String,
        title: j['title'] as String,
        place: j['place'] as String,
        when: DateTime.fromMillisecondsSinceEpoch(j['when'] as int),
        status: j['status'] as String? ?? 'proposed',
        votes: j['votes'] as int? ?? 1,
      );
}

class WatchPartyState {
  final String url;
  final bool playing;
  final int positionSec;
  final String updatedBy;
  final int updatedAtMs;

  const WatchPartyState({
    required this.url,
    required this.playing,
    required this.positionSec,
    required this.updatedBy,
    required this.updatedAtMs,
  });
}

class IncomingCallSignal {
  final String callId;
  final String callerName;
  final bool isVideo;
  final String sdp;
  final int createdAtMs;

  const IncomingCallSignal({
    required this.callId,
    required this.callerName,
    required this.isVideo,
    required this.sdp,
    required this.createdAtMs,
  });
}

class CallHistoryEntry {
  final String id;
  final bool isVideo;
  final bool outgoing;
  final int durationSeconds;
  final String qualityAchieved;
  final DateTime timestamp;

  const CallHistoryEntry({
    required this.id,
    required this.isVideo,
    required this.outgoing,
    required this.durationSeconds,
    required this.qualityAchieved,
    required this.timestamp,
  });
}

/// Persistent reactive state engine powering BOTH DUO Mobile and DUO Desktop.
/// Automatically saves all messages, drafts, Couple Space modules, settings, and security state to disk.
class DuoStore extends ChangeNotifier {
  final DuoCryptoEngine crypto = DuoCryptoEngine();

  // App Preferences
  DuoLocale locale = DuoLocale.fa;
  DuoCalendarType calendar = DuoCalendarType.jalali;
  ThemeMode themeMode = ThemeMode.dark;

  // Auth & Profile
  bool isAuthenticated = false;
  bool emailVerified = false;
  String userUid = '';
  String userDisplayName = '';
  String userEmail = '';
  String userPhone = '';
  String userHandle = '';
  String userGender = 'male'; // 'male' | 'female'
  String lookingForGender = 'female'; // 'female' | 'male' | 'any'
  String userBio = '';
  String userCity = '';
  String? avatarLocalPath;
  String quietStatus = ''; // e.g., Working, Commuting, Free to Call, Resting
  String chatCanvasTheme = 'oled'; // 'oled' | 'midnight' | 'graphite'
  bool lowDataMode = false;
  bool screenshotProtection = false;
  DateTime? burnInviteExpiresAt;
  String? burnInviteCode;
  List<String> userInterests = [];
  List<String> userLanguages = ['فارسی'];
  int userAge = 24;
  String? appPin;
  bool isPinLocked = false;

  // Relationship State (One account = One active partner)
  bool hasActivePartner = false;
  String activePairId = '';
  String partnerUid = '';
  String partnerDisplayName = '';
  String inviteCode = '';
  String safetyFingerprint = '';
  String? connectionNotice;

  void clearConnectionNotice() {
    if (connectionNotice == null) return;
    connectionNotice = null;
    notifyListeners();
  }

  String get personalInviteLink => 'https://duo-admin.pages.dev/invite/$inviteCode';

  /// Extracts a valid DUO-XXXXXXXX code from either a full invite link or a bare code.
  static String? parseInviteCode(String raw) {
    final cleaned = raw.trim().toUpperCase();
    final match = RegExp(r'DUO-[A-F0-9]{6,12}').firstMatch(cleaned);
    return match?.group(0);
  }

  // Transport & Live Location
  bool isP2PConnected = true;
  bool isOfflineMode = false;
  DateTime? liveLocationExpiresAt;
  String? liveLocationLabel;
  int? disappearingSeconds; // null = off
  String chatDraft = '';

  // Public client endpoints (overridable via --dart-define; server secrets live ONLY on Cloudflare)
  static const String _envWorker = String.fromEnvironment('DUO_API_URL');
  static const String _envFbProject = String.fromEnvironment('DUO_FIREBASE_PROJECT');
  static const String _envFbKey = String.fromEnvironment('DUO_FIREBASE_API_KEY');

  final String workerBaseUrl = _envWorker.isEmpty
      ? 'https://duo-secondary-api.abolfazleking00.workers.dev'
      : _envWorker;
  final String firebaseProjectId = _envFbProject.isEmpty
      ? 'duo-messenger-ea523'
      : _envFbProject;
  late final FirebaseAuthService authService = FirebaseAuthService(
    apiKey: _envFbKey,
  );
  late final FirestoreDiscoverService discoverService = FirestoreDiscoverService(
    projectId: firebaseProjectId,
  );
  late final LiveMessagingService liveMessaging = LiveMessagingService(
    workerBaseUrl: workerBaseUrl,
  );
  bool cloudWorkerReachable = false;
  String? activeIdToken;
  String? activeRefreshToken;
  Timer? _liveSyncTimer;
  List<RealDiscoverUser> discoverUsers = [];
  List<LivePairRecord> incomingRequests = [];
  List<LivePairRecord> outgoingRequests = [];
  bool loadingDiscover = false;
  bool myProfilePublishedOk = false;
  String? discoverDiagnostic;
  String lastBackupHash = '';
  DateTime? lastBackupAt;

  // Devices (max 1 phone + 1 desktop)
  bool desktopPaired = true;

  // Collections
  List<ChatMessageItem> messages = [];
  List<CallHistoryEntry> callHistory = [];
  List<MemoryEntry> memories = [];
  List<TimelineMilestone> timeline = [];
  List<MomentCountdown> moments = [];
  List<SharedListItem> sharedList = [];
  List<PrivateLetter> letters = [];
  Map<String, String> questionAnswers = {};
  List<String> customQuestions = [];
  List<MoodEntry> moods = [];
  List<DatePlan> datePlans = [];
  List<List<double>> sketchStrokes = [];

  // Discover State (Single 18+ only)
  bool discoverProfileHidden = false;
  Set<String> likedUids = {};
  Set<String> passedUids = {};
  Set<String> blockedUids = {};
  Set<String> directRequestedUids = {};

  bool get isFa => locale == DuoLocale.fa;

  File _stateFile() {
    final base = Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['HOME'] ??
        Directory.systemTemp.path;
    final dir = Directory('$base${Platform.pathSeparator}DUO_Private_Data');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return File('${dir.path}${Platform.pathSeparator}duo_local_state_v2.json');
  }

  Future<void> initialize() async {
    await _ensureCryptoIdentity();
    try {
      final f = _stateFile();
      if (await f.exists()) {
        final raw = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        locale = raw['locale'] == 'en' ? DuoLocale.en : DuoLocale.fa;
        calendar = raw['calendar'] == 'gregorian' ? DuoCalendarType.gregorian : DuoCalendarType.jalali;
        themeMode = ThemeMode.values.firstWhere(
          (e) => e.name == raw['themeMode'],
          orElse: () => ThemeMode.dark,
        );
        isAuthenticated = raw['isAuthenticated'] as bool? ?? false;
        emailVerified = raw['emailVerified'] as bool? ?? false;
        userUid = raw['userUid'] as String? ?? '';
        userDisplayName = raw['userDisplayName'] as String? ?? '';
        userEmail = raw['userEmail'] as String? ?? '';
        userHandle = raw['userHandle'] as String? ?? '';
        userPhone = raw['userPhone'] as String? ?? '';
        userGender = raw['userGender'] as String? ?? 'male';
        lookingForGender = raw['lookingForGender'] as String? ?? 'female';
        userBio = raw['userBio'] as String? ?? '';
        userCity = raw['userCity'] as String? ?? '';
        avatarLocalPath = raw['avatarLocalPath'] as String?;
        quietStatus = raw['quietStatus'] as String? ?? '';
        chatCanvasTheme = raw['chatCanvasTheme'] as String? ?? 'oled';
        lowDataMode = raw['lowDataMode'] as bool? ?? false;
        screenshotProtection = raw['screenshotProtection'] as bool? ?? false;
        userInterests = (raw['userInterests'] as List<dynamic>? ?? []).cast<String>();
        userLanguages = (raw['userLanguages'] as List<dynamic>? ?? ['فارسی']).cast<String>();
        userAge = raw['userAge'] as int? ?? 24;
        appPin = raw['appPin'] as String?;
        isPinLocked = appPin != null && appPin!.isNotEmpty;
        hasActivePartner = raw['hasActivePartner'] as bool? ?? false;
        activePairId = raw['activePairId'] as String? ?? '';
        partnerUid = raw['partnerUid'] as String? ?? '';
        partnerDisplayName = raw['partnerDisplayName'] as String? ?? '';
        activeRefreshToken = raw['activeRefreshToken'] as String?;
        chatDraft = raw['chatDraft'] as String? ?? '';
        lastBackupHash = raw['lastBackupHash'] as String? ?? '';
        if (raw['lastBackupAt'] != null) {
          lastBackupAt = DateTime.fromMillisecondsSinceEpoch(raw['lastBackupAt'] as int);
        }
        messages = (raw['messages'] as List<dynamic>? ?? [])
            .map((e) => ChatMessageItem.fromJson(e as Map<String, dynamic>))
            .toList();
        memories = (raw['memories'] as List<dynamic>? ?? [])
            .map((e) => MemoryEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        timeline = (raw['timeline'] as List<dynamic>? ?? [])
            .map((e) => TimelineMilestone.fromJson(e as Map<String, dynamic>))
            .toList();
        moments = (raw['moments'] as List<dynamic>? ?? [])
            .map((e) => MomentCountdown.fromJson(e as Map<String, dynamic>))
            .toList();
        sharedList = (raw['sharedList'] as List<dynamic>? ?? [])
            .map((e) => SharedListItem.fromJson(e as Map<String, dynamic>))
            .toList();
        letters = (raw['letters'] as List<dynamic>? ?? [])
            .map((e) => PrivateLetter.fromJson(e as Map<String, dynamic>))
            .toList();
        moods = (raw['moods'] as List<dynamic>? ?? [])
            .map((e) => MoodEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        datePlans = (raw['datePlans'] as List<dynamic>? ?? [])
            .map((e) => DatePlan.fromJson(e as Map<String, dynamic>))
            .toList();
        questionAnswers = (raw['questionAnswers'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, v.toString()));
        customQuestions = (raw['customQuestions'] as List<dynamic>? ?? []).cast<String>();
      }
    } catch (_) {
      // Fresh local state if file unreadable
    }
    // Ensure Firebase Web API key is bootstrapped from Cloudflare Worker if CI omitted --dart-define
    await authService.bootstrapFromWorker(workerBaseUrl);

    if (isAuthenticated) {
      if (userUid.isEmpty || activeRefreshToken == null || activeRefreshToken!.isEmpty) {
        // Pre-v4.1 zombie session without refreshToken: require one clean re-login so cloud sync works 100%!
        isAuthenticated = false;
        activeIdToken = null;
        await _persist();
      } else {
        final refreshed = await authService.refreshIdToken(activeRefreshToken!);
        if (refreshed != null && refreshed.isNotEmpty) {
          activeIdToken = refreshed;
          await syncPublicDiscoverProfile();
          await refreshDiscoverProfiles(silent: true);
        } else if (!authService.isConfigured) {
          discoverDiagnostic = isFa ? 'خطا در دریافت تنظیمات سرور' : 'Server config unreachable';
        }
      }
    }
    _startLiveSync();
    notifyListeners();
  }

  /// Guarantees a valid Firebase ID token (waits/refreshes from refreshToken if null or expired).
  Future<String?> ensureFreshToken({bool forceRefresh = false}) async {
    if (!authService.isConfigured) {
      await authService.bootstrapFromWorker(workerBaseUrl);
    }
    if (!forceRefresh && activeIdToken != null && activeIdToken!.isNotEmpty) {
      return activeIdToken;
    }
    if (activeRefreshToken != null && activeRefreshToken!.isNotEmpty) {
      final fresh = await authService.refreshIdToken(activeRefreshToken!);
      if (fresh != null && fresh.isNotEmpty) {
        activeIdToken = fresh;
        return activeIdToken;
      }
    }
    return activeIdToken;
  }

  void _startLiveSync() {
    _liveSyncTimer?.cancel();
    _liveSyncTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) => _pollCloudSync());
  }

  static const _nativeChannel = MethodChannel('app.duo.messenger/security');
  bool isAppInBackground = false;
  IncomingCallSignal? incomingCall;
  String? activeCallId;
  String? activeCallAnswerSdp;
  final List<Map<String, dynamic>> incomingIceCandidates = [];
  bool remoteCallEnded = false;
  WatchPartyState? watchParty;
  final Set<String> _handledSignalIds = {};

  Future<void> triggerNativeNotification({
    required String title,
    required String body,
    bool isCall = false,
  }) async {
    try {
      await _nativeChannel.invokeMethod<void>('showNotification', {
        'title': title,
        'body': body,
        'isCall': isCall,
      });
    } catch (_) {}
  }

  Future<void> sendCallSignal({
    required String type,
    required Map<String, dynamic> data,
  }) async {
    if (!hasActivePartner || userUid.isEmpty) return;
    final token = await ensureFreshToken();
    if (token == null || activePairId.isEmpty) return;
    final now = DateTime.now();
    final msgId = 'sig-${now.microsecondsSinceEpoch}';
    _handledSignalIds.add(msgId);
    final remoteMsg = LiveRemoteMessage(
      id: msgId,
      senderUid: userUid,
      type: type,
      bodyB64: base64Encode(utf8.encode(jsonEncode(data))),
      createdAtMs: now.millisecondsSinceEpoch,
    );
    var ok = await discoverService.pushLiveMessage(idToken: token, pairId: activePairId, msg: remoteMsg);
    if (!ok) {
      final fresh = await ensureFreshToken(forceRefresh: true);
      if (fresh != null) {
        await discoverService.pushLiveMessage(idToken: fresh, pairId: activePairId, msg: remoteMsg);
      }
    }
  }

  void dismissIncomingCall({bool sendDecline = false}) {
    final c = incomingCall;
    incomingCall = null;
    if (sendDecline && c != null) {
      sendCallSignal(type: 'call_end', data: {'callId': c.callId});
    }
    notifyListeners();
  }

  Future<void> sendWatchSync({
    required String url,
    required bool playing,
    required int positionSec,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    watchParty = WatchPartyState(
      url: url,
      playing: playing,
      positionSec: positionSec,
      updatedBy: userUid,
      updatedAtMs: nowMs,
    );
    notifyListeners();
    await sendCallSignal(
      type: 'watch_sync',
      data: {
        'url': url,
        'playing': playing,
        'positionSec': positionSec,
        'updatedAtMs': nowMs,
      },
    );
  }

  void resetActiveCallSignaling(String callId) {
    activeCallId = callId;
    activeCallAnswerSdp = null;
    incomingIceCandidates.clear();
    remoteCallEnded = false;
  }

  bool lastCloudSyncOk = true;
  int _syncTick = 0;
  String _lastAppliedCoupleSyncId = '';

  final Map<String, Map<int, String>> _rxMediaChunks = {};
  final Map<String, ({int total, String ext})> _rxMediaMeta = {};

  Future<RealDiscoverUser?> fetchPartnerProfile() async {
    if (partnerUid.isEmpty) return null;
    final token = await ensureFreshToken();
    if (token == null) return null;
    return discoverService.fetchMyPublicProfile(idToken: token, uid: partnerUid);
  }

  void addSketchStroke(List<double> stroke) {
    sketchStrokes.add(stroke);
    if (sketchStrokes.length > 60) {
      sketchStrokes.removeAt(0);
    }
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void clearSketchCanvas() {
    sketchStrokes.clear();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  Future<void> _pushCoupleSpaceSync() async {
    if (!hasActivePartner || userUid.isEmpty) return;
    final token = await ensureFreshToken();
    if (token == null || activePairId.isEmpty) return;
    final payload = {
      'memories': memories.map((e) => e.toJson()).toList(),
      'timeline': timeline.map((e) => e.toJson()).toList(),
      'moments': moments.map((e) => e.toJson()).toList(),
      'sharedList': sharedList.map((e) => e.toJson()).toList(),
      'letters': letters.map((e) => e.toJson()).toList(),
      'moods': moods.map((e) => e.toJson()).toList(),
      'datePlans': datePlans.map((e) => e.toJson()).toList(),
      'sketchStrokes': sketchStrokes,
      'questionAnswers': questionAnswers,
      'customQuestions': customQuestions,
    };
    final b64 = base64Encode(utf8.encode(jsonEncode(payload)));
    if (b64.length > 64000) return;
    final now = DateTime.now();
    final msgId = 'cs-${now.microsecondsSinceEpoch}';
    _lastAppliedCoupleSyncId = msgId;
    final remoteMsg = LiveRemoteMessage(
      id: msgId,
      senderUid: userUid,
      type: 'couple_sync',
      bodyB64: b64,
      createdAtMs: now.millisecondsSinceEpoch,
    );
    var ok = await discoverService.pushLiveMessage(idToken: token, pairId: activePairId, msg: remoteMsg);
    if (!ok) {
      final fresh = await ensureFreshToken(forceRefresh: true);
      if (fresh != null) {
        await discoverService.pushLiveMessage(idToken: fresh, pairId: activePairId, msg: remoteMsg);
      }
    }
  }

  void _applyCoupleSpaceSync(Map<String, dynamic> raw) {
    if (raw['memories'] is List) {
      memories = (raw['memories'] as List<dynamic>).map((e) => MemoryEntry.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (raw['timeline'] is List) {
      timeline = (raw['timeline'] as List<dynamic>).map((e) => TimelineMilestone.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (raw['moments'] is List) {
      moments = (raw['moments'] as List<dynamic>).map((e) => MomentCountdown.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (raw['sharedList'] is List) {
      sharedList = (raw['sharedList'] as List<dynamic>).map((e) => SharedListItem.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (raw['letters'] is List) {
      letters = (raw['letters'] as List<dynamic>).map((e) => PrivateLetter.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (raw['moods'] is List) {
      moods = (raw['moods'] as List<dynamic>).map((e) => MoodEntry.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (raw['datePlans'] is List) {
      datePlans = (raw['datePlans'] as List<dynamic>).map((e) => DatePlan.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (raw['sketchStrokes'] is List) {
      sketchStrokes = (raw['sketchStrokes'] as List<dynamic>)
          .map((s) => (s as List<dynamic>).map((n) => (n as num).toDouble()).toList())
          .toList();
    }
    if (raw['questionAnswers'] is Map) {
      questionAnswers = (raw['questionAnswers'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v.toString()));
    }
    if (raw['customQuestions'] is List) {
      customQuestions = (raw['customQuestions'] as List<dynamic>).cast<String>();
    }
  }

  Future<void> _pollCloudSync() async {
    if (!isAuthenticated || userUid.isEmpty) return;
    final token = await ensureFreshToken();
    if (token == null || token.isEmpty) return;
    _syncTick++;

    // Always reconcile active pair when unpaired, when activePairId is missing, or every 3rd tick (~4.5s)
    if (!hasActivePartner || activePairId.isEmpty || _syncTick % 3 == 0) {
      final pairs = await discoverService.fetchMyLivePairs(idToken: token, myUid: userUid);
      final active = pairs.where((p) => p.status == 'active').toList()
        ..sort((a, b) => b.pairId.compareTo(a.pairId)); // Always pick the NEWEST active room on BOTH devices!

      if (active.isNotEmpty) {
        final newest = active.first;
        // Clean up any stale older duplicate active rooms so both devices stay in ONE exact room
        for (var i = 1; i < active.length; i++) {
          discoverService.markLivePairUnpaired(idToken: token, pairId: active[i].pairId);
        }
        final switched = !hasActivePartner || activePairId != newest.pairId;
        hasActivePartner = true;
        activePairId = newest.pairId;
        partnerUid = newest.partnerUidFor(userUid);
        partnerDisplayName = newest.partnerNameFor(userUid);
        incomingRequests = [];
        outgoingRequests = [];
        if (switched) {
          connectionNotice = isFa ? 'متصل شدید به $partnerDisplayName ✓' : 'Connected to $partnerDisplayName ✓';
          await _persist();
          await syncPublicDiscoverProfile();
          notifyListeners();
        }
      } else if (hasActivePartner) {
        // The other partner disconnected! Immediately kick this device out of Chat & restore Discover.
        hasActivePartner = false;
        activePairId = '';
        partnerUid = '';
        partnerDisplayName = '';
        _lastAppliedCoupleSyncId = '';
        likedUids.clear();
        passedUids.clear();
        directRequestedUids.clear();
        messages.clear();
        memories.clear();
        timeline.clear();
        moments.clear();
        sharedList.clear();
        letters.clear();
        moods.clear();
        datePlans.clear();
        questionAnswers.clear();
        connectionNotice = isFa ? 'ارتباط توسط پارتنر قطع شد' : 'Partner disconnected';
        await _persist();
        await syncPublicDiscoverProfile();
        await refreshDiscoverProfiles();
        notifyListeners();
        return;
      } else {
        final newIncoming = pairs.where((p) => p.isIncomingFor(userUid)).toList();
        final newOutgoing = pairs.where((p) => p.isOutgoingFor(userUid)).toList();
        if (newIncoming.length != incomingRequests.length || newOutgoing.length != outgoingRequests.length) {
          incomingRequests = newIncoming;
          outgoingRequests = newOutgoing;
          notifyListeners();
        }
        // Auto-refresh Discover profiles in background every ~9 seconds while unpaired!
        if (_syncTick % 6 == 0 && !discoverProfileHidden) {
          await refreshDiscoverProfiles(silent: true);
        }
        return;
      }
    }

    if (hasActivePartner && activePairId.isNotEmpty) {
      var remote = await discoverService.fetchLiveMessages(idToken: activeIdToken!, pairId: activePairId);
      if (remote == null) {
        final fresh = await ensureFreshToken(forceRefresh: true);
        if (fresh != null) {
          remote = await discoverService.fetchLiveMessages(idToken: fresh, pairId: activePairId);
        }
      }
      if (remote == null) {
        if (lastCloudSyncOk) {
          lastCloudSyncOk = false;
          notifyListeners();
        }
        return;
      }
      if (!lastCloudSyncOk) {
        lastCloudSyncOk = true;
        notifyListeners();
      }
      bool changed = false;
      final existingIds = messages.map((m) => m.id).toSet();
      LiveRemoteMessage? newestCoupleSync;
      for (final rm in remote) {
        if (rm.type == 'couple_sync') {
          if (newestCoupleSync == null || rm.createdAtMs > newestCoupleSync.createdAtMs) {
            newestCoupleSync = rm;
          }
          continue;
        }
        // Live Chunked Media Reassembly (Voice / Round Video / Small Files up to 500 KB)
        if (rm.type == 'media_chunk') {
          if (_handledSignalIds.contains(rm.id)) continue;
          _handledSignalIds.add(rm.id);
          if (rm.senderUid == userUid) continue;
          try {
            final ev = jsonDecode(utf8.decode(base64Decode(rm.bodyB64))) as Map<String, dynamic>;
            final targetId = ev['targetId'] as String? ?? '';
            final idx = ev['idx'] as int? ?? 0;
            final total = ev['total'] as int? ?? 1;
            final ext = ev['ext'] as String? ?? 'bin';
            final data = ev['data'] as String? ?? '';
            if (targetId.isNotEmpty && data.isNotEmpty) {
              _rxMediaChunks.putIfAbsent(targetId, () => {})[idx] = data;
              _rxMediaMeta[targetId] = (total: total, ext: ext);
              if (_rxMediaChunks[targetId]!.length >= total) {
                final joined = StringBuffer();
                for (var i = 0; i < total; i++) {
                  joined.write(_rxMediaChunks[targetId]![i] ?? '');
                }
                final bytes = base64Decode(joined.toString());
                final outPath = '${Directory.systemTemp.path}${Platform.pathSeparator}duo_rx_$targetId.$ext';
                File(outPath).writeAsBytesSync(bytes, flush: true);
                final mIdx = messages.indexWhere((m) => m.id == targetId);
                if (mIdx >= 0) {
                  messages[mIdx] = messages[mIdx].copyWith(mediaLocalPath: outPath, fileBytes: bytes.length);
                  changed = true;
                }
                _rxMediaChunks.remove(targetId);
              }
            }
          } catch (_) {}
          continue;
        }
        // Live Watch Together (Co-Watch Movie Room) Sync
        if (rm.type == 'watch_sync') {
          if (_handledSignalIds.contains(rm.id)) continue;
          _handledSignalIds.add(rm.id);
          if (rm.senderUid != userUid) {
            try {
              final ev = jsonDecode(utf8.decode(base64Decode(rm.bodyB64))) as Map<String, dynamic>;
              final url = ev['url'] as String? ?? '';
              if (url.isNotEmpty) {
                watchParty = WatchPartyState(
                  url: url,
                  playing: ev['playing'] as bool? ?? false,
                  positionSec: ev['positionSec'] as int? ?? 0,
                  updatedBy: rm.senderUid,
                  updatedAtMs: ev['updatedAtMs'] as int? ?? rm.createdAtMs,
                );
                changed = true;
              }
            } catch (_) {}
          }
          continue;
        }
        // Live Reactions / Edits / Delete-for-Everyone events
        if (rm.type == 'msg_event') {
          if (_handledSignalIds.contains(rm.id)) continue;
          _handledSignalIds.add(rm.id);
          if (rm.senderUid != userUid) {
            try {
              final ev = jsonDecode(utf8.decode(base64Decode(rm.bodyB64))) as Map<String, dynamic>;
              final action = ev['action'] as String? ?? '';
              final targetId = ev['targetId'] as String? ?? '';
              final idx = messages.indexWhere((m) => m.id == targetId);
              if (idx >= 0) {
                if (action == 'react') {
                  final emoji = ev['emoji'] as String? ?? '❤️';
                  final list = List<String>.from(messages[idx].reactions);
                  if (list.contains(emoji)) {
                    list.remove(emoji);
                  } else {
                    list.add(emoji);
                  }
                  messages[idx] = messages[idx].copyWith(reactions: list);
                  changed = true;
                } else if (action == 'edit') {
                  final newText = ev['text'] as String? ?? '';
                  if (newText.isNotEmpty) {
                    messages[idx] = messages[idx].copyWith(text: newText, isEdited: true);
                    changed = true;
                  }
                } else if (action == 'delete') {
                  messages.removeAt(idx);
                  changed = true;
                }
              }
            } catch (_) {}
          }
          continue;
        }
        // Live 2-Device WebRTC Call Signaling
        if (rm.type == 'call_offer' || rm.type == 'call_answer' || rm.type == 'call_ice' || rm.type == 'call_end') {
          if (_handledSignalIds.contains(rm.id)) continue;
          _handledSignalIds.add(rm.id);
          if (rm.senderUid == userUid) continue;
          try {
            final ev = jsonDecode(utf8.decode(base64Decode(rm.bodyB64))) as Map<String, dynamic>;
            final callId = ev['callId'] as String? ?? '';
            final ageMs = DateTime.now().millisecondsSinceEpoch - rm.createdAtMs;
            if (rm.type == 'call_offer' && ageMs < 60000) {
              final isVid = ev['isVideo'] as bool? ?? false;
              incomingCall = IncomingCallSignal(
                callId: callId,
                callerName: partnerDisplayName.isEmpty ? 'DUO Partner' : partnerDisplayName,
                isVideo: isVid,
                sdp: ev['sdp'] as String? ?? '',
                createdAtMs: rm.createdAtMs,
              );
              triggerNativeNotification(
                title: isFa
                    ? (isVid ? 'تماس تصویری ورودی' : 'تماس صوتی ورودی')
                    : (isVid ? 'Incoming Video Call' : 'Incoming Voice Call'),
                body: '${partnerDisplayName.isEmpty ? 'DUO' : partnerDisplayName} ...',
                isCall: true,
              );
              changed = true;
            } else if (rm.type == 'call_answer' && callId == activeCallId) {
              activeCallAnswerSdp = ev['sdp'] as String?;
              changed = true;
            } else if (rm.type == 'call_ice' && (callId == activeCallId || callId == incomingCall?.callId)) {
              incomingIceCandidates.add(ev);
              changed = true;
            } else if (rm.type == 'call_end') {
              if (incomingCall?.callId == callId) incomingCall = null;
              if (activeCallId == callId) remoteCallEnded = true;
              changed = true;
            }
          } catch (_) {}
          continue;
        }

        final serverTime = DateTime.fromMillisecondsSinceEpoch(
          rm.createdAtMs > 0 ? rm.createdAtMs : DateTime.now().millisecondsSinceEpoch,
        );
        if (existingIds.contains(rm.id)) {
          // Sync local message timestamp to Firestore's authoritative server clock so Phone & PC order match 100%
          final idx = messages.indexWhere((m) => m.id == rm.id);
          if (idx >= 0 && (messages[idx].createdAt.millisecondsSinceEpoch - serverTime.millisecondsSinceEpoch).abs() > 1500) {
            final cur = messages[idx];
            messages[idx] = ChatMessageItem(
              id: cur.id,
              senderUid: cur.senderUid,
              type: cur.type,
              state: cur.state,
              text: cur.text,
              replyToId: cur.replyToId,
              replyPreview: cur.replyPreview,
              reactions: cur.reactions,
              isPinned: cur.isPinned,
              isEdited: cur.isEdited,
              isSilent: cur.isSilent,
              isViewOnce: cur.isViewOnce,
              viewOnceConsumed: cur.viewOnceConsumed,
              durationSec: cur.durationSec,
              fileName: cur.fileName,
              mediaLocalPath: cur.mediaLocalPath,
              fileBytes: cur.fileBytes,
              scheduledFor: cur.scheduledFor,
              disappearsAt: cur.disappearsAt,
              createdAt: serverTime,
            );
            changed = true;
          }
          continue;
        }
        String decodedText = '';
        String? replyToId;
        String? replyPreview;
        int? durationSec;
        String? fileName;
        String? rxMediaPath;
        bool isSilent = false;
        bool isViewOnce = false;
        try {
          final rawStr = utf8.decode(base64Decode(rm.bodyB64));
          if (rawStr.startsWith('{') && rawStr.contains('"v":2')) {
            final env = jsonDecode(rawStr) as Map<String, dynamic>;
            decodedText = env['text'] as String? ?? '';
            replyToId = env['replyToId'] as String?;
            replyPreview = env['replyPreview'] as String?;
            durationSec = env['durationSec'] as int?;
            fileName = env['fileName'] as String?;
            isSilent = env['isSilent'] as bool? ?? false;
            isViewOnce = env['isViewOnce'] as bool? ?? false;
            final inlineB64 = env['mediaB64'] as String?;
            final mediaExt = env['mediaExt'] as String? ?? 'm4a';
            if (inlineB64 != null && inlineB64.isNotEmpty) {
              final bytes = base64Decode(inlineB64);
              final outPath = '${Directory.systemTemp.path}${Platform.pathSeparator}duo_rx_${rm.id}.$mediaExt';
              File(outPath).writeAsBytesSync(bytes, flush: true);
              rxMediaPath = outPath;
            }
          } else {
            decodedText = rawStr;
          }
        } catch (_) {
          decodedText = rm.bodyB64;
        }
        final isPartnerMsg = rm.senderUid != userUid;
        messages.add(ChatMessageItem(
          id: rm.id,
          senderUid: isPartnerMsg ? 'partner' : 'me',
          type: MessageType.values.firstWhere((e) => e.name == rm.type, orElse: () => MessageType.text),
          state: MessageState.delivered,
          text: decodedText,
          replyToId: replyToId,
          replyPreview: replyPreview,
          durationSec: durationSec,
          fileName: fileName,
          mediaLocalPath: rxMediaPath,
          isSilent: isSilent,
          isViewOnce: isViewOnce,
          createdAt: serverTime,
        ));
        if (isPartnerMsg && !isSilent && isAppInBackground) {
          triggerNativeNotification(
            title: partnerDisplayName.isEmpty ? 'DUO' : partnerDisplayName,
            body: isViewOnce ? (isFa ? 'پیام یک‌بار مصرف جدید' : 'New view-once message') : decodedText,
          );
        }
        changed = true;
      }
      if (newestCoupleSync != null &&
          newestCoupleSync.id != _lastAppliedCoupleSyncId &&
          newestCoupleSync.senderUid != userUid) {
        try {
          final decoded = jsonDecode(utf8.decode(base64Decode(newestCoupleSync.bodyB64))) as Map<String, dynamic>;
          _applyCoupleSpaceSync(decoded);
          _lastAppliedCoupleSyncId = newestCoupleSync.id;
          changed = true;
        } catch (_) {}
      }
      if (changed) {
        messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        await _persist();
        notifyListeners();
      }
    }
  }

  /// Sends a REAL 2-way Discover connection request (`status: 'pending'`). Chat will NOT open until the other user accepts!
  Future<({bool ok, String message})> sendDiscoverRequest(RealDiscoverUser candidate) async {
    final token = await ensureFreshToken();
    if (token == null || userUid.isEmpty) {
      return (ok: false, message: isFa ? 'ابتدا وارد حساب تاییدشده خود شوید.' : 'Please sign in first.');
    }
    var rec = await discoverService.sendConnectionRequest(
      idToken: token,
      myUid: userUid,
      myName: userDisplayName.isEmpty ? 'DUO User' : userDisplayName,
      partnerUid: candidate.uid,
      partnerName: candidate.displayName,
    );
    if (rec == null) {
      final fresh = await ensureFreshToken(forceRefresh: true);
      if (fresh != null) {
        rec = await discoverService.sendConnectionRequest(
          idToken: fresh,
          myUid: userUid,
          myName: userDisplayName.isEmpty ? 'DUO User' : userDisplayName,
          partnerUid: candidate.uid,
          partnerName: candidate.displayName,
        );
      }
    }
    if (rec == null) {
      return (ok: false, message: isFa ? 'ارسال درخواست ناموفق بود. دوباره تلاش کنید.' : 'Could not send request.');
    }
    likedUids.add(candidate.uid);
    directRequestedUids.add(candidate.uid);
    outgoingRequests = [...outgoingRequests.where((p) => p.pairId != rec!.pairId), rec];
    notifyListeners();
    return (
      ok: true,
      message: isFa
          ? 'درخواست اتصال برای ${candidate.displayName} ارسال شد. پس از تایید او چت باز می‌شود.'
          : 'Request sent to ${candidate.displayName}. Chat opens once they accept.',
    );
  }

  /// Accepts an incoming Discover request (`pending` -> `active`) and opens live chat for BOTH users.
  Future<bool> acceptIncomingRequest(LivePairRecord req) async {
    if (activeIdToken == null || userUid.isEmpty) return false;
    var ok = await discoverService.acceptConnectionRequest(idToken: activeIdToken!, pairId: req.pairId);
    if (!ok && activeRefreshToken != null && activeRefreshToken!.isNotEmpty) {
      final fresh = await authService.refreshIdToken(activeRefreshToken!);
      if (fresh != null) {
        activeIdToken = fresh;
        ok = await discoverService.acceptConnectionRequest(idToken: activeIdToken!, pairId: req.pairId);
      }
    }
    if (!ok) return false;
    activePairId = req.pairId;
    partnerUid = req.partnerUidFor(userUid);
    final pName = req.partnerNameFor(userUid);
    incomingRequests = [];
    outgoingRequests = [];
    connectionNotice = isFa ? 'اتصال دوطرفه با $pName برقرار شد ✓' : 'Mutual connection active with $pName ✓';
    pairWithPartner(pName);
    return true;
  }

  /// Declines an incoming request or cancels an outgoing pending request.
  Future<void> declineOrCancelRequest(LivePairRecord req) async {
    if (activeIdToken != null) {
      await discoverService.markLivePairUnpaired(idToken: activeIdToken!, pairId: req.pairId);
    }
    incomingRequests.removeWhere((p) => p.pairId == req.pairId);
    outgoingRequests.removeWhere((p) => p.pairId == req.pairId);
    notifyListeners();
  }

  @override
  void dispose() {
    _liveSyncTimer?.cancel();
    super.dispose();
  }

  Future<void> _ensureCryptoIdentity() async {
    final myBundle = await crypto.generateDeviceIdentity();
    final partnerBundle = await crypto.generateDeviceIdentity();
    final pubA = await myBundle.x25519PublicKeyB64();
    final pubB = await partnerBundle.x25519PublicKeyB64();
    safetyFingerprint = IdentityKeyBundle.computeSafetyFingerprint(pubA, pubB);
    inviteCode = 'DUO-${safetyFingerprint.substring(0, 8)}';
  }

  Future<void> _persist() async {
    try {
      final data = {
        'locale': locale.name,
        'calendar': calendar.name,
        'themeMode': themeMode.name,
        'isAuthenticated': isAuthenticated,
        'emailVerified': emailVerified,
        'userUid': userUid,
        'userDisplayName': userDisplayName,
        'userEmail': userEmail,
        'userPhone': userPhone,
        'userHandle': userHandle,
        'userGender': userGender,
        'lookingForGender': lookingForGender,
        'userBio': userBio,
        'userCity': userCity,
        'avatarLocalPath': avatarLocalPath,
        'quietStatus': quietStatus,
        'chatCanvasTheme': chatCanvasTheme,
        'lowDataMode': lowDataMode,
        'screenshotProtection': screenshotProtection,
        'userInterests': userInterests,
        'userLanguages': userLanguages,
        'userAge': userAge,
        'appPin': appPin,
        'hasActivePartner': hasActivePartner,
        'activePairId': activePairId,
        'partnerUid': partnerUid,
        'partnerDisplayName': partnerDisplayName,
        'activeRefreshToken': activeRefreshToken,
        'chatDraft': chatDraft,
        'lastBackupHash': lastBackupHash,
        'lastBackupAt': lastBackupAt?.millisecondsSinceEpoch,
        'messages': messages.map((e) => e.toJson()).toList(),
        'memories': memories.map((e) => e.toJson()).toList(),
        'timeline': timeline.map((e) => e.toJson()).toList(),
        'moments': moments.map((e) => e.toJson()).toList(),
        'sharedList': sharedList.map((e) => e.toJson()).toList(),
        'letters': letters.map((e) => e.toJson()).toList(),
        'moods': moods.map((e) => e.toJson()).toList(),
        'datePlans': datePlans.map((e) => e.toJson()).toList(),
        'questionAnswers': questionAnswers,
        'customQuestions': customQuestions,
      };
      await _stateFile().writeAsString(jsonEncode(data));
    } catch (_) {}
  }

  // --- Auth & Pairing ---
  Future<void> completeSignIn({
    String? uid,
    String? idToken,
    String? refreshToken,
    required String name,
    required String email,
    required String handle,
    required int age,
    String phone = '',
    String gender = 'male',
    String lookingFor = 'female',
    String city = '',
    String bio = '',
    bool isNewSignUp = false,
  }) async {
    if (uid != null && uid.isNotEmpty) userUid = uid;
    if (idToken != null && idToken.isNotEmpty) activeIdToken = idToken;
    if (refreshToken != null && refreshToken.isNotEmpty) activeRefreshToken = refreshToken;
    userEmail = email.trim();
    if (phone.trim().isNotEmpty) userPhone = phone.trim();

    // Returning user (or reinstall/update): restore saved profile from Firestore FIRST so edits are never overwritten by Gmail defaults!
    RealDiscoverUser? serverProfile;
    if (!isNewSignUp && activeIdToken != null && userUid.isNotEmpty) {
      serverProfile = await discoverService.fetchMyPublicProfile(idToken: activeIdToken!, uid: userUid);
    }

    if (serverProfile != null) {
      userDisplayName = serverProfile.displayName;
      userHandle = serverProfile.username;
      userGender = serverProfile.gender;
      lookingForGender = serverProfile.lookingFor;
      userAge = serverProfile.age;
      userCity = serverProfile.approxCity;
      userBio = serverProfile.bio;
      userInterests = List<String>.from(serverProfile.interests);
      if (serverProfile.languages.isNotEmpty) {
        userLanguages = List<String>.from(serverProfile.languages);
      }
      if (serverProfile.inviteCode.isNotEmpty) {
        inviteCode = serverProfile.inviteCode;
      }
    } else {
      userDisplayName = name.trim();
      userHandle = handle.trim().replaceAll('@', '');
      userAge = age;
      userGender = gender;
      lookingForGender = lookingFor;
      if (city.isNotEmpty) userCity = city.trim();
      if (bio.isNotEmpty) userBio = bio.trim();
    }

    isAuthenticated = true;
    emailVerified = true;
    await _persist();
    await syncPublicDiscoverProfile();
    await _pollCloudSync();
    _startLiveSync();
    notifyListeners();
  }

  /// Connects directly with a partner using their personal invite code via live Firestore `pair_codes` & `live_pairs`.
  Future<({bool ok, String message})> connectByInviteCode({
    required String rawInput,
    String fallbackName = '',
  }) async {
    final code = parseInviteCode(rawInput);
    if (code == null) {
      return (ok: false, message: isFa ? 'کد یا لینک دعوت معتبر نیست' : 'Invalid invite link or code');
    }
    if (code == inviteCode || code == burnInviteCode) {
      return (ok: false, message: isFa ? 'نمی‌توانید به کد دعوت خودتان متصل شوید' : 'Cannot pair with your own code');
    }

    final token = await ensureFreshToken();
    if (token != null && userUid.isNotEmpty) {
      var target = await discoverService.lookupPairCode(idToken: token, code: code);
      if (target == null) {
        final refreshed = await ensureFreshToken(forceRefresh: true);
        if (refreshed != null) {
          target = await discoverService.lookupPairCode(idToken: refreshed, code: code);
        }
      }
      if (target != null && target.uid != userUid) {
        final pair = await discoverService.createLivePair(
          idToken: activeIdToken!,
          myUid: userUid,
          myName: userDisplayName.isEmpty ? 'DUO User' : userDisplayName,
          partnerUid: target.uid,
          partnerName: fallbackName.trim().isEmpty ? target.displayName : fallbackName.trim(),
        );
        if (pair != null) {
          activePairId = pair.pairId;
          partnerUid = target.uid;
          final pName = pair.partnerNameFor(userUid);
          connectionNotice = isFa ? 'اتصال زنده با $pName برقرار شد ✓' : 'Connected live with $pName ✓';
          pairWithPartner(pName);
          return (
            ok: true,
            message: connectionNotice!,
          );
        }
      }
      if (target != null && target.uid == userUid) {
        return (
          ok: false,
          message: isFa ? 'نمی‌توانید به اکانت خودتان متصل شوید. با دو ایمیل متفاوت تست کنید.' : 'Cannot connect to your own account. Use two different accounts.',
        );
      }
      return (
        ok: false,
        message: isFa
            ? 'کد دعوت در سرور پیدا نشد. مطمئن شوید پارتنر شما با اکانت تاییدشده وارد شده است.'
            : 'Invite code not found on server. Make sure your partner is signed in.',
      );
    }

    pairWithPartner(fallbackName.trim().isEmpty ? (isFa ? 'پارتنر من' : 'My Partner') : fallbackName.trim());
    return (ok: true, message: isFa ? 'اتصال برقرار شد ✓' : 'Connected ✓');
  }

  Future<void> updateUserProfile({
    required String displayName,
    required String handle,
    required String gender,
    required String lookingFor,
    required int age,
    required String city,
    required String bio,
    required List<String> interests,
    required List<String> languages,
  }) async {
    userDisplayName = displayName.trim();
    userHandle = handle.trim().replaceAll('@', '');
    userGender = gender;
    lookingForGender = lookingFor;
    userAge = age.clamp(18, 90);
    userCity = city.trim();
    userBio = bio.trim();
    userInterests = interests;
    userLanguages = languages;
    await _persist();
    await syncPublicDiscoverProfile();
    notifyListeners();
  }

  Future<void> syncPublicDiscoverProfile() async {
    final token = await ensureFreshToken();
    if (token == null || userUid.isEmpty) {
      myProfilePublishedOk = false;
      discoverDiagnostic = isFa
          ? 'نشست احراز هویت فعال نیست — یک بار از حساب خارج و دوباره وارد شوید.'
          : 'Auth session inactive — please sign out and sign in once.';
      return;
    }
    var ok = await discoverService.upsertPublicProfile(
      idToken: token,
      profile: RealDiscoverUser(
        uid: userUid,
        displayName: userDisplayName.isEmpty ? 'DUO Member' : userDisplayName,
        username: userHandle.isEmpty ? 'duo_user' : userHandle,
        gender: userGender,
        lookingFor: lookingForGender,
        age: userAge,
        approxCity: userCity,
        bio: userBio,
        languages: userLanguages,
        interests: userInterests,
        hidden: discoverProfileHidden || hasActivePartner,
        inviteCode: inviteCode,
      ),
    );
    if (!ok) {
      final fresh = await ensureFreshToken(forceRefresh: true);
      if (fresh != null) {
        ok = await discoverService.upsertPublicProfile(
          idToken: fresh,
          profile: RealDiscoverUser(
            uid: userUid,
            displayName: userDisplayName.isEmpty ? 'DUO Member' : userDisplayName,
            username: userHandle.isEmpty ? 'duo_user' : userHandle,
            gender: userGender,
            lookingFor: lookingForGender,
            age: userAge,
            approxCity: userCity,
            bio: userBio,
            languages: userLanguages,
            interests: userInterests,
            hidden: discoverProfileHidden || hasActivePartner,
            inviteCode: inviteCode,
          ),
        );
      }
    }
    myProfilePublishedOk = ok;
    if (!ok) {
      discoverDiagnostic = isFa
          ? 'عدم ثبت پروفایل در سرور (کد ${discoverService.lastUpsertStatus}) — لطفاً مطمئن شوید ایمیل شما تایید شده است.'
          : 'Profile publish failed (HTTP ${discoverService.lastUpsertStatus}) — ensure your email is verified.';
    } else {
      discoverDiagnostic = null;
    }
    final activeTok = activeIdToken ?? token;
    if (!hasActivePartner && inviteCode.isNotEmpty) {
      await discoverService.publishPairCode(
        idToken: activeTok,
        code: inviteCode,
        uid: userUid,
        displayName: userDisplayName.isEmpty ? 'DUO Member' : userDisplayName,
      );
    }
    if (!hasActivePartner && burnInviteCode != null && burnInviteCode!.isNotEmpty) {
      await discoverService.publishPairCode(
        idToken: activeTok,
        code: burnInviteCode!,
        uid: userUid,
        displayName: userDisplayName.isEmpty ? 'DUO Member' : userDisplayName,
      );
    }
  }

  Future<void> refreshDiscoverProfiles({bool silent = false}) async {
    if (!silent) {
      loadingDiscover = true;
      notifyListeners();
    }
    final token = await ensureFreshToken();
    if (token == null || userUid.isEmpty) {
      discoverUsers = [];
      loadingDiscover = false;
      discoverDiagnostic = isFa
          ? 'توکن ورود یافت نشد — لطفاً یک بار از حساب خارج و دوباره وارد شوید.'
          : 'Auth token missing — please sign out and sign in again.';
      notifyListeners();
      return;
    }
    // Always re-publish own profile (hidden: false when single) on refresh so both devices discover each other immediately!
    if (!hasActivePartner && !discoverProfileHidden) {
      await syncPublicDiscoverProfile();
    }
    var list = await discoverService.fetchPublicProfiles(
      idToken: activeIdToken ?? token,
      excludeUid: userUid,
    );
    if (list.isEmpty && discoverService.lastFetchStatus != 200) {
      final fresh = await ensureFreshToken(forceRefresh: true);
      if (fresh != null) {
        if (!hasActivePartner && !discoverProfileHidden) {
          await syncPublicDiscoverProfile();
        }
        list = await discoverService.fetchPublicProfiles(
          idToken: fresh,
          excludeUid: userUid,
        );
      }
    }
    if (discoverService.lastFetchStatus >= 400) {
      discoverDiagnostic = isFa
          ? 'خطای سرور در دریافت کاربران (کد ${discoverService.lastFetchStatus})'
          : 'Discover query failed (HTTP ${discoverService.lastFetchStatus})';
    }
    discoverUsers = list;
    loadingDiscover = false;
    notifyListeners();
  }

  void pairWithPartner(String partnerName) {
    hasActivePartner = true;
    partnerDisplayName = partnerName.trim();
    if (timeline.isEmpty) {
      timeline.add(TimelineMilestone(
        id: 'tl-${DateTime.now().millisecondsSinceEpoch}',
        title: isFa ? 'شروع فضای دونفره در DUO' : 'Connected on DUO',
        note: isFa ? 'ارتباط رمزنگاری‌شده سرتاسری فعال شد.' : 'End-to-end encrypted couple space created.',
        date: DateTime.now(),
      ));
    }
    _persist();
    notifyListeners();
  }

  void unpairAndEraseShared() {
    if (activeIdToken != null && activePairId.isNotEmpty) {
      discoverService.markLivePairUnpaired(idToken: activeIdToken!, pairId: activePairId);
    }
    hasActivePartner = false;
    activePairId = '';
    partnerUid = '';
    partnerDisplayName = '';
    likedUids.clear();
    passedUids.clear();
    directRequestedUids.clear();
    messages.clear();
    memories.clear();
    timeline.clear();
    // Re-publish profile with hidden=false and re-register invite code immediately!
    syncPublicDiscoverProfile();
    refreshDiscoverProfiles();
    moments.clear();
    sharedList.clear();
    letters.clear();
    moods.clear();
    datePlans.clear();
    questionAnswers.clear();
    chatDraft = '';
    liveLocationExpiresAt = null;
    _persist();
    notifyListeners();
  }

  void signOut() {
    isAuthenticated = false;
    _persist();
    notifyListeners();
  }

  // --- Preferences & Security ---
  void setLocale(DuoLocale l) {
    locale = l;
    _persist();
    notifyListeners();
  }

  void setCalendar(DuoCalendarType c) {
    calendar = c;
    _persist();
    notifyListeners();
  }

  void setTheme(ThemeMode m) {
    themeMode = m;
    _persist();
    notifyListeners();
  }

  void setPin(String? pin) {
    appPin = (pin == null || pin.isEmpty) ? null : pin;
    isPinLocked = false;
    _persist();
    notifyListeners();
  }

  bool unlockWithPin(String attempt) {
    if (attempt == appPin) {
      isPinLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  void toggleTransportMode() {
    if (isP2PConnected && !isOfflineMode) {
      isP2PConnected = false;
      isOfflineMode = false;
    } else if (!isP2PConnected && !isOfflineMode) {
      isOfflineMode = true;
    } else {
      isP2PConnected = true;
      isOfflineMode = false;
    }
    notifyListeners();
  }

  void setDisappearingSeconds(int? seconds) {
    disappearingSeconds = seconds;
    notifyListeners();
  }

  void saveDraft(String value) {
    chatDraft = value;
    _persist();
  }

  void startLiveLocation(Duration duration, String label) {
    liveLocationExpiresAt = DateTime.now().add(duration);
    liveLocationLabel = label;
    sendMessage(
      type: MessageType.location,
      text: isFa ? 'اشتراک موقعیت زنده ($label)' : 'Live Location ($label)',
    );
  }

  void stopLiveLocation() {
    liveLocationExpiresAt = null;
    liveLocationLabel = null;
    notifyListeners();
  }

  // --- Messaging ---
  void sendMessage({
    required MessageType type,
    required String text,
    String? replyToId,
    String? replyPreview,
    int? durationSec,
    String? fileName,
    String? mediaLocalPath,
    int? fileBytes,
    bool isSilent = false,
    bool isViewOnce = false,
    DateTime? scheduledFor,
  }) {
    final now = DateTime.now();
    final initialState = isOfflineMode
        ? MessageState.queuedLocally
        : (activeIdToken != null && userUid.isNotEmpty ? MessageState.sending : MessageState.sent);

    final msgId = 'm-${now.microsecondsSinceEpoch}';
    messages.add(ChatMessageItem(
      id: msgId,
      senderUid: 'me',
      type: type,
      state: initialState,
      text: text,
      replyToId: replyToId,
      replyPreview: replyPreview,
      durationSec: durationSec,
      fileName: fileName,
      mediaLocalPath: mediaLocalPath,
      fileBytes: fileBytes,
      isSilent: isSilent,
      isViewOnce: isViewOnce,
      scheduledFor: scheduledFor,
      disappearsAt: disappearingSeconds != null ? now.add(Duration(seconds: disappearingSeconds!)) : null,
      createdAt: now,
    ));
    chatDraft = '';
    _persist();
    notifyListeners();

    if (!isOfflineMode && userUid.isNotEmpty) {
      String? inlineMediaB64;
      String? mediaExt;
      List<String> extraChunks = [];
      if (mediaLocalPath != null && mediaLocalPath.isNotEmpty) {
        try {
          final f = File(mediaLocalPath);
          if (f.existsSync()) {
            final bytes = f.readAsBytesSync();
            final extPart = mediaLocalPath.contains('.') ? mediaLocalPath.split('.').last.toLowerCase() : 'bin';
            mediaExt = extPart.length <= 6 ? extPart : 'bin';
            if (bytes.isNotEmpty && bytes.length <= 500000) {
              final fullB64 = base64Encode(bytes);
              if (fullB64.length <= 42000) {
                inlineMediaB64 = fullB64;
              } else {
                const chunkSize = 38000;
                for (var i = 0; i < fullB64.length; i += chunkSize) {
                  extraChunks.add(fullB64.substring(i, (i + chunkSize).clamp(0, fullB64.length)));
                }
              }
            }
          }
        } catch (_) {}
      }
      final envelope = jsonEncode({
        'v': 2,
        'text': text,
        if (replyToId != null) 'replyToId': replyToId,
        if (replyPreview != null) 'replyPreview': replyPreview,
        if (durationSec != null) 'durationSec': durationSec,
        if (fileName != null) 'fileName': fileName,
        if (isSilent) 'isSilent': true,
        if (isViewOnce) 'isViewOnce': true,
        if (inlineMediaB64 != null) 'mediaB64': inlineMediaB64,
        if (mediaExt != null) 'mediaExt': mediaExt,
      });
      _pushMessageWithRetry(
        msgId: msgId,
        type: type,
        text: envelope,
        createdAtMs: now.millisecondsSinceEpoch,
      ).then((_) async {
        if (extraChunks.isNotEmpty) {
          for (var i = 0; i < extraChunks.length; i++) {
            await sendCallSignal(
              type: 'media_chunk',
              data: {
                'targetId': msgId,
                'idx': i,
                'total': extraChunks.length,
                'ext': mediaExt ?? 'bin',
                'data': extraChunks[i],
              },
            );
          }
        }
      });
    }
  }

  Future<void> _pushMessageWithRetry({
    required String msgId,
    required MessageType type,
    required String text,
    required int createdAtMs,
  }) async {
    final token = await ensureFreshToken();
    if (token == null || token.isEmpty) return;

    if (activePairId.isEmpty && userUid.isNotEmpty) {
      final pairs = await discoverService.fetchMyLivePairs(idToken: token, myUid: userUid);
      final active = pairs.where((p) => p.status == 'active').toList()
        ..sort((a, b) => b.pairId.compareTo(a.pairId));
      if (active.isNotEmpty) {
        activePairId = active.first.pairId;
        partnerUid = active.first.partnerUidFor(userUid);
      }
    }
    if (activePairId.isEmpty) return;

    final remoteMsg = LiveRemoteMessage(
      id: msgId,
      senderUid: userUid,
      type: type.name,
      bodyB64: base64Encode(utf8.encode(text)),
      createdAtMs: createdAtMs,
    );

    var ok = await discoverService.pushLiveMessage(
      idToken: activeIdToken!,
      pairId: activePairId,
      msg: remoteMsg,
    );
    if (!ok) {
      final fresh = await ensureFreshToken(forceRefresh: true);
      if (fresh != null) {
        ok = await discoverService.pushLiveMessage(
          idToken: fresh,
          pairId: activePairId,
          msg: remoteMsg,
        );
      }
    }

    final idx = messages.indexWhere((m) => m.id == msgId);
    if (idx >= 0) {
      messages[idx] = messages[idx].copyWith(state: ok ? MessageState.delivered : MessageState.queuedLocally);
      await _persist();
      notifyListeners();
    }
  }

  void consumeViewOnce(String id) {
    final idx = messages.indexWhere((m) => m.id == id);
    if (idx >= 0) {
      messages[idx] = messages[idx].copyWith(viewOnceConsumed: true, text: isFa ? 'مشاهده شد و پاک گردید' : 'Viewed & Erased');
      _persist();
      notifyListeners();
    }
  }

  void setAvatarPath(String path) {
    avatarLocalPath = path;
    _persist();
    notifyListeners();
  }

  void setQuietStatus(String status) {
    quietStatus = status;
    _persist();
    notifyListeners();
  }

  void setChatCanvasTheme(String theme) {
    chatCanvasTheme = theme;
    _persist();
    notifyListeners();
  }

  void toggleLowDataMode() {
    lowDataMode = !lowDataMode;
    _persist();
    notifyListeners();
  }

  void toggleScreenshotProtection() {
    screenshotProtection = !screenshotProtection;
    _persist();
    notifyListeners();
  }

  Future<void> generateBurnAfterUseInvite() async {
    final hex = DateTime.now().microsecondsSinceEpoch.toRadixString(16).toUpperCase();
    burnInviteCode = 'DUO-${hex.substring(hex.length - 8)}';
    burnInviteExpiresAt = DateTime.now().add(const Duration(hours: 1));
    notifyListeners();
    final token = await ensureFreshToken();
    if (token != null && userUid.isNotEmpty) {
      final ok = await discoverService.publishPairCode(
        idToken: token,
        code: burnInviteCode!,
        uid: userUid,
        displayName: userDisplayName.isEmpty ? 'DUO Member' : userDisplayName,
      );
      if (!ok) {
        final fresh = await ensureFreshToken(forceRefresh: true);
        if (fresh != null) {
          await discoverService.publishPairCode(
            idToken: fresh,
            code: burnInviteCode!,
            uid: userUid,
            displayName: userDisplayName.isEmpty ? 'DUO Member' : userDisplayName,
          );
        }
      }
    }
  }

  int computeLocalMediaBytes() {
    int total = 0;
    for (final m in messages) {
      total += m.fileBytes ?? (m.type == MessageType.voice ? 120000 : 0);
    }
    return total;
  }

  void clearMediaCacheOnly() {
    // Keeps text messages intact while clearing cached local media references
    for (var i = 0; i < messages.length; i++) {
      if (messages[i].fileBytes != null) {
        messages[i] = messages[i].copyWith();
      }
    }
    notifyListeners();
  }

  Future<void> checkLiveWorker() async {
    cloudWorkerReachable = await liveMessaging.pingHealth();
    notifyListeners();
  }

  void editMessage(String id, String newText) {
    final idx = messages.indexWhere((m) => m.id == id);
    if (idx >= 0) {
      messages[idx] = messages[idx].copyWith(text: newText, isEdited: true);
      _persist();
      sendCallSignal(type: 'msg_event', data: {'action': 'edit', 'targetId': id, 'text': newText});
      notifyListeners();
    }
  }

  void toggleReaction(String id, String emoji) {
    final idx = messages.indexWhere((m) => m.id == id);
    if (idx < 0) return;
    final list = List<String>.from(messages[idx].reactions);
    if (list.contains(emoji)) {
      list.remove(emoji);
    } else {
      list.add(emoji);
    }
    messages[idx] = messages[idx].copyWith(reactions: list);
    _persist();
    sendCallSignal(type: 'msg_event', data: {'action': 'react', 'targetId': id, 'emoji': emoji});
    notifyListeners();
  }

  void togglePin(String id) {
    for (var i = 0; i < messages.length; i++) {
      final isTarget = messages[i].id == id;
      messages[i] = messages[i].copyWith(isPinned: isTarget ? !messages[i].isPinned : false);
    }
    _persist();
    notifyListeners();
  }

  void deleteMessage(String id, {required bool forEveryone}) {
    messages.removeWhere((m) => m.id == id);
    _persist();
    if (forEveryone) {
      sendCallSignal(type: 'msg_event', data: {'action': 'delete', 'targetId': id});
    }
    notifyListeners();
  }

  void clearChat() {
    messages.clear();
    _persist();
    notifyListeners();
  }

  void addCallRecord(CallHistoryEntry entry) {
    callHistory.insert(0, entry);
    final mm = (entry.durationSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (entry.durationSeconds % 60).toString().padLeft(2, '0');
    final label = entry.isVideo
        ? (isFa ? 'تماس تصویری • $mm:$ss' : 'Video Call • $mm:$ss')
        : (isFa ? 'تماس صوتی • $mm:$ss' : 'Voice Call • $mm:$ss');
    sendMessage(type: MessageType.text, text: label, isSilent: true);
  }

  // --- Couple Space CRUD (Live 2-Device Synced) ---
  void addMemory(MemoryEntry entry) {
    memories.insert(0, entry);
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void toggleMemoryFavorite(String id) {
    final idx = memories.indexWhere((m) => m.id == id);
    if (idx >= 0) {
      final m = memories[idx];
      memories[idx] = MemoryEntry(
        id: m.id,
        title: m.title,
        description: m.description,
        category: m.category,
        date: m.date,
        favorite: !m.favorite,
        colorSeed: m.colorSeed,
      );
      _persist();
      _pushCoupleSpaceSync();
      notifyListeners();
    }
  }

  void addTimelineMilestone(TimelineMilestone item) {
    timeline.insert(0, item);
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void addMoment(MomentCountdown item) {
    moments.add(item);
    moments.sort((a, b) => a.targetDate.compareTo(b.targetDate));
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void addSharedListItem(String listType, String title) {
    sharedList.insert(
      0,
      SharedListItem(id: 'sl-${DateTime.now().microsecondsSinceEpoch}', listType: listType, title: title),
    );
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void toggleSharedListItem(String id) {
    final idx = sharedList.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      final item = sharedList[idx];
      sharedList[idx] = SharedListItem(id: item.id, listType: item.listType, title: item.title, done: !item.done);
      _persist();
      _pushCoupleSpaceSync();
      notifyListeners();
    }
  }

  void removeSharedListItem(String id) {
    sharedList.removeWhere((e) => e.id == id);
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void addLetter(PrivateLetter letter) {
    letters.insert(0, letter);
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void saveQuestionAnswer(String question, String answer) {
    questionAnswers[question] = answer;
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void addCustomQuestion(String question) {
    customQuestions.insert(0, question);
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void addMood(String mood, String note) {
    moods.insert(0, MoodEntry(id: 'md-${DateTime.now().microsecondsSinceEpoch}', mood: mood, note: note, createdAt: DateTime.now()));
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void addDatePlan(DatePlan plan) {
    datePlans.insert(0, plan);
    _persist();
    _pushCoupleSpaceSync();
    notifyListeners();
  }

  void upvoteDatePlan(String id) {
    final idx = datePlans.indexWhere((d) => d.id == id);
    if (idx >= 0) {
      final d = datePlans[idx];
      datePlans[idx] = DatePlan(
        id: d.id,
        title: d.title,
        place: d.place,
        when: d.when,
        status: d.votes + 1 >= 2 ? 'confirmed' : d.status,
        votes: d.votes + 1,
      );
      _persist();
      _pushCoupleSpaceSync();
      notifyListeners();
    }
  }

  void enterDiscoverMode() {
    hasActivePartner = false;
    notifyListeners();
  }

  void toggleDiscoverHidden() {
    discoverProfileHidden = !discoverProfileHidden;
    _persist();
    notifyListeners();
  }

  void toggleDesktopPaired() {
    desktopPaired = !desktopPaired;
    _persist();
    notifyListeners();
  }

  // --- Encrypted Backup (Real Argon2id + XChaCha20-Poly1305) ---
  Future<String> createEncryptedBackup(String recoverySecret) async {
    final snapshot = Uint8List.fromList(utf8.encode(jsonEncode({
      'messages': messages.map((e) => e.toJson()).toList(),
      'memories': memories.map((e) => e.toJson()).toList(),
      'timeline': timeline.map((e) => e.toJson()).toList(),
      'letters': letters.map((e) => e.toJson()).toList(),
    })));
    final blob = await crypto.encryptBackup(
      snapshotBytes: snapshot,
      recoverySecret: recoverySecret,
    );
    lastBackupHash = blob.sha256Manifest;
    lastBackupAt = DateTime.now();
    await _persist();
    notifyListeners();
    return blob.sha256Manifest;
  }
}
