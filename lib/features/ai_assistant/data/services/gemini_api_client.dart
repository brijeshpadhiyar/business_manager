import 'dart:convert';

import 'package:business_manager/features/ai_assistant/domain/entities/ai_assistant_entities.dart';
import 'package:http/http.dart' as http;

/// Minimal cross-platform Gemini REST client (`gemini-2.5-flash`).
///
/// Only receives role-sanitized aggregated workshop totals; never transmits
/// phone numbers, bank details, or raw SQLite rows.
class GeminiApiClient {
  GeminiApiClient({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;

  static const String _model = 'gemini-2.5-flash';

  Future<String> generateAnswer({
    required String apiKey,
    required String question,
    required SanitizedWorkshopContext context,
    required String localeCode,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
    );
    final langName = localeCode == 'gu' ? 'Gujarati' : 'English';
    final systemInstruction =
        'You are StitchFlow AI, a concise garment workshop assistant. '
        'Answer in $langName in 2-4 short practical sentences using ONLY the '
        'provided sanitized JSON totals. Never invent figures or mention fields '
        'that are absent (permission-restricted).';

    final payload = {
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'text':
                  '$systemInstruction\n\n'
                  'Workshop Context JSON: ${jsonEncode(context.toSanitizedJson())}\n\n'
                  'User Question: $question',
            },
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.3,
        'maxOutputTokens': 260,
      },
    };

    final response = await _http
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw Exception('Invalid Gemini response');
    }
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw Exception('Empty Gemini candidates');
    }
    final content = (candidates.first as Map)['content'] as Map?;
    final parts = content?['parts'] as List?;
    if (parts == null || parts.isEmpty) {
      throw Exception('Empty Gemini parts');
    }
    final text = (parts.first as Map)['text']?.toString().trim();
    if (text == null || text.isEmpty) {
      throw Exception('Blank Gemini text');
    }
    return text;
  }
}
