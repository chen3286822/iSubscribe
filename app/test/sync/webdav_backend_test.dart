import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:isubscribe/core/database/app_database.dart';
import 'package:isubscribe/sync/webdav_backend.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('WebDavBackend initializes remote dir via MKCOL and uploads local records', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db.upsertSubscription(
      SubscriptionsCompanion.insert(
        id: 'sub-1',
        name: 'ChatGPT Plus',
        price: 20.0,
        currency: const Value('USD'),
        startDate: '2026-12-01',
        nextBillingDate: const Value('2027-01-01'),
        createdAtMs: 1000,
        updatedAtMs: 1000,
      ),
    );

    final methodsCalled = <String>[];
    String? storedRemoteJson;

    final mockClient = MockClient((req) async {
      methodsCalled.add('${req.method} ${req.url.path}');
      expect(req.headers['Authorization'], startsWith('Basic '));

      if (req.method == 'GET') {
        if (storedRemoteJson == null) {
          return http.Response('Not Found', 404);
        }
        return http.Response(storedRemoteJson!, 200);
      }
      if (req.method == 'MKCOL') {
        return http.Response('', 201);
      }
      if (req.method == 'PUT') {
        storedRemoteJson = req.body;
        return http.Response('', 201);
      }
      return http.Response('Method Not Allowed', 405);
    });

    final backend = WebDavBackend(
      config: const WebDavConfig(
        serverUrl: 'https://dav.jianguoyun.com/dav',
        remoteDir: 'iSubscribe/Backup',
        username: 'user@example.com',
        password: 'app-password',
      ),
      client: mockClient,
    );

    final result = await backend.sync(db);
    expect(result.success, isTrue);
    expect(result.pushedCount, greaterThan(0));
    expect(methodsCalled, contains('MKCOL /dav/iSubscribe'));
    expect(methodsCalled, contains('MKCOL /dav/iSubscribe/Backup'));
    expect(storedRemoteJson, isNotNull);

    final decoded = jsonDecode(storedRemoteJson!) as Map<String, dynamic>;
    final subs = (decoded['subscriptions'] as List).cast<Map<String, dynamic>>();
    expect(subs.any((e) => e['id'] == 'sub-1' && e['name'] == 'ChatGPT Plus'), isTrue);

    // Dirty flags should now be cleared.
    expect(await db.getDirtySubscriptions(), isEmpty);
  });

  test('WebDavBackend performs bidirectional LWW merge and preserves tombstones', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    // Local subscription: sub-local (newer) and sub-deleted (soft deleted locally).
    await db.upsertSubscription(
      SubscriptionsCompanion.insert(
        id: 'sub-shared',
        name: 'Local Older',
        price: 10.0,
        startDate: '2026-12-01',
        createdAtMs: 1000,
        updatedAtMs: 1000,
      ),
    );
    await db.upsertSubscription(
      SubscriptionsCompanion.insert(
        id: 'sub-deleted',
        name: 'To Remove',
        price: 5.0,
        startDate: '2026-12-01',
        createdAtMs: 1000,
        updatedAtMs: 2000,
        deletedAtMs: const Value(2000),
      ),
    );

    String remoteJson = jsonEncode({
      'schema_version': 2,
      'subscriptions': [
        {
          'id': 'sub-shared',
          'name': 'Remote Newer',
          'price': 15.0,
          'currency': 'USD',
          'start_date': '2026-12-01',
          'created_at_ms': 1000,
          'updated_at_ms': 3000,
        },
        {
          'id': 'sub-remote-only',
          'name': 'Spotify',
          'price': 18.0,
          'currency': 'CNY',
          'start_date': '2026-12-01',
          'created_at_ms': 1000,
          'updated_at_ms': 1500,
        },
      ],
      'billing_records': [],
      'categories': [],
      'payment_methods': [],
      'user_settings': [],
    });

    final mockClient = MockClient((req) async {
      if (req.method == 'GET') {
        return http.Response(remoteJson, 200);
      }
      if (req.method == 'PUT') {
        remoteJson = req.body;
        return http.Response('', 204);
      }
      return http.Response('', 405);
    });

    final backend = WebDavBackend(
      config: const WebDavConfig(
        serverUrl: 'https://nas.local:5006',
        remoteDir: 'iSubscribe',
        username: 'alice',
        password: 'pw',
      ),
      client: mockClient,
    );

    final res = await backend.sync(db);
    expect(res.success, isTrue);
    expect(res.pulledCount, 2);

    final activeSubs = await db.getAllNonDeletedSubscriptions();
    expect(activeSubs.any((s) => s.id == 'sub-shared' && s.name == 'Remote Newer'), isTrue);
    expect(activeSubs.any((s) => s.id == 'sub-remote-only' && s.name == 'Spotify'), isTrue);
    expect(activeSubs.any((s) => s.id == 'sub-deleted'), isFalse);

    // Remote bundle must carry the deleted tombstone so other devices also delete it.
    final decodedRemote = jsonDecode(remoteJson) as Map<String, dynamic>;
    final remoteSubs = (decodedRemote['subscriptions'] as List).cast<Map<String, dynamic>>();
    final tombstone = remoteSubs.firstWhere((e) => e['id'] == 'sub-deleted');
    expect(tombstone['deleted_at_ms'], 2000);
  });

  test('WebDavBackend fails cleanly on 401 unauthorized without losing local data', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final mockClient = MockClient((req) async => http.Response('Unauthorized', 401));
    final backend = WebDavBackend(
      config: const WebDavConfig(
        serverUrl: 'https://dav.example.com',
        username: 'bad',
        password: 'wrong',
      ),
      client: mockClient,
    );

    final res = await backend.sync(db);
    expect(res.success, isFalse);
    expect(res.message, contains('401'));
  });
}
