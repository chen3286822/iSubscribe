import '../core/database/app_database.dart';
import 'sync_provider.dart';

/// Phase 2 placeholder for WebDAV synchronization (Nextcloud / Synology WebDAV / Jianguoyun).
class WebDavBackendStub implements SyncBackend {
  const WebDavBackendStub();

  @override
  SyncMode get mode => SyncMode.webdav;

  @override
  Future<SyncResult> sync(AppDatabase db) async {
    return const SyncResult(
      success: false,
      message: 'WebDAV sync will arrive in Phase 2',
    );
  }
}
