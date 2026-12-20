import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'database_helper.dart';

/// Overall sync state shown in the app bar / status card.
enum SyncState { idle, syncing, synced, failed, offline, notConfigured }

/// Uploads pending local rows to the Supabase `students` table.
///
/// No data loss / no duplication:
/// - Every record has a device-generated UUID primary key.
/// - Upload uses `upsert`, so re-syncing the same record updates the
///   same cloud row instead of creating a duplicate.
/// - Deletes are soft deletes (`is_deleted = true`) until synced,
///   then the local row is removed permanently.
/// - A record is only marked `synced` after Supabase accepts it;
///   failures stay `failed`/`pending` and are retried later.
class SyncService extends ChangeNotifier {
  SyncService({required this.isConfigured});

  /// False while the placeholder Supabase keys are still in main.dart.
  final bool isConfigured;

  SyncState _state = SyncState.idle;
  SyncState get state => _state;

  String _message = 'Not synced yet';
  String get message => _message;

  bool _syncInProgress = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  String get stateLabel {
    switch (_state) {
      case SyncState.syncing:
        return 'Syncing';
      case SyncState.synced:
        return 'Synced';
      case SyncState.failed:
        return 'Failed';
      case SyncState.offline:
        return 'Offline — will sync automatically';
      case SyncState.notConfigured:
        return 'Keys not added yet';
      case SyncState.idle:
        return 'Pending';
    }
  }

  /// Start automatic background sync:
  /// 1) sync once when the app starts,
  /// 2) sync again whenever internet connectivity returns.
  void startAutoSync() {
    if (!isConfigured) {
      _state = SyncState.notConfigured;
      _message =
          'Add Supabase keys in lib/main.dart.';
      notifyListeners();
      return;
    }
    _connectivitySub =
        Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online) {
        syncPending();
      } else {
        _state = SyncState.offline;
        _message = 'No internet. Changes are saved locally.';
        notifyListeners();
      }
    });
    // Sync on app start.
    syncPending();
  }

  Future<bool> _hasInternet() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Push every pending/failed local row to Supabase.
  /// Returns true when everything pending was uploaded.
  Future<bool> syncPending() async {
    if (!isConfigured) {
      _state = SyncState.notConfigured;
      _message =
          'Local mode: add your Supabase URL and anon key in '
          'lib/main.dart to enable cloud sync. Records are safe in '
          'local SQLite and stay Pending.';
      notifyListeners();
      return false;
    }
    if (_syncInProgress) return false;
    _syncInProgress = true;
    try {
      if (!await _hasInternet()) {
        _state = SyncState.offline;
        _message = 'No internet. Changes are saved locally.';
        notifyListeners();
        return false;
      }

      final db = DatabaseHelper.instance;
      final pending = await db.getPendingStudents();
      if (pending.isEmpty) {
        _state = SyncState.synced;
        _message = 'All records are synced.';
        notifyListeners();
        return true;
      }

      _state = SyncState.syncing;
      _message = 'Syncing ${pending.length} record(s)...';
      notifyListeners();

      final client = Supabase.instance.client;
      var failures = 0;

      for (final student in pending) {
        await db.setSyncStatus(student.id, 'syncing');
        notifyListeners();
        try {
          // Upsert by UUID: insert if new, update if it already exists.
          await client.from('students').upsert(student.toSupabaseRow());
          if (student.isDeleted == 1) {
            // Delete reached the cloud — now remove the local row.
            await db.hardDeleteStudent(student.id);
          } else {
            await db.setSyncStatus(student.id, 'synced');
          }
        } catch (e) {
          failures++;
          await db.setSyncStatus(student.id, 'failed');
          debugPrint('Sync failed for ${student.id}: $e');
        }
        notifyListeners();
      }

      if (failures == 0) {
        _state = SyncState.synced;
        _message =
            'Synced ${pending.length} record(s) at ${_timeNow()}.';
      } else {
        _state = SyncState.failed;
        _message =
            '$failures record(s) failed to sync. They are safe locally and will retry.';
      }
      notifyListeners();
      return failures == 0;
    } catch (e) {
      _state = SyncState.failed;
      _message = 'Sync failed: $e';
      notifyListeners();
      return false;
    } finally {
      _syncInProgress = false;
    }
  }

  String _timeNow() {
    final now = DateTime.now();
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
