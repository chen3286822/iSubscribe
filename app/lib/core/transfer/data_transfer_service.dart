import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../database/sync_mappers.dart';

class DataTransferService {
  const DataTransferService._();
  static const Uuid _uuid = Uuid();

  /// Exports all non-deleted entities into a lossless JSON backup string.
  static Future<String> exportJson(AppDatabase db) async {
    final subs = await db.getAllNonDeletedSubscriptions();
    final recs = await db.getAllNonDeletedBillingRecords();
    final cats = await db.getAllNonDeletedCategories();
    final methods = await db.getAllNonDeletedPaymentMethods();
    final settings = await db.getOrCreateSettings();

    final payload = {
      'schema_version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'subscriptions': subs.map(subscriptionToSyncJson).toList(),
      'billing_records': recs.map(billingRecordToSyncJson).toList(),
      'categories': cats.map(categoryToSyncJson).toList(),
      'payment_methods': methods.map(paymentMethodToSyncJson).toList(),
      'user_settings': [userSettingToSyncJson(settings)],
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Restores records from a JSON backup, marking imported entities dirty for sync.
  static Future<int> importJson(AppDatabase db, String jsonContent) async {
    final decoded = jsonDecode(jsonContent) as Map<String, dynamic>;
    final now = DateTime.now().millisecondsSinceEpoch;
    var count = 0;

    final cats = ((decoded['categories'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map((j) => categoryFromSyncJson(j).copyWith(updatedAtMs: now, isDirty: true))
        .toList();
    final methods = ((decoded['payment_methods'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map((j) => paymentMethodFromSyncJson(j).copyWith(updatedAtMs: now, isDirty: true))
        .toList();
    final subs = ((decoded['subscriptions'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map((j) => subscriptionFromSyncJson(j).copyWith(updatedAtMs: now, isDirty: true))
        .toList();
    final recs = ((decoded['billing_records'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map((j) => billingRecordFromSyncJson(j).copyWith(updatedAtMs: now, isDirty: true))
        .toList();
    final settingsList = ((decoded['user_settings'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map((j) => userSettingFromSyncJson(j).copyWith(updatedAtMs: now, isDirty: true))
        .toList();

    await db.transaction(() async {
      for (final c in cats) {
        await db.into(db.categories).insertOnConflictUpdate(c);
      }
      for (final m in methods) {
        await db.into(db.paymentMethods).insertOnConflictUpdate(m);
      }
      for (final st in settingsList) {
        await db.into(db.userSettings).insertOnConflictUpdate(st);
      }
      for (final s in subs) {
        await db.into(db.subscriptions).insertOnConflictUpdate(s);
        count++;
      }
      for (final r in recs) {
        await db.into(db.billingRecords).insertOnConflictUpdate(r);
      }
    });

    return count;
  }

  /// Exports active/all non-deleted subscriptions to RFC 4180 CSV.
  static Future<String> exportCsv(AppDatabase db) async {
    final subs = await db.getAllNonDeletedSubscriptions();
    final buf = StringBuffer();
    buf.writeln(
      'name,price,renewal_price,voucher_amount,currency,subscription_type,renewal_mode,status,billing_cycle_unit,billing_cycle_count,start_date,next_billing_date,is_shared,total_seats,my_seats,my_share_amount,url,icon_url,tiers_json,notes',
    );
    for (final s in subs) {
      final row = [
        s.name,
        s.price.toString(),
        s.renewalPrice?.toString() ?? '',
        s.voucherAmount?.toString() ?? '',
        s.currency,
        s.subscriptionType,
        s.renewalMode,
        s.status,
        s.billingCycleUnit,
        s.billingCycleCount.toString(),
        s.startDate,
        s.nextBillingDate ?? '',
        s.isShared ? '1' : '0',
        s.totalSeats.toString(),
        s.mySeats.toString(),
        s.myShareAmount?.toString() ?? '',
        s.url ?? '',
        s.iconUrl ?? '',
        s.tiersJson ?? '',
        s.notes ?? '',
      ].map(_csvEscape).join(',');
      buf.writeln(row);
    }
    return buf.toString();
  }

  /// Imports subscriptions from CSV (header row required).
  static Future<int> importCsv(AppDatabase db, String csvContent) async {
    final rows = _parseCsv(csvContent);
    if (rows.length <= 1) return 0;

    final header = rows.first.map((e) => e.trim().toLowerCase()).toList();
    int col(String name) => header.indexOf(name);
    final nameIdx = col('name');
    final priceIdx = col('price');
    if (nameIdx < 0 || priceIdx < 0) {
      throw const FormatException('CSV must include "name" and "price" columns');
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final today = AppDatabase.formatDate(DateTime.now());
    var imported = 0;

    await db.transaction(() async {
      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        if (row.isEmpty || nameIdx >= row.length) continue;
        final name = row[nameIdx].trim();
        if (name.isEmpty) continue;

        String cell(String key, [String fallback = '']) {
          final idx = col(key);
          if (idx < 0 || idx >= row.length) return fallback;
          final v = row[idx].trim();
          return v.isEmpty ? fallback : v;
        }

        final price = double.tryParse(cell('price', '0')) ?? 0.0;
        final renewalPrice = double.tryParse(cell('renewal_price'));
        final voucherAmount = double.tryParse(cell('voucher_amount'));
        final currency = cell('currency', 'CNY').toUpperCase();
        final subType = cell('subscription_type', 'recurring');
        final renewal = cell('renewal_mode', 'auto');
        final status = cell('status', 'active');
        final unit = cell('billing_cycle_unit', 'month');
        final count = int.tryParse(cell('billing_cycle_count', '1')) ?? 1;
        final startDate = cell('start_date', today);
        final nextDate = cell('next_billing_date');
        final isShared = cell('is_shared', '0') == '1' ||
            cell('is_shared', '').toLowerCase() == 'true';
        final totalSeats = int.tryParse(cell('total_seats', '1')) ?? 1;
        final mySeats = int.tryParse(cell('my_seats', '1')) ?? 1;
        final myShare = double.tryParse(cell('my_share_amount'));
        final url = cell('url');
        final iconUrl = cell('icon_url');
        final tiersJson = cell('tiers_json');
        final notes = cell('notes');

        await db.into(db.subscriptions).insert(
              SubscriptionsCompanion.insert(
                id: _uuid.v4(),
                name: name,
                subscriptionType: Value(subType),
                renewalMode: Value(renewal),
                status: Value(status),
                price: price,
                renewalPrice: Value(renewalPrice),
                voucherAmount: Value(voucherAmount),
                currency: Value(currency),
                billingCycleUnit: Value(unit),
                billingCycleCount: Value(count),
                startDate: startDate,
                nextBillingDate:
                    Value(nextDate.isEmpty ? null : nextDate),
                isShared: Value(isShared),
                totalSeats: Value(totalSeats),
                mySeats: Value(mySeats),
                myShareAmount: Value(myShare),
                tiersJson: Value(tiersJson.isEmpty ? null : tiersJson),
                url: Value(url.isEmpty ? null : url),
                iconUrl: Value(iconUrl.isEmpty ? null : iconUrl),
                notes: Value(notes.isEmpty ? null : notes),
                createdAtMs: now,
                updatedAtMs: now,
                isDirty: const Value(true),
              ),
            );
        imported++;
      }
    });

    return imported;
  }

  static String _csvEscape(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static List<List<String>> _parseCsv(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    var field = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          row.add(field.toString());
          field = StringBuffer();
        } else if (ch == '\r') {
          if (i + 1 < input.length && input[i + 1] == '\n') i++;
          row.add(field.toString());
          rows.add(row);
          row = <String>[];
          field = StringBuffer();
        } else if (ch == '\n') {
          row.add(field.toString());
          rows.add(row);
          row = <String>[];
          field = StringBuffer();
        } else {
          field.write(ch);
        }
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }
    return rows;
  }
}
