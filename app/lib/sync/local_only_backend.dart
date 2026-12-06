import '../core/database/app_database.dart';
import 'sync_provider.dart';

/// Default pure-offline backend: performs zero network requests.
class LocalOnlyBackend implements SyncBackend {
  const LocalOnlyBackend();

  @override
  SyncMode get mode => SyncMode.localOnly;

  @override
  Future<SyncResult> sync(AppDatabase db) async {
    return const SyncResult(success: true, message: 'local_only');
  }
}
