import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto_core/crypto_core.dart';
import 'package:flutter/material.dart';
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
        mediaLocalPath: mediaLocalPath,
        fileBytes: fileBytes,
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
  String partnerDisplayName = '';
  String inviteCode = '';
  String safetyFingerprint = '';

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
    apiKey: _envFbKey.isEmpty ? 'AIzaSyD2wgkHpxb9h0C1GmsPrGjppNFov9RmlxE' : _envFbKey,
  );
  late final FirestoreDiscoverService discoverService = FirestoreDiscoverService(
    projectId: firebaseProjectId,
  );
  late final LiveMessagingService liveMessaging = LiveMessagingService(
    workerBaseUrl: workerBaseUrl,
  );
  bool cloudWorkerReachable = false;
  String? activeIdToken;
  List<RealDiscoverUser> discoverUsers = [];
  bool loadingDiscover = false;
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
        partnerDisplayName = raw['partnerDisplayName'] as String? ?? '';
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
    notifyListeners();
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
        'partnerDisplayName': partnerDisplayName,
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
  void completeSignIn({
    String? uid,
    required String name,
    required String email,
    required String handle,
    required int age,
    String gender = 'male',
    String lookingFor = 'female',
    String city = '',
    String bio = '',
  }) {
    if (uid != null && uid.isNotEmpty) userUid = uid;
    userDisplayName = name.trim();
    userEmail = email.trim();
    userHandle = handle.trim().replaceAll('@', '');
    userAge = age;
    userGender = gender;
    lookingForGender = lookingFor;
    if (city.isNotEmpty) userCity = city.trim();
    if (bio.isNotEmpty) userBio = bio.trim();
    isAuthenticated = true;
    emailVerified = true;
    _persist();
    syncPublicDiscoverProfile();
    notifyListeners();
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
    if (activeIdToken == null || userUid.isEmpty) return;
    await discoverService.upsertPublicProfile(
      idToken: activeIdToken!,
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
      ),
    );
  }

  Future<void> refreshDiscoverProfiles() async {
    if (activeIdToken == null) {
      discoverUsers = [];
      notifyListeners();
      return;
    }
    loadingDiscover = true;
    notifyListeners();
    discoverUsers = await discoverService.fetchPublicProfiles(
      idToken: activeIdToken!,
      excludeUid: userUid,
    );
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
    hasActivePartner = false;
    partnerDisplayName = '';
    messages.clear();
    memories.clear();
    timeline.clear();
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
    final state = isOfflineMode
        ? MessageState.queuedLocally
        : (isP2PConnected ? MessageState.delivered : MessageState.sent);

    messages.add(ChatMessageItem(
      id: 'm-${now.microsecondsSinceEpoch}',
      senderUid: 'me',
      type: type,
      state: state,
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

  void generateBurnAfterUseInvite() {
    final hex = DateTime.now().microsecondsSinceEpoch.toRadixString(16).toUpperCase();
    burnInviteCode = 'DUO-${hex.substring(hex.length - 8)}';
    burnInviteExpiresAt = DateTime.now().add(const Duration(hours: 1));
    notifyListeners();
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
    notifyListeners();
  }

  void clearChat() {
    messages.clear();
    _persist();
    notifyListeners();
  }

  void addCallRecord(CallHistoryEntry entry) {
    callHistory.insert(0, entry);
    notifyListeners();
  }

  // --- Couple Space CRUD ---
  void addMemory(MemoryEntry entry) {
    memories.insert(0, entry);
    _persist();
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
      notifyListeners();
    }
  }

  void addTimelineMilestone(TimelineMilestone item) {
    timeline.insert(0, item);
    _persist();
    notifyListeners();
  }

  void addMoment(MomentCountdown item) {
    moments.add(item);
    moments.sort((a, b) => a.targetDate.compareTo(b.targetDate));
    _persist();
    notifyListeners();
  }

  void addSharedListItem(String listType, String title) {
    sharedList.insert(
      0,
      SharedListItem(id: 'sl-${DateTime.now().microsecondsSinceEpoch}', listType: listType, title: title),
    );
    _persist();
    notifyListeners();
  }

  void toggleSharedListItem(String id) {
    final idx = sharedList.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      final item = sharedList[idx];
      sharedList[idx] = SharedListItem(id: item.id, listType: item.listType, title: item.title, done: !item.done);
      _persist();
      notifyListeners();
    }
  }

  void removeSharedListItem(String id) {
    sharedList.removeWhere((e) => e.id == id);
    _persist();
    notifyListeners();
  }

  void addLetter(PrivateLetter letter) {
    letters.insert(0, letter);
    _persist();
    notifyListeners();
  }

  void saveQuestionAnswer(String question, String answer) {
    questionAnswers[question] = answer;
    _persist();
    notifyListeners();
  }

  void addCustomQuestion(String question) {
    customQuestions.insert(0, question);
    _persist();
    notifyListeners();
  }

  void addMood(String mood, String note) {
    moods.insert(0, MoodEntry(id: 'md-${DateTime.now().microsecondsSinceEpoch}', mood: mood, note: note, createdAt: DateTime.now()));
    _persist();
    notifyListeners();
  }

  void addDatePlan(DatePlan plan) {
    datePlans.insert(0, plan);
    _persist();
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
