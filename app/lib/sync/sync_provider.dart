import '../core/database/app_database.dart';

enum SyncMode {
  localOnly,
  selfHosted,
  webdav,
}

enum SyncRunStatus {
  idle,
  syncing,
  synced,
  error,
}

class SyncResult {
  const SyncResult({
    required this.success,
    this.pushedCount = 0,
    this.pulledCount = 0,
    this.serverVersion,
    this.message,
  });

  final bool success;
  final int pushedCount;
  final int pulledCount;
  final int? serverVersion;
  final String? message;
}

abstract class SyncBackend {
  SyncMode get mode;
  Future<SyncResult> sync(AppDatabase db);
}
