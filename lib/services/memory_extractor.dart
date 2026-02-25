import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/message.dart';
import '../models/memory.dart';
import 'storage_service.dart';

class MemoryExtractor {
  static Future<void> extractMemoriesInBackground(StorageService storage, List<Message> messages) async {
    if (!storage.getMemoryEnabled()) return;

    final activeChar = storage.getActiveCharacter();
    if (activeChar == null) return;

    // Only extract if we have enough messages (e.g., at least 4 messages to have some context)
    if (messages.length < 4) return;

    // Check if we need to extract (e.g., every 6 messages)
    // A simple heuristic: if the length is a multiple of 6
    if (messages.length % 6 != 0) return;

    // Prepare a concise history for the summarizer
    final recentMessages = messages.sublist(messages.length >= 10 ? messages.length - 10 : 0);
    String historyText = '';
    for (var m in recentMessages) {
      final role = m.isUser ? 'User' : 'Assistant';
      historyText += '$role: ${m.content}\n\n';
    }

    final systemPrompt = '''
You are a background memory extraction process.
Analyze the following conversation and extract any long-term preferences, facts, or attributes about the "User". 
Focus on absolute facts (e.g., name, hobbies, distinct preferences, life constraints).
Do NOT summarize the conversation itself or the Assistant's actions.
If there are no new facts, return NONE.
Otherwise, return a JSON array of strings, where each string is a distinct memory fact.
CRITICAL: Output ONLY valid JSON, starting with [ and ending with ]. Do not include markdown codeblocks or any other text.
''';

    final baseUrl = storage.getApiBaseUrl();
    final apiPath = storage.getApiPath();
    final apiKey = await storage.getApiKey();
    if (apiKey == null || apiKey.isEmpty) return;
    final modelName = storage.getModelName();
    final apiFormat = storage.getApiFormat();

    final userPrompt = 'Conversation:\n$historyText';

    try {
      String responseText = '';

      if (apiFormat == 'anthropic') {
         responseText = await _runAnthropic(baseUrl, apiPath, apiKey, modelName, systemPrompt, userPrompt);
      } else if (apiFormat == 'openai') {
         responseText = await _runOpenAI(baseUrl, apiPath, apiKey, modelName, systemPrompt, userPrompt);
      } else if (apiFormat == 'google') {
         responseText = await _runGoogle(baseUrl, apiPath, apiKey, modelName, systemPrompt, userPrompt);
      }

      final text = responseText.trim();
      if (text == 'NONE' || text.isEmpty) return;

      // Try parsing JSON list
      dynamic decoded;
      try {
        final jsonStr = text.startsWith('```json') 
            ? text.replaceAll('```json', '').replaceAll('```', '').trim() 
            : text;
        decoded = jsonDecode(jsonStr);
      } catch (e) {
        print('Memory Extractor parse error: $e. Text was: $text');
        return;
      }

      if (decoded is List) {
        for (var item in decoded) {
          if (item is String) {
            final memory = Memory.create(item, characterId: activeChar.id);
            await storage.saveMemory(memory);
          }
        }
      }

    } catch (e) {
      print('Background Memory Extraction Failed: $e');
    }
  }

  static Future<String> _runAnthropic(String baseUrl, String apiPath, String apiKey, String modelName, String systemPrompt, String userPrompt) async {
    final fullUrl = '$baseUrl$apiPath';
    Map<String, String> headers = {'Content-Type': 'application/json'};
    
    if (baseUrl.contains('openrouter')) {
      headers['Authorization'] = 'Bearer $apiKey';
      headers['HTTP-Referer'] = 'com.example.claude_chat_app';
    } else {
      headers['x-api-key'] = apiKey;
      headers['anthropic-version'] = '2023-06-01';
    }

    final body = {
      'model': modelName,
      'max_tokens': 300,
      'system': systemPrompt,
      'messages': [{'role': 'user', 'content': userPrompt}],
      'temperature': 0.1,
    };

    final res = await http.post(Uri.parse(fullUrl), headers: headers, body: jsonEncode(body));
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final contentList = data['content'] as List;
      String text = '';
      for (var item in contentList) {
        if (item['type'] == 'text') text += item['text'];
      }
      return text;
    }
    return '';
  }

  static Future<String> _runOpenAI(String baseUrl, String apiPath, String apiKey, String modelName, String systemPrompt, String userPrompt) async {
    final fullUrl = '$baseUrl$apiPath';
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };

    final body = {
      'model': modelName,
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userPrompt}
      ],
      'temperature': 0.1,
    };

    final res = await http.post(Uri.parse(fullUrl), headers: headers, body: jsonEncode(body));
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      return data['choices']?[0]?['message']?['content'] ?? '';
    }
    return '';
  }

  static Future<String> _runGoogle(String baseUrl, String apiPath, String apiKey, String modelName, String systemPrompt, String userPrompt) async {
    final fullUrl = '$baseUrl$apiPath?key=$apiKey';
    final headers = {'Content-Type': 'application/json'};

    final body = {
      'contents': [
        {'role': 'user', 'parts': [{'text': userPrompt}]}
      ],
      'systemInstruction': {
        'parts': [{'text': systemPrompt}]
      },
      'generationConfig': {
        'temperature': 0.1,
      }
    };

    final res = await http.post(Uri.parse(fullUrl), headers: headers, body: jsonEncode(body));
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      return data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';
    }
    return '';
  }
}
