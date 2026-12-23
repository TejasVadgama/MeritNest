import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/models/app_user.dart';
import '../sqlite/meritnest_database.dart';

/// Current synchronization lifecycle state shown in UI.
enum SyncState {
  idle('Idle'),
  syncing('Syncing...'),
  synced('Synced'),
  offline('Offline — Pending'),
  error('Sync Error');

  const SyncState(this.label);
  final String label;
}

/// Durable entry queued for Cloud Firestore synchronization.
class PendingSyncItem {
  const PendingSyncItem({
    required this.id,
    required this.collectionName,
    required this.documentId,
    required this.payloadJson,
    required this.updatedAt,
    this.attempts = 0,
    this.lastError,
  });

  final String id;
  final String collectionName;
  final String documentId;
  final String payloadJson;
  final DateTime updatedAt;
  final int attempts;
  final String? lastError;

  Map<String, Object?> decodePayload() =>
      Map<String, Object?>.from(jsonDecode(payloadJson) as Map);
}

/// Result of a timestamp-based merge check between local and cloud records.
enum MergeDecision {
  keepLocal,
  applyCloud,
}

/// Manages durable offline-first SQLite <-> Cloud Firestore synchronization.
///
/// Key guarantees:
/// 1. Synthetic demo records (`isDemoData == true`) are NEVER queued or uploaded.
/// 2. Failed uploads remain persisted in `sync_queue` with attempt count & error.
/// 3. Newer cloud records are never silently overwritten by older local values.
class SyncEngine extends ChangeNotifier {
  SyncEngine({
    required this.database,
    this._firestore,
  });

  final MeritNestDatabase database;
  final FirebaseFirestore? _firestore;

  SyncState _state = SyncState.idle;
  int _pendingCount = 0;
  DateTime? _lastSyncedAt;
  String? _lastError;

  SyncState get state => _state;
  int get pendingCount => _pendingCount;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;

  /// Timestamp comparison preventing older local edits from overwriting newer
  /// cloud records.
  static MergeDecision resolveConflict({
    required DateTime localUpdatedAt,
    required DateTime cloudUpdatedAt,
  }) {
    if (cloudUpdatedAt.isAfter(localUpdatedAt)) {
      return MergeDecision.applyCloud;
    }
    return MergeDecision.keepLocal;
  }

  /// Queues a real (non-demo) record for cloud synchronization.
  Future<bool> enqueue({
    required String collectionName,
    required String documentId,
    required Map<String, Object?> payload,
    DateTime? updatedAt,
  }) async {
    // Hard safeguard: NEVER upload synthetic demo records to Firestore.
    if (payload['isDemoData'] == true) {
      return false;
    }

    final timestamp = (updatedAt ?? DateTime.now()).toUtc().toIso8601String();
    final enriched = <String, Object?>{
      ...payload,
      'updatedAt': payload['updatedAt'] ?? timestamp,
    };

    await database.raw.insert(
      'sync_queue',
      {
        'id': '$collectionName::$documentId',
        'collection_name': collectionName,
        'document_id': documentId,
        'payload_json': jsonEncode(enriched),
        'updated_at': timestamp,
        'attempts': 0,
        'last_error': null,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await refreshPendingCount();
    return true;
  }

  Future<List<PendingSyncItem>> pendingItems() async {
    final rows = await database.raw.query(
      'sync_queue',
      orderBy: 'updated_at ASC',
    );
    return rows
        .map(
          (r) => PendingSyncItem(
            id: r['id'] as String,
            collectionName: r['collection_name'] as String,
            documentId: r['document_id'] as String,
            payloadJson: r['payload_json'] as String,
            updatedAt: DateTime.tryParse(r['updated_at'] as String) ??
                DateTime.fromMillisecondsSinceEpoch(0),
            attempts: (r['attempts'] as int?) ?? 0,
            lastError: r['last_error'] as String?,
          ),
        )
        .toList();
  }

  Future<void> refreshPendingCount() async {
    final countResult = Sqflite.firstIntValue(
      await database.raw.rawQuery('SELECT COUNT(*) FROM sync_queue'),
    );
    _pendingCount = countResult ?? 0;
    notifyListeners();
  }

  /// Uploads pending non-demo records to Firestore using conflict checks.
  ///
  /// Requires an authenticated Firebase [user] and initialized Firestore client.
  Future<({int uploaded, int failed, int skippedConflicts})> flushQueue({
    required AppUser user,
  }) async {
    final db = _firestore;
    if (db == null) {
      _state = SyncState.offline;
      _lastError = 'Cloud Firestore client not connected.';
      notifyListeners();
      return (uploaded: 0, failed: 0, skippedConflicts: 0);
    }

    final items = await pendingItems();
    if (items.isEmpty) {
      _state = SyncState.synced;
      _lastSyncedAt = DateTime.now();
      _lastError = null;
      notifyListeners();
      return (uploaded: 0, failed: 0, skippedConflicts: 0);
    }

    _state = SyncState.syncing;
    _lastError = null;
    notifyListeners();

    var uploaded = 0;
    var failed = 0;
    var skippedConflicts = 0;

    for (final item in items) {
      final payload = item.decodePayload();
      if (payload['isDemoData'] == true) {
        await database.raw.delete(
          'sync_queue',
          where: 'id = ?',
          whereArgs: [item.id],
        );
        continue;
      }

      try {
        final ref = db.collection(item.collectionName).doc(item.documentId);
        final remoteSnap = await ref.get();

        if (remoteSnap.exists && remoteSnap.data() != null) {
          final remoteUpdatedRaw = remoteSnap.data()!['updatedAt'];
          if (remoteUpdatedRaw is String) {
            final remoteUpdated = DateTime.tryParse(remoteUpdatedRaw);
            if (remoteUpdated != null &&
                resolveConflict(
                      localUpdatedAt: item.updatedAt,
                      cloudUpdatedAt: remoteUpdated,
                    ) ==
                    MergeDecision.applyCloud) {
              // Cloud record is newer — do NOT silently overwrite it.
              skippedConflicts++;
              await database.raw.delete(
                'sync_queue',
                where: 'id = ?',
                whereArgs: [item.id],
              );
              continue;
            }
          }
        }

        await ref.set(payload, SetOptions(merge: true));
        await database.raw.delete(
          'sync_queue',
          where: 'id = ?',
          whereArgs: [item.id],
        );
        uploaded++;
      } catch (e) {
        failed++;
        await database.raw.update(
          'sync_queue',
          {
            'attempts': item.attempts + 1,
            'last_error': e.toString(),
          },
          where: 'id = ?',
          whereArgs: [item.id],
        );
        _lastError = e.toString();
      }
    }

    await refreshPendingCount();
    _state = failed > 0
        ? SyncState.error
        : (_pendingCount == 0 ? SyncState.synced : SyncState.offline);
    if (failed == 0) {
      _lastSyncedAt = DateTime.now();
    }
    notifyListeners();
    return (
      uploaded: uploaded,
      failed: failed,
      skippedConflicts: skippedConflicts,
    );
  }
}
