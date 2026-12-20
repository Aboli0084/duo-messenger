import 'dart:convert';
import 'dart:io';

class RealDiscoverUser {
  final String uid;
  final String displayName;
  final String username;
  final String gender; // 'male' or 'female'
  final String lookingFor; // 'female', 'male', or 'any'
  final int age;
  final String approxCity;
  final String bio;
  final List<String> languages;
  final List<String> interests;
  final bool hidden;
  final String inviteCode;

  const RealDiscoverUser({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.gender,
    required this.lookingFor,
    required this.age,
    required this.approxCity,
    required this.bio,
    required this.languages,
    required this.interests,
    this.hidden = false,
    this.inviteCode = '',
  });
}

class LivePairRecord {
  final String pairId;
  final String partnerA;
  final String partnerB;
  final String partnerAName;
  final String partnerBName;
  final String status;
  final String requestedBy;

  const LivePairRecord({
    required this.pairId,
    required this.partnerA,
    required this.partnerB,
    required this.partnerAName,
    required this.partnerBName,
    required this.status,
    this.requestedBy = '',
  });

  String partnerNameFor(String myUid) => myUid == partnerA ? partnerBName : partnerAName;
  String partnerUidFor(String myUid) => myUid == partnerA ? partnerB : partnerA;
  bool isIncomingFor(String myUid) => status == 'pending' && requestedBy.isNotEmpty && requestedBy != myUid;
  bool isOutgoingFor(String myUid) => status == 'pending' && requestedBy == myUid;
}

class LiveRemoteMessage {
  final String id;
  final String senderUid;
  final String type;
  final String bodyB64; // Opaque encoded/encrypted payload
  final int createdAtMs;

  const LiveRemoteMessage({
    required this.id,
    required this.senderUid,
    required this.type,
    required this.bodyB64,
    required this.createdAtMs,
  });
}

/// Real Cloud Firestore REST client for:
/// 1) `public_profiles` (real Discover users, zero PII, zero demo users)
/// 2) `pair_codes` (personal invite code resolution)
/// 3) `live_pairs` & `live_pairs/{id}/messages` (real 2-device pairing & live message sync)
class FirestoreDiscoverService {
  final String projectId;
  int lastUpsertStatus = 0;
  int lastFetchStatus = 0;
  FirestoreDiscoverService({required this.projectId});

  String get _base => 'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';

  static String sanitizeUsername(String raw, String uid) {
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '');
    if (cleaned.length >= 3) return cleaned.substring(0, cleaned.length.clamp(3, 30));
    final suffix = uid.length >= 6 ? uid.substring(0, 6) : 'member';
    return 'duo_$suffix';
  }

  /// Fetches the authenticated user's own saved profile from Firestore (used on Sign-In / Reinstall so server data is never overwritten by Gmail defaults).
  Future<RealDiscoverUser?> fetchMyPublicProfile({
    required String idToken,
    required String uid,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || uid.isEmpty) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = Uri.parse('$_base/public_profiles/$uid');
      final req = await client.getUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final fields = decoded['fields'] as Map<String, dynamic>?;
      if (fields == null) return null;
      return _parseProfileFields(fields);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Publishes or updates the authenticated user's public Discover profile in Firestore.
  Future<bool> upsertPublicProfile({
    required String idToken,
    required RealDiscoverUser profile,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || profile.uid.isEmpty) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final safeUsername = sanitizeUsername(profile.username, profile.uid);
      final rawName = profile.displayName.trim().isEmpty ? 'DUO User' : profile.displayName.trim();
      final safeName = rawName.length > 60 ? rawName.substring(0, 60) : rawName;
      final safeLookingFor = const {'male', 'female', 'any'}.contains(profile.lookingFor) ? profile.lookingFor : 'any';
      final safeCity = profile.approxCity.length > 80 ? profile.approxCity.substring(0, 80) : profile.approxCity;
      final safeBio = profile.bio.length > 500 ? profile.bio.substring(0, 500) : profile.bio;
      final safeLangs = (profile.languages.isEmpty ? ['فارسی'] : profile.languages).take(10).toList();
      final safeInterests = profile.interests.take(20).toList();

      final uri = Uri.parse('$_base/public_profiles/${profile.uid}');
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;

      final fields = <String, dynamic>{
        'uid': {'stringValue': profile.uid},
        'displayName': {'stringValue': safeName},
        'username': {'stringValue': safeUsername},
        'gender': {'stringValue': profile.gender == 'female' ? 'female' : 'male'},
        'lookingFor': {'stringValue': safeLookingFor},
        'age': {'integerValue': profile.age.clamp(18, 120).toString()},
        'approxCity': {'stringValue': safeCity},
        'bio': {'stringValue': safeBio},
        'hidden': {'booleanValue': profile.hidden},
        'languages': {
          'arrayValue': {
            'values': safeLangs.map((e) => {'stringValue': e}).toList(),
          },
        },
        'interests': {
          'arrayValue': {
            'values': safeInterests.map((e) => {'stringValue': e}).toList(),
          },
        },
      };
      if (profile.inviteCode.length >= 4 && profile.inviteCode.length <= 24) {
        fields['inviteCode'] = {'stringValue': profile.inviteCode};
      }

      req.write(jsonEncode({'fields': fields}));
      final res = await req.close();
      lastUpsertStatus = res.statusCode;
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Registers the user's personal invite code in `pair_codes/{code}` so their partner can connect directly.
  Future<bool> publishPairCode({
    required String idToken,
    required String code,
    required String uid,
    required String displayName,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || code.isEmpty || uid.isEmpty) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse('$_base/pair_codes/$code');
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'fields': {
          'code': {'stringValue': code},
          'uid': {'stringValue': uid},
          'displayName': {'stringValue': displayName.isEmpty ? 'DUO Partner' : displayName},
        },
      }));
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Looks up a partner's personal invite code in `pair_codes/{code}`.
  Future<({String uid, String displayName})?> lookupPairCode({
    required String idToken,
    required String code,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || code.isEmpty) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse('$_base/pair_codes/$code');
      final req = await client.getUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final text = await res.transform(utf8.decoder).join();
      final fields = (jsonDecode(text) as Map<String, dynamic>)['fields'] as Map<String, dynamic>? ?? {};
      final uid = _str(fields, 'uid');
      final name = _str(fields, 'displayName', fallback: 'Partner');
      if (uid.isEmpty) return null;
      return (uid: uid, displayName: name);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Creates a real shared 1-to-1 pair record in Firestore `live_pairs/{pairId}` visible to BOTH devices.
  Future<LivePairRecord?> createLivePair({
    required String idToken,
    required String myUid,
    required String myName,
    required String partnerUid,
    required String partnerName,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || myUid.isEmpty || partnerUid.isEmpty) return null;
    final sorted = [myUid, partnerUid]..sort();
    final pairId = '${sorted[0]}_${sorted[1]}_${DateTime.now().millisecondsSinceEpoch}';
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse('$_base/live_pairs/$pairId');
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'fields': {
          'pairId': {'stringValue': pairId},
          'partnerA': {'stringValue': myUid},
          'partnerB': {'stringValue': partnerUid},
          'partnerAName': {'stringValue': myName.isEmpty ? 'DUO User' : myName},
          'partnerBName': {'stringValue': partnerName.isEmpty ? 'DUO Partner' : partnerName},
          'status': {'stringValue': 'active'},
        },
      }));
      final res = await req.close();
      await res.drain<void>();
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      return LivePairRecord(
        pairId: pairId,
        partnerA: myUid,
        partnerB: partnerUid,
        partnerAName: myName,
        partnerBName: partnerName,
        status: 'active',
      );
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Sends a 2-way mutual connection request from Discover (`status: 'pending'`, `requestedBy: myUid`).
  /// Does NOT open chat until the other user explicitly accepts!
  Future<LivePairRecord?> sendConnectionRequest({
    required String idToken,
    required String myUid,
    required String myName,
    required String partnerUid,
    required String partnerName,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || myUid.isEmpty || partnerUid.isEmpty || myUid == partnerUid) return null;
    final sorted = [myUid, partnerUid]..sort();
    final pairId = '${sorted[0]}_${sorted[1]}_${DateTime.now().millisecondsSinceEpoch}';
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse('$_base/live_pairs/$pairId');
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'fields': {
          'pairId': {'stringValue': pairId},
          'partnerA': {'stringValue': myUid},
          'partnerB': {'stringValue': partnerUid},
          'partnerAName': {'stringValue': myName.isEmpty ? 'DUO User' : myName},
          'partnerBName': {'stringValue': partnerName.isEmpty ? 'DUO Partner' : partnerName},
          'status': {'stringValue': 'pending'},
          'requestedBy': {'stringValue': myUid},
        },
      }));
      final res = await req.close();
      await res.drain<void>();
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      return LivePairRecord(
        pairId: pairId,
        partnerA: myUid,
        partnerB: partnerUid,
        partnerAName: myName,
        partnerBName: partnerName,
        status: 'pending',
        requestedBy: myUid,
      );
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Recipient accepts a pending Discover request (`pending` -> `active`), unlocking 1-to-1 chat for BOTH devices.
  Future<bool> acceptConnectionRequest({required String idToken, required String pairId}) async {
    if (projectId.isEmpty || idToken.isEmpty || pairId.isEmpty) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('$_base/live_pairs/$pairId?updateMask.fieldPaths=status');
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'fields': {
          'status': {'stringValue': 'active'},
        },
      }));
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Fetches all live_pairs (active + pending) belonging to `myUid` using single-field indexes (no composite index required).
  Future<List<LivePairRecord>> fetchMyLivePairs({
    required String idToken,
    required String myUid,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || myUid.isEmpty) return [];
    final byId = <String, LivePairRecord>{};
    for (final field in ['partnerA', 'partnerB']) {
      final list = await _queryPairsByField(idToken: idToken, field: field, uid: myUid);
      for (final p in list) {
        if (p.pairId.isNotEmpty) byId[p.pairId] = p;
      }
    }
    return byId.values.toList();
  }

  /// Checks Firestore `live_pairs` to see if an active relationship exists for this user.
  Future<LivePairRecord?> fetchActiveLivePair({
    required String idToken,
    required String myUid,
  }) async {
    final all = await fetchMyLivePairs(idToken: idToken, myUid: myUid);
    for (final p in all) {
      if (p.status == 'active') return p;
    }
    return null;
  }

  Future<List<LivePairRecord>> _queryPairsByField({
    required String idToken,
    required String field,
    required String uid,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('$_base:runQuery');
      final req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'structuredQuery': {
          'from': [
            {'collectionId': 'live_pairs'},
          ],
          'where': {
            'fieldFilter': {
              'field': {'fieldPath': field},
              'op': 'EQUAL',
              'value': {'stringValue': uid},
            },
          },
          'limit': 25,
        },
      }));
      final res = await req.close();
      lastFetchStatus = res.statusCode;
      if (res.statusCode < 200 || res.statusCode >= 300) return [];
      final rows = jsonDecode(await res.transform(utf8.decoder).join()) as List<dynamic>;
      final out = <LivePairRecord>[];
      for (final item in rows) {
        final doc = (item as Map<String, dynamic>)['document'] as Map<String, dynamic>?;
        if (doc == null) continue;
        final f = doc['fields'] as Map<String, dynamic>? ?? {};
        final st = _str(f, 'status', fallback: 'active');
        if (st != 'active' && st != 'pending') continue;
        out.add(LivePairRecord(
          pairId: _str(f, 'pairId'),
          partnerA: _str(f, 'partnerA'),
          partnerB: _str(f, 'partnerB'),
          partnerAName: _str(f, 'partnerAName', fallback: 'Partner'),
          partnerBName: _str(f, 'partnerBName', fallback: 'Partner'),
          status: st,
          requestedBy: _str(f, 'requestedBy'),
        ));
      }
      return out;
    } catch (_) {
      return [];
    } finally {
      client.close(force: true);
    }
  }

  Future<void> markLivePairUnpaired({required String idToken, required String pairId}) async {
    if (projectId.isEmpty || idToken.isEmpty || pairId.isEmpty) return;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('$_base/live_pairs/$pairId?updateMask.fieldPaths=status');
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'fields': {
          'status': {'stringValue': 'unpaired'},
        },
      }));
      final res = await req.close();
      await res.drain<void>();
    } catch (_) {
    } finally {
      client.close(force: true);
    }
  }

  /// Sends an opaque encoded message to `live_pairs/{pairId}/messages/{msgId}` for real 2-device delivery.
  Future<bool> pushLiveMessage({
    required String idToken,
    required String pairId,
    required LiveRemoteMessage msg,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || pairId.isEmpty) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('$_base/live_pairs/$pairId/messages/${msg.id}');
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'fields': {
          'id': {'stringValue': msg.id},
          'senderUid': {'stringValue': msg.senderUid},
          'type': {'stringValue': msg.type},
          'bodyB64': {'stringValue': msg.bodyB64},
          'createdAtMs': {'integerValue': msg.createdAtMs.toString()},
        },
      }));
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Pulls the NEWEST 120 live messages & signals for `live_pairs/{pairId}/messages`
  /// ordered by `createdAtMs DESC` (single-field index) so `sig-*` call events are NEVER truncated!
  /// Returns `null` on HTTP error (so caller can refresh JWT & retry).
  Future<List<LiveRemoteMessage>?> fetchLiveMessages({
    required String idToken,
    required String pairId,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || pairId.isEmpty) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('$_base/live_pairs/$pairId:runQuery');
      final req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'structuredQuery': {
          'from': [
            {'collectionId': 'messages'},
          ],
          'orderBy': [
            {
              'field': {'fieldPath': 'createdAtMs'},
              'direction': 'DESCENDING',
            },
          ],
          'limit': 120,
        },
      }));
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final rows = jsonDecode(await res.transform(utf8.decoder).join()) as List<dynamic>;
      final out = <LiveRemoteMessage>[];
      for (final row in rows) {
        final docMap = (row as Map<String, dynamic>)['document'] as Map<String, dynamic>?;
        if (docMap == null) continue;
        final f = docMap['fields'] as Map<String, dynamic>? ?? {};
        final id = _str(f, 'id');
        if (id.isEmpty) continue;
        // Prefer Firestore's authoritative UTC server `createTime` so PC/Phone clock skew never scrambles message order!
        int serverMs = 0;
        final createTimeStr = docMap['createTime'] as String?;
        if (createTimeStr != null && createTimeStr.isNotEmpty) {
          serverMs = DateTime.tryParse(createTimeStr)?.millisecondsSinceEpoch ?? 0;
        }
        final clientMs = int.tryParse((f['createdAtMs'] as Map<String, dynamic>?)?['integerValue']?.toString() ?? '') ?? 0;
        out.add(LiveRemoteMessage(
          id: id,
          senderUid: _str(f, 'senderUid'),
          type: _str(f, 'type', fallback: 'text'),
          bodyB64: _str(f, 'bodyB64'),
          createdAtMs: serverMs > 0 ? serverMs : clientMs,
        ));
      }
      out.sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));
      return out;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Fetches real registered Discover profiles from Firestore `public_profiles`
  /// using `:runQuery` with `hidden == false` and `limit <= 50`.
  Future<List<RealDiscoverUser>> fetchPublicProfiles({
    required String idToken,
    required String excludeUid,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty) return [];
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = Uri.parse('$_base:runQuery');
      final req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'structuredQuery': {
          'from': [
            {'collectionId': 'public_profiles'},
          ],
          'where': {
            'fieldFilter': {
              'field': {'fieldPath': 'hidden'},
              'op': 'EQUAL',
              'value': {'booleanValue': false},
            },
          },
          'limit': 50,
        },
      }));
      final res = await req.close();
      lastFetchStatus = res.statusCode;
      if (res.statusCode < 200 || res.statusCode >= 300) return [];
      final rows = jsonDecode(await res.transform(utf8.decoder).join()) as List<dynamic>;

      final results = <RealDiscoverUser>[];
      for (final item in rows) {
        final doc = (item as Map<String, dynamic>)['document'] as Map<String, dynamic>?;
        if (doc == null) continue;
        final fields = doc['fields'] as Map<String, dynamic>? ?? {};
        final uid = _str(fields, 'uid');
        if (uid.isEmpty || uid == excludeUid) continue;
        final age = int.tryParse((fields['age'] as Map<String, dynamic>?)?['integerValue']?.toString() ?? '') ?? 18;
        if (age < 18) continue;

        results.add(RealDiscoverUser(
          uid: uid,
          displayName: _str(fields, 'displayName', fallback: 'DUO Member'),
          username: _str(fields, 'username', fallback: 'user'),
          gender: _str(fields, 'gender', fallback: 'female'),
          lookingFor: _str(fields, 'lookingFor', fallback: 'any'),
          age: age,
          approxCity: _str(fields, 'approxCity', fallback: ''),
          bio: _str(fields, 'bio', fallback: ''),
          languages: _strList(fields, 'languages'),
          interests: _strList(fields, 'interests'),
          hidden: false,
          inviteCode: _str(fields, 'inviteCode'),
        ));
      }
      return results;
    } catch (_) {
      return [];
    } finally {
      client.close(force: true);
    }
  }

  RealDiscoverUser _parseProfileFields(Map<String, dynamic> fields) {
    final age = int.tryParse((fields['age'] as Map<String, dynamic>?)?['integerValue']?.toString() ?? '') ?? 18;
    return RealDiscoverUser(
      uid: _str(fields, 'uid'),
      displayName: _str(fields, 'displayName', fallback: 'DUO Member'),
      username: _str(fields, 'username', fallback: 'user'),
      gender: _str(fields, 'gender', fallback: 'male'),
      lookingFor: _str(fields, 'lookingFor', fallback: 'any'),
      age: age.clamp(18, 120),
      approxCity: _str(fields, 'approxCity', fallback: ''),
      bio: _str(fields, 'bio', fallback: ''),
      languages: _strList(fields, 'languages'),
      interests: _strList(fields, 'interests'),
      hidden: (fields['hidden'] as Map<String, dynamic>?)?['booleanValue'] as bool? ?? false,
      inviteCode: _str(fields, 'inviteCode'),
    );
  }

  String _str(Map<String, dynamic> fields, String key, {String fallback = ''}) {
    return (fields[key] as Map<String, dynamic>?)?['stringValue'] as String? ?? fallback;
  }

  List<String> _strList(Map<String, dynamic> fields, String key) {
    final arr = (fields[key] as Map<String, dynamic>?)?['arrayValue'] as Map<String, dynamic>?;
    final values = arr?['values'] as List<dynamic>? ?? [];
    return values.map((v) => (v as Map<String, dynamic>)['stringValue'] as String? ?? '').where((e) => e.isNotEmpty).toList();
  }
}
