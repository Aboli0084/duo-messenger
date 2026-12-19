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
  });
}

/// Real Cloud Firestore REST client for `public_profiles` (strictly zero email/phone/exactLocation).
/// Eliminates all hardcoded demo users and fetches genuine registered DUO accounts.
class FirestoreDiscoverService {
  final String projectId;
  const FirestoreDiscoverService({required this.projectId});

  String get _base => 'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';

  /// Publishes or updates the authenticated user's public Discover profile in Firestore.
  Future<bool> upsertPublicProfile({
    required String idToken,
    required RealDiscoverUser profile,
  }) async {
    if (projectId.isEmpty || idToken.isEmpty || profile.uid.isEmpty) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = Uri.parse('$_base/public_profiles/${profile.uid}');
      final req = await client.patchUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      req.headers.contentType = ContentType.json;

      final doc = {
        'fields': {
          'uid': {'stringValue': profile.uid},
          'displayName': {'stringValue': profile.displayName},
          'username': {'stringValue': profile.username},
          'gender': {'stringValue': profile.gender},
          'lookingFor': {'stringValue': profile.lookingFor},
          'age': {'integerValue': profile.age.toString()},
          'approxCity': {'stringValue': profile.approxCity},
          'bio': {'stringValue': profile.bio},
          'hidden': {'booleanValue': profile.hidden},
          'languages': {
            'arrayValue': {
              'values': profile.languages.map((e) => {'stringValue': e}).toList(),
            },
          },
          'interests': {
            'arrayValue': {
              'values': profile.interests.map((e) => {'stringValue': e}).toList(),
            },
          },
        },
      };

      req.write(jsonEncode(doc));
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Fetches real registered Discover profiles from Firestore `public_profiles`
  /// using `:runQuery` with `hidden == false` and `limit <= 50` to satisfy strict Security Rules.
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
      if (res.statusCode < 200 || res.statusCode >= 300) return [];
      final text = await res.transform(utf8.decoder).join();
      final rows = jsonDecode(text) as List<dynamic>;

      final results = <RealDiscoverUser>[];
      for (final item in rows) {
        final map = item as Map<String, dynamic>;
        final doc = map['document'] as Map<String, dynamic>?;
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
        ));
      }
      return results;
    } catch (_) {
      return [];
    } finally {
      client.close(force: true);
    }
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
