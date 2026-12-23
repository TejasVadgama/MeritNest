import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/models/app_user.dart';
import '../firebase/firestore_mappers.dart';
import '../firebase/firestore_repositories.dart';
import '../sqlite/meritnest_database.dart';
import '../sqlite/sqlite_local_store.dart';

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

/// Summary returned by a bidirectional sync cycle.
class SyncCycleResult {
  const SyncCycleResult({
    this.uploaded = 0,
    this.downloaded = 0,
    this.failed = 0,
    this.appliedCloudConflicts = 0,
  });

  final int uploaded;
  final int downloaded;
  final int failed;
  final int appliedCloudConflicts;
}

/// Bidirectional offline-first SQLite <-> Cloud Firestore synchronization engine.
///
/// Key guarantees:
/// 1. Synthetic demo records (`isDemoData == true`) are NEVER queued or uploaded.
/// 2. Failed uploads remain persisted in `sync_queue` with attempt count & error.
/// 3. Newer cloud records are ACTUALLY written back to SQLite, never merely
///    discarded from the queue.
/// 4. [pullAuthorizedRecords] fetches only rule-scoped records for [AppUser].
class SyncEngine extends ChangeNotifier {
  SyncEngine({
    required this.database,
    this._firestore,
  }) : _store = SqliteLocalStore(database);

  final MeritNestDatabase database;
  final FirebaseFirestore? _firestore;
  final SqliteLocalStore _store;

  SyncState _state = SyncState.idle;
  int _pendingCount = 0;
  DateTime? _lastSyncedAt;
  String? _lastError;

  SyncState get state => _state;
  int get pendingCount => _pendingCount;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;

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

  /// Applies a newer cloud document directly into the local SQLite database.
  Future<void> _applyCloudDocument(
    String collectionName,
    String docId,
    Map<String, Object?> data,
  ) async {
    switch (collectionName) {
      case FirestoreCollections.students:
        await _store.upsertStudent(FirestoreMappers.studentFromMap(docId, data));
      case FirestoreCollections.attendance:
        await _store
            .upsertAttendance(FirestoreMappers.attendanceFromMap(docId, data));
      case FirestoreCollections.homework:
        await _store
            .upsertHomework(FirestoreMappers.homeworkFromMap(docId, data));
      case FirestoreCollections.submissions:
        await _store
            .upsertSubmission(FirestoreMappers.submissionFromMap(docId, data));
      case FirestoreCollections.results:
        await _store.upsertResult(FirestoreMappers.resultFromMap(docId, data));
      case FirestoreCollections.fees:
        await _store.upsertFee(FirestoreMappers.feeFromMap(docId, data));
      case FirestoreCollections.evaluations:
        await _store
            .upsertEvaluation(FirestoreMappers.evaluationFromMap(docId, data));
      case FirestoreCollections.policyCurrent:
      case FirestoreCollections.policyHistory:
        await _store.savePolicyVersion(
          FirestoreMappers.classificationConfigFromMap(data),
        );
      case FirestoreCollections.announcements:
        await _store.upsertAnnouncement(
          FirestoreMappers.announcementFromMap(docId, data),
        );
    }
  }

  /// Uploads pending non-demo records and applies newer cloud records locally.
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
    var appliedCloud = 0;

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
          final remoteData = remoteSnap.data()!;
          final remoteUpdatedRaw = remoteData['updatedAt'];
          if (remoteUpdatedRaw is String) {
            final remoteUpdated = DateTime.tryParse(remoteUpdatedRaw);
            if (remoteUpdated != null &&
                resolveConflict(
                      localUpdatedAt: item.updatedAt,
                      cloudUpdatedAt: remoteUpdated,
                    ) ==
                    MergeDecision.applyCloud) {
              // Actually persist the newer cloud document into local SQLite.
              await _applyCloudDocument(
                item.collectionName,
                item.documentId,
                remoteData,
              );
              appliedCloud++;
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
      skippedConflicts: appliedCloud,
    );
  }

  /// Downloads authorized cloud records using scoped Firestore repositories
  /// into local SQLite, skipping records that still have pending local edits.
  Future<int> pullAuthorizedRecords(AppUser user) async {
    final db = _firestore;
    if (db == null) {
      _state = SyncState.offline;
      notifyListeners();
      return 0;
    }

    final pendingKeys =
        (await pendingItems()).map((i) => i.id).toSet();
    bool hasPending(String col, String id) => pendingKeys.contains('$col::$id');

    var downloaded = 0;

    final students =
        await FirestoreStudentRepository(firestore: db).fetchVisibleTo(user);
    for (final s in students) {
      if (!hasPending(FirestoreCollections.students, s.id)) {
        await _store.upsertStudent(s);
        downloaded++;
      }
    }

    final classIds = {
      ...user.authorizedClassIds,
      ...user.linkedClassIds,
      ...students.map((s) => s.classId),
    };

    final attendance =
        await FirestoreAttendanceRepository(firestore: db).fetchVisibleTo(user);
    for (final a in attendance) {
      if (!hasPending(FirestoreCollections.attendance, a.id)) {
        await _store.upsertAttendance(a);
        downloaded++;
      }
    }

    final hwRepo = FirestoreHomeworkRepository(firestore: db);
    final homework = await hwRepo.fetchItemsVisibleTo(
      user,
      userClassIds: classIds,
    );
    for (final h in homework) {
      if (!hasPending(FirestoreCollections.homework, h.id)) {
        await _store.upsertHomework(h);
        downloaded++;
      }
      final subs = await hwRepo.fetchSubmissionsFor(
        user,
        h.id,
        classId: h.classId,
      );
      for (final sub in subs) {
        if (!hasPending(FirestoreCollections.submissions, sub.id)) {
          await _store.upsertSubmission(sub);
          downloaded++;
        }
      }
    }

    final results =
        await FirestoreResultRepository(firestore: db).fetchVisibleTo(user);
    for (final r in results) {
      if (!hasPending(FirestoreCollections.results, r.id)) {
        await _store.upsertResult(r);
        downloaded++;
      }
    }

    if (!user.isTeacher) {
      final fees =
          await FirestoreFeeRepository(firestore: db).fetchVisibleTo(user);
      for (final f in fees) {
        if (!hasPending(FirestoreCollections.fees, f.id)) {
          await _store.upsertFee(f);
          downloaded++;
        }
      }
    }

    final evalRepo = FirestoreEvaluationRepository(firestore: db);
    if (!hasPending(FirestoreCollections.policyCurrent, 'active')) {
      final policy = await evalRepo.fetchConfig();
      await _store.savePolicyVersion(policy);
    }
    if (user.isAdmin || user.isTeacher) {
      final history = await evalRepo.fetchPolicyHistory();
      for (final h in history) {
        await _store.savePolicyVersion(h);
      }
    }
    final evaluations = await evalRepo.fetchVisibleTo(user);
    for (final e in evaluations) {
      if (!hasPending(FirestoreCollections.evaluations, e.id)) {
        await _store.upsertEvaluation(e);
        downloaded++;
      }
    }

    final announcements = await FirestoreAnnouncementRepository(firestore: db)
        .fetchVisibleTo(user, userClassIds: classIds);
    for (final a in announcements) {
      if (!hasPending(FirestoreCollections.announcements, a.id)) {
        await _store.upsertAnnouncement(a);
        downloaded++;
      }
    }

    _lastSyncedAt = DateTime.now();
    _state = _pendingCount == 0 ? SyncState.synced : SyncState.offline;
    notifyListeners();
    return downloaded;
  }

  /// Runs a full bidirectional sync cycle: push pending local changes, then
  /// pull authorized cloud updates into SQLite.
  Future<SyncCycleResult> synchronize(AppUser user) async {
    final push = await flushQueue(user: user);
    var downloaded = 0;
    String? pullError;
    try {
      downloaded = await pullAuthorizedRecords(user);
    } catch (e) {
      pullError = e.toString();
      _lastError = pullError;
      _state = SyncState.error;
      notifyListeners();
    }
    return SyncCycleResult(
      uploaded: push.uploaded,
      downloaded: downloaded,
      failed: push.failed + (pullError != null ? 1 : 0),
      appliedCloudConflicts: push.skippedConflicts,
    );
  }
}
