import 'dart:convert';
import 'dart:io';

/// Live HTTP bridge connecting DUO Flutter clients to the deployed Cloudflare Worker
/// (`https://duo-secondary-api.abolfazleking00.workers.dev`) for health checks,
/// encrypted offline message enqueueing, pulling, and signed delivery ACKs.
class LiveMessagingService {
  final String workerBaseUrl;
  const LiveMessagingService({required this.workerBaseUrl});

  bool get isConfigured => workerBaseUrl.trim().isNotEmpty;

  Future<bool> pingHealth() async {
    if (!isConfigured) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse('$workerBaseUrl/v1/health'));
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> enqueueCiphertext({
    required String bearerToken,
    required Map<String, dynamic> envelopeJson,
  }) async {
    if (!isConfigured || bearerToken.isEmpty) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.postUrl(Uri.parse('$workerBaseUrl/v1/queue/messages'));
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearerToken');
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(envelopeJson));
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
