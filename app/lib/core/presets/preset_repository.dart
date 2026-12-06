import 'dart:convert';

import 'package:flutter/services.dart';

class ServicePreset {
  const ServicePreset({
    required this.key,
    required this.name,
    required this.icon,
    required this.color,
    required this.price,
    required this.currency,
    required this.unit,
    required this.count,
    required this.category,
    this.url = '',
  });

  factory ServicePreset.fromJson(Map<String, dynamic> json) {
    return ServicePreset(
      key: json['key'] as String,
      name: json['name'] as String,
      icon: (json['icon'] as String?) ?? 'credit_card',
      color: (json['color'] as String?) ?? '#007AFF',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] as String?) ?? 'CNY',
      unit: (json['unit'] as String?) ?? 'month',
      count: (json['count'] as int?) ?? 1,
      category: (json['category'] as String?) ?? 'other',
      url: (json['url'] as String?) ?? '',
    );
  }

  final String key;
  final String name;
  final String icon;
  final String color;
  final double price;
  final String currency;
  final String unit;
  final int count;
  final String category;
  final String url;
}

class PresetRepository {
  PresetRepository._();

  static List<ServicePreset>? _cached;

  static Future<List<ServicePreset>> loadAll() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString('assets/data/presets.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    _cached = decoded
        .map((e) => ServicePreset.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _cached!;
  }
}
