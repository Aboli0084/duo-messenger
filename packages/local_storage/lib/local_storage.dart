library local_storage;

import 'package:shared_models/shared_models.dart';
import 'package:sqflite_common/sqlite_api.dart';

/// Local encrypted SQLite schema (all 9 required tables including FTS5 search index).
class LocalSchema {
  static const int version = 1;

  static const List<String> createStatements = [
    '''
    CREATE TABLE IF NOT EXISTS local_conversations (
      relationship_id TEXT PRIMARY KEY,
      partner_uid TEXT NOT NULL,
      partner_display_name TEXT NOT NULL,
      last_message_id TEXT,
      last_activity_at INTEGER NOT NULL,
      disappearing_seconds INTEGER
    );
    ''',
    '''
    CREATE TABLE IF NOT EXISTS local_messages (
      id TEXT PRIMARY KEY,
      relationship_id TEXT NOT NULL,
      sender_uid TEXT NOT NULL,
      recipient_uid TEXT NOT NULL,
      idempotency_key TEXT NOT NULL UNIQUE,
      message_type TEXT NOT NULL,
      state TEXT NOT NULL,
      body TEXT,
      reply_to_id TEXT,
      media_local_path TEXT,
      media_object_key TEXT,
      duration_seconds INTEGER,
      is_silent INTEGER NOT NULL DEFAULT 0,
      scheduled_for INTEGER,
      disappears_at INTEGER,
      created_at INTEGER NOT NULL,
      edited_at INTEGER
    );
    ''',
    '''
    CREATE VIRTUAL TABLE IF NOT EXISTS local_search_index USING fts5(
      message_id UNINDEXED,
      relationship_id UNINDEXED,
      sender_uid,
      body,
      file_name,
      tokenize='unicode61'
    );
    ''',
    '''
    CREATE TABLE IF NOT EXISTS local_media_index (
      media_id TEXT PRIMARY KEY,
      message_id TEXT NOT NULL,
      file_name TEXT NOT NULL,
      mime_type TEXT NOT NULL,
      size_bytes INTEGER NOT NULL,
      local_path TEXT NOT NULL,
      sha256_hash TEXT NOT NULL,
      downloaded INTEGER NOT NULL DEFAULT 0
    );
    ''',
    '''
    CREATE TABLE IF NOT EXISTS local_drafts (
      relationship_id TEXT PRIMARY KEY,
      draft_text TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    );
    ''',
    '''
    CREATE TABLE IF NOT EXISTS local_device_state (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    );
    ''',
    '''
    CREATE TABLE IF NOT EXISTS local_sync_state (
      device_id TEXT PRIMARY KEY,
      last_synced_message_id TEXT,
      last_sync_at INTEGER NOT NULL
    );
    ''',
    '''
    CREATE TABLE IF NOT EXISTS local_shared_data (
      id TEXT PRIMARY KEY,
      relationship_id TEXT NOT NULL,
      module_name TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    );
    ''',
    '''
    CREATE TABLE IF NOT EXISTS local_pending_operations (
      id TEXT PRIMARY KEY,
      op_type TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      retry_count INTEGER NOT NULL DEFAULT 0,
      next_retry_at INTEGER NOT NULL,
      created_at INTEGER NOT NULL
    );
    ''',
  ];
}

class LocalMessageRepository {
  final Database db;
  LocalMessageRepository(this.db);

  Future<void> initialize() async {
    for (final stmt in LocalSchema.createStatements) {
      await db.execute(stmt);
    }
  }

  Future<void> upsertMessage(DuoMessage msg, {String fileName = ''}) async {
    await db.transaction((txn) async {
      await txn.insert(
        'local_messages',
        {
          'id': msg.id,
          'relationship_id': msg.relationshipId,
          'sender_uid': msg.senderUid,
          'recipient_uid': msg.recipientUid,
          'idempotency_key': msg.idempotencyKey,
          'message_type': msg.type.name,
          'state': msg.state.name,
          'body': msg.plaintextBody,
          'reply_to_id': msg.replyToMessageId,
          'media_local_path': msg.mediaLocalPath,
          'media_object_key': msg.mediaObjectKey,
          'duration_seconds': msg.durationSeconds,
          'is_silent': msg.isSilent ? 1 : 0,
          'scheduled_for': msg.scheduledFor?.millisecondsSinceEpoch,
          'disappears_at': msg.disappearsAt?.millisecondsSinceEpoch,
          'created_at': msg.createdAt.millisecondsSinceEpoch,
          'edited_at': msg.editedAt?.millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.delete('local_search_index', where: 'message_id = ?', whereArgs: [msg.id]);
      if (msg.state != MessageState.deleted && (msg.plaintextBody != null || fileName.isNotEmpty)) {
        await txn.insert('local_search_index', {
          'message_id': msg.id,
          'relationship_id': msg.relationshipId,
          'sender_uid': msg.senderUid,
          'body': msg.plaintextBody ?? '',
          'file_name': fileName,
        });
      }
    });
  }

  /// Searches local FTS5 index (never sends queries to server).
  Future<List<Map<String, Object?>>> searchLocal({
    required String query,
    String? relationshipId,
    int limit = 50,
  }) async {
    final sanitized = query.replaceAll('"', '""');
    if (relationshipId != null) {
      return db.rawQuery(
        '''
        SELECT m.* FROM local_search_index s
        JOIN local_messages m ON m.id = s.message_id
        WHERE s.relationship_id = ? AND local_search_index MATCH ?
        ORDER BY m.created_at DESC LIMIT ?
        ''',
        [relationshipId, '"$sanitized"*', limit],
      );
    }
    return db.rawQuery(
      '''
      SELECT m.* FROM local_search_index s
      JOIN local_messages m ON m.id = s.message_id
      WHERE local_search_index MATCH ?
      ORDER BY m.created_at DESC LIMIT ?
      ''',
      ['"$sanitized"*', limit],
    );
  }

  /// Deletes a message locally and immediately removes it from the FTS5 index.
  Future<void> deleteMessage(String messageId) async {
    await db.transaction((txn) async {
      await txn.delete('local_messages', where: 'id = ?', whereArgs: [messageId]);
      await txn.delete('local_search_index', where: 'message_id = ?', whereArgs: [messageId]);
    });
  }

  /// Wipes all shared relationship data on Unpair while keeping personal settings intact.
  Future<void> eraseRelationshipData(String relationshipId) async {
    await db.transaction((txn) async {
      await txn.delete('local_messages', where: 'relationship_id = ?', whereArgs: [relationshipId]);
      await txn.delete('local_search_index', where: 'relationship_id = ?', whereArgs: [relationshipId]);
      await txn.delete('local_conversations', where: 'relationship_id = ?', whereArgs: [relationshipId]);
      await txn.delete('local_drafts', where: 'relationship_id = ?', whereArgs: [relationshipId]);
      await txn.delete('local_shared_data', where: 'relationship_id = ?', whereArgs: [relationshipId]);
    });
  }

  /// Rebuilds the FTS5 index completely after encrypted backup restoration.
  Future<void> rebuildSearchIndex() async {
    await db.transaction((txn) async {
      await txn.delete('local_search_index');
      await txn.execute('''
        INSERT INTO local_search_index (message_id, relationship_id, sender_uid, body, file_name)
        SELECT id, relationship_id, sender_uid, COALESCE(body, ''), ''
        FROM local_messages
        WHERE state != 'deleted'
      ''');
    });
  }
}
