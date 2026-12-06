import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:isubscribe/core/ai/ai_bill_parser.dart';
import 'package:isubscribe/core/ai/ai_config.dart';

void main() {
  test('AiBillParser parses fenced JSON from OpenAI-compatible text completion and matches preset', () async {
    final client = MockClient((req) async {
      expect(req.url.toString(), 'https://api.example.com/v1/chat/completions');
      expect(req.headers['Authorization'], 'Bearer sk-test');
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content': '''```json
{
  "name": "ChatGPT Plus",
  "price": 20.0,
  "currency": "USD",
  "subscription_type": "recurring",
  "renewal_mode": "auto",
  "billing_cycle_unit": "month",
  "billing_cycle_count": 1,
  "start_date": "2026-12-01",
  "next_billing_date": "2027-01-01",
  "confidence": 0.96
}
```''',
              },
            },
          ],
        }),
        200,
      );
    });

    final draft = await AiBillParser.parse(
      config: const AiConfig(
        baseUrl: 'https://api.example.com/v1',
        apiKey: 'sk-test',
        model: 'gpt-4o-mini',
      ),
      rawText: 'OpenAI ChatGPT Plus receipt \$20.00 USD on 2026-12-01',
      client: client,
    );

    expect(draft.usedAi, isTrue);
    expect(draft.name, 'ChatGPT Plus');
    expect(draft.price, 20.0);
    expect(draft.currency, 'USD');
    expect(draft.providerKey, 'chatgpt');
    expect(draft.categoryId, 'cat-ai');
    expect(draft.confidence, closeTo(0.96, 0.001));
  });

  test('AiBillParser attaches base64 image_url for vision screenshot parsing', () async {
    String? sentImageUrl;
    final client = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final messages = body['messages'] as List;
      final userMsg = messages[1] as Map<String, dynamic>;
      final content = userMsg['content'] as List;
      final imgPart = content[1] as Map<String, dynamic>;
      sentImageUrl = (imgPart['image_url'] as Map<String, dynamic>)['url'] as String;

      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content': jsonEncode({
                  'name': 'iCloud+ 200GB',
                  'price': 21.0,
                  'currency': 'CNY',
                  'subscription_type': 'recurring',
                  'renewal_mode': 'auto',
                  'billing_cycle_unit': 'month',
                  'billing_cycle_count': 1,
                  'start_date': '2026-12-05',
                  'confidence': 0.91,
                }),
              },
            },
          ],
        }),
        200,
      );
    });

    final draft = await AiBillParser.parse(
      config: const AiConfig(
        baseUrl: 'http://127.0.0.1:11434/v1',
        apiKey: '',
        model: 'qwen2.5-vl:7b',
      ),
      imageBytes: Uint8List.fromList([137, 80, 78, 71]),
      imageMimeType: 'image/png',
      client: client,
      now: DateTime(2026, 12, 6),
    );

    expect(sentImageUrl, startsWith('data:image/png;base64,'));
    expect(draft.name, 'iCloud+ 200GB');
    expect(draft.price, 21.0);
    expect(draft.currency, 'CNY');
    expect(draft.nextBillingDate, '2027-01-05');
  });

  test('AiBillParser local heuristic fallback parses Chinese and English bill text offline', () {
    final cnDraft = AiBillParser.parseHeuristic(
      '支付宝自动续费成功：哔哩哔哩大会员 年付 148元，扣款日期 2026-12-01',
      now: DateTime(2026, 12, 6),
    );
    expect(cnDraft.usedAi, isFalse);
    expect(cnDraft.name, '哔哩哔哩大会员');
    expect(cnDraft.price, 148.0);
    expect(cnDraft.currency, 'CNY');
    expect(cnDraft.billingCycleUnit, 'year');
    expect(cnDraft.nextBillingDate, '2027-12-01');

    final enDraft = AiBillParser.parseHeuristic(
      'Your receipt from Cursor Pro: \$20.00 USD monthly billed on 2026-12-02',
      now: DateTime(2026, 12, 6),
    );
    expect(enDraft.name, 'Cursor Pro');
    expect(enDraft.price, 20.0);
    expect(enDraft.currency, 'USD');
    expect(enDraft.billingCycleUnit, 'month');
  });
}
