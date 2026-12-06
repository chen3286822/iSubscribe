import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiProviderPreset {
  const AiProviderPreset({
    required this.id,
    required this.label,
    required this.baseUrl,
    required this.defaultModel,
  });

  final String id;
  final String label;
  final String baseUrl;
  final String defaultModel;
}

class AiConfig {
  const AiConfig({
    this.baseUrl = '',
    this.apiKey = '',
    this.model = '',
  });

  final String baseUrl;
  final String apiKey;
  final String model;

  /// True when Base URL and Model are set. Local Ollama works without an API key.
  bool get isConfigured =>
      baseUrl.trim().isNotEmpty && model.trim().isNotEmpty;

  bool get isLocalEndpoint {
    final lower = baseUrl.trim().toLowerCase();
    return lower.contains('localhost') ||
        lower.contains('127.0.0.1') ||
        lower.contains('192.168.') ||
        lower.contains('10.') ||
        lower.contains('100.');
  }

  String get normalizedBaseUrl {
    var trimmed = baseUrl.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  AiConfig copyWith({
    String? baseUrl,
    String? apiKey,
    String? model,
  }) {
    return AiConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
    );
  }

  static const List<AiProviderPreset> presets = [
    AiProviderPreset(
      id: 'deepseek',
      label: 'DeepSeek',
      baseUrl: 'https://api.deepseek.com/v1',
      defaultModel: 'deepseek-chat',
    ),
    AiProviderPreset(
      id: 'openai',
      label: 'OpenAI',
      baseUrl: 'https://api.openai.com/v1',
      defaultModel: 'gpt-4o-mini',
    ),
    AiProviderPreset(
      id: 'gemini',
      label: 'Gemini (OpenAI 兼容)',
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
      defaultModel: 'gemini-2.5-flash',
    ),
    AiProviderPreset(
      id: 'ollama',
      label: 'Ollama 本地',
      baseUrl: 'http://127.0.0.1:11434/v1',
      defaultModel: 'qwen2.5-vl:7b',
    ),
  ];
}

class AiConfigController extends Notifier<AiConfig> {
  static const _kBaseUrl = 'ai_base_url';
  static const _kApiKey = 'ai_api_key';
  static const _kModel = 'ai_model';

  @override
  AiConfig build() {
    _load();
    return const AiConfig();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = AiConfig(
      baseUrl: prefs.getString(_kBaseUrl) ?? '',
      apiKey: prefs.getString(_kApiKey) ?? '',
      model: prefs.getString(_kModel) ?? '',
    );
  }

  Future<void> save(AiConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    final cleaned = AiConfig(
      baseUrl: config.normalizedBaseUrl,
      apiKey: config.apiKey.trim(),
      model: config.model.trim(),
    );
    await prefs.setString(_kBaseUrl, cleaned.baseUrl);
    await prefs.setString(_kApiKey, cleaned.apiKey);
    await prefs.setString(_kModel, cleaned.model);
    state = cleaned;
  }
}

final aiConfigProvider = NotifierProvider<AiConfigController, AiConfig>(
  AiConfigController.new,
);
