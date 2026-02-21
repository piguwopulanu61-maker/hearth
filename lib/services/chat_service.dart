import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:mime/mime.dart';
import '../models/memory.dart';
import '../models/message.dart';
import '../models/session.dart';
import 'storage_service.dart';

class ChatService extends ChangeNotifier {
  final StorageService _storage;
  List<ChatSession> _sessions = [];
  ChatSession? _currentSession;
  bool _isLoading = false;
  bool _isRequestCancelled = false;
  String? _error;

  List<ChatSession> get sessions => List.unmodifiable(_sessions);
  ChatSession? get currentSession => _currentSession;
  List<Message> get messages => _currentSession?.messages ?? [];
  bool get isLoading => _isLoading;
  String? get error => _error;

  ChatService(this._storage) {
    _loadSessions();
  }

  void _loadSessions() {
    _sessions = _storage.loadAllSessions();
    
    final currentId = _storage.getCurrentSessionId();
    if (currentId != null) {
      _currentSession = _sessions.firstWhere(
        (s) => s.id == currentId,
        orElse: () => _createNewSession(),
      );
    } else if (_sessions.isEmpty) {
      _currentSession = _createNewSession();
    } else {
      _currentSession = _sessions.first;
    }
    
    notifyListeners();
  }

  ChatSession _createNewSession() {
    final session = ChatSession(title: '新對話');
    _sessions.insert(0, session);
    _storage.saveSession(session);
    _storage.saveCurrentSessionId(session.id);
    return session;
  }

  void newSession() {
    _currentSession = _createNewSession();
    // Inject character's first message if active
    final activeChar = _storage.getActiveCharacter();
    if (activeChar != null && activeChar.firstMessage.isNotEmpty) {
      _currentSession!.messages.add(Message(
        id: const Uuid().v4(),
        content: activeChar.firstMessage,
        isUser: false,
        timestamp: DateTime.now(),
      ));
      _currentSession!.autoTitle();
      _storage.saveSession(_currentSession!);
    }
    notifyListeners();
  }

  void switchToSession(String sessionId) {
    final session = _sessions.firstWhere(
      (s) => s.id == sessionId,
      orElse: () => _currentSession!,
    );
    _currentSession = session;
    _storage.saveCurrentSessionId(session.id);
    notifyListeners();
  }

  Future<void> deleteSession(String sessionId) async {
    _sessions.removeWhere((s) => s.id == sessionId);
    await _storage.deleteSession(sessionId);
    
    if (_currentSession?.id == sessionId) {
      if (_sessions.isEmpty) {
        _currentSession = _createNewSession();
      } else {
        _currentSession = _sessions.first;
        _storage.saveCurrentSessionId(_currentSession!.id);
      }
    }
    
    notifyListeners();
  }

  Future<void> renameSession(String sessionId, String newTitle) async {
    final index = _sessions.indexWhere((s) => s.id == sessionId);
    if (index != -1) {
      _sessions[index].title = newTitle;
      await _storage.saveSession(_sessions[index]);
      notifyListeners();
    }
  }

  void stopGenerating() {
    _isRequestCancelled = true;
    _isLoading = false;
    notifyListeners();
  }

  // --- Message Actions ---

  Future<void> deleteMessage(String messageId) async {
    if (_currentSession == null) return;
    
    _currentSession!.messages.removeWhere((m) => m.id == messageId);
    _currentSession!.updatedAt = DateTime.now();
    await _storage.saveSession(_currentSession!);
    notifyListeners();
  }

  Future<void> regenerateMessage(String messageId) async {
    if (_currentSession == null) return;

    final index = _currentSession!.messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    _currentSession!.messages.removeRange(index, _currentSession!.messages.length);
    
    if (_currentSession!.messages.isEmpty) return;
    
    final lastMessage = _currentSession!.messages.last;
    if (!lastMessage.isUser) {
      notifyListeners();
      return;
    }

    await _executeChatTurn(lastMessage.content); 
  }
  
  Future<void> editMessage(String messageId, String newContent) async {
    if (_currentSession == null) return;
    
    final index = _currentSession!.messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;
    
    final oldMessage = _currentSession!.messages[index];
    _currentSession!.messages[index] = oldMessage.copyWith(content: newContent);

    if (index + 1 < _currentSession!.messages.length) {
      _currentSession!.messages.removeRange(index + 1, _currentSession!.messages.length);
    }
    
    await _executeChatTurn(newContent);
  }

  // ═══════════════════════════════════════════
  // Main entry point - routes to format-specific handler
  // ═══════════════════════════════════════════
  Future<void> _executeChatTurn(String lastUserText) async {
    _error = null;
    _isLoading = true;
    _isRequestCancelled = false;
    notifyListeners();

    try {
      final apiKey = await _storage.getApiKey();
      if (apiKey == null || apiKey.isEmpty) {
        _error = '請先在設置中輸入 API Key';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final baseUrl = _storage.getApiBaseUrl();
      final apiPath = _storage.getApiPath();
      final modelName = _storage.getModelName();
      final apiFormat = _storage.getApiFormat();

      if (baseUrl.isEmpty || modelName.isEmpty) {
        _error = '請先在設置中填寫完整的 API 設置';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Build context
      final contextLimit = _storage.getContextLimit();
      final allMessages = _currentSession!.messages.toList();
      var limitedMessages = allMessages.length <= contextLimit
          ? allMessages.toList()
          : allMessages.sublist(allMessages.length - contextLimit).toList();

      // Author's Note — inject hidden system message at configured depth
      final authorsNote = _storage.getAuthorsNote();
      if (_storage.getAuthorsNoteEnabled() && authorsNote.isNotEmpty) {
        final depth = _storage.getAuthorsNoteDepth();
        final insertIndex = (limitedMessages.length - depth).clamp(0, limitedMessages.length);
        limitedMessages.insert(insertIndex, Message(
          id: 'authors_note',
          content: "[Author's Note: $authorsNote]",
          isUser: false,
          timestamp: DateTime.now(),
        ));
      }

      // System Prompt — active character overrides default
      String systemPrompt = _storage.getSystemPrompt();
      final activeChar = _storage.getActiveCharacter();
      if (activeChar != null && activeChar.systemPrompt.isNotEmpty) {
        systemPrompt = activeChar.systemPrompt;
      }

      // Route to format-specific handler
      if (apiFormat == 'openai') {
        await _executeOpenAI(baseUrl, apiPath, apiKey, modelName, systemPrompt, limitedMessages);
      } else if (apiFormat == 'google') {
        await _executeGoogle(baseUrl, apiPath, apiKey, modelName, systemPrompt, limitedMessages);
      } else {
        // Anthropic (default) - add memory context only if memory is enabled
        final memoryEnabled = _storage.getMemoryEnabled();
        if (memoryEnabled) {
          final memories = _storage.loadAllMemories();
          if (memories.isNotEmpty) {
            systemPrompt += '\n\n<memories>\n';
            for (var m in memories) {
              systemPrompt += 'Memory ID: ${m.id}\nContent: ${m.content}\nCreated: ${m.createdAt}\n---\n';
            }
            systemPrompt += '</memories>';
          }
          systemPrompt += '\n\nYou have access to a set of tools to manage a "Memory Bank" for the user. '
              'Since you are stateless, use these tools to persist important information about the user '
              '(nickname, hobbies, preferences, plans, etc.). '
              'These memories will be provided in the <memories> context in future conversations. '
              'Rules:\n'
              '1. Consolidate similar memories to avoid duplicates.\n'
              '2. Use absolute dates when recording time-sensitive info.\n'
              '3. Actively update or delete outdated memories.\n';
        }

        await _executeAnthropic(baseUrl, apiPath, apiKey, modelName, systemPrompt, limitedMessages, memoryEnabled);
      }
    } catch (e) {
      _error = '網絡錯誤: $e';
      print('ChatService error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  // ═══════════════════════════════════════════
  // OpenAI Format
  // ═══════════════════════════════════════════
  Future<void> _executeOpenAI(String baseUrl, String apiPath, String apiKey, String modelName, String systemPrompt, List<Message> limitedMessages) async {
    final fullUrl = '$baseUrl$apiPath';
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };

    // Build OpenAI-format messages
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
    ];

    for (var m in limitedMessages) {
      if (m.isUser) {
        if (m.attachmentPaths.isNotEmpty) {
          final content = <Map<String, dynamic>>[
            {'type': 'text', 'text': m.content},
          ];
          for (var path in m.attachmentPaths) {
            try {
              final file = File(path);
              if (file.existsSync()) {
                final bytes = file.readAsBytesSync();
                final base64Image = base64Encode(bytes);
                final mimeType = lookupMimeType(path) ?? 'image/jpeg';
                content.add({
                  'type': 'image_url',
                  'image_url': {'url': 'data:$mimeType;base64,$base64Image'},
                });
              }
            } catch (e) {
              print('Error loading attachment: $e');
            }
          }
          messages.add({'role': 'user', 'content': content});
        } else {
          messages.add({'role': 'user', 'content': m.content});
        }
      } else {
        messages.add({'role': 'assistant', 'content': m.content});
      }
    }

    final isStream = _storage.getStreamResponse();

    if (isStream) {
      final request = http.Request('POST', Uri.parse(fullUrl));
      request.headers.addAll(headers);
      final streamBody = <String, dynamic>{
        'model': modelName,
        'messages': messages,
        'stream': true,
        'temperature': _storage.getTemperature(),
        'max_tokens': _storage.getMaxTokens(),
      };
      final topP = _storage.getTopP();
      if (topP < 0.99) streamBody['top_p'] = topP;
      final freqP = _storage.getFrequencyPenalty();
      if (freqP != 0.0) streamBody['frequency_penalty'] = freqP;
      final presP = _storage.getPresencePenalty();
      if (presP != 0.0) streamBody['presence_penalty'] = presP;
      request.body = jsonEncode(streamBody);

      final response = await http.Client().send(request);
      if (response.statusCode != 200) {
        final bodyBytes = await response.stream.toBytes();
        throw Exception('API Error: ${response.statusCode} ${utf8.decode(bodyBytes)}');
      }

      final messageId = const Uuid().v4();
      _currentSession!.messages.add(Message(
        id: messageId, content: '', isUser: false, timestamp: DateTime.now(),
      ));
      final msgIndex = _currentSession!.messages.length - 1;
      notifyListeners();

      String accumulated = '';
      final stream = response.stream.transform(utf8.decoder).transform(const LineSplitter());

      await for (final line in stream) {
        if (_isRequestCancelled) break;
        if (line.startsWith('data: ')) {
          final dataStr = line.substring(6);
          if (dataStr == '[DONE]') break;
          try {
            final data = jsonDecode(dataStr);
            final delta = data['choices']?[0]?['delta'];
            if (delta != null && delta['content'] != null) {
              accumulated += delta['content'];
              _currentSession!.messages[msgIndex] = _currentSession!.messages[msgIndex].copyWith(content: accumulated);
              notifyListeners();
            }
          } catch (e) {
            print('SSE Parse Error: $e');
          }
        }
      }

      await _finalizeSession();
    } else {
      final postBody = <String, dynamic>{
        'model': modelName,
        'messages': messages,
        'temperature': _storage.getTemperature(),
        'max_tokens': _storage.getMaxTokens(),
      };
      final topP2 = _storage.getTopP();
      if (topP2 < 0.99) postBody['top_p'] = topP2;
      final freqP2 = _storage.getFrequencyPenalty();
      if (freqP2 != 0.0) postBody['frequency_penalty'] = freqP2;
      final presP2 = _storage.getPresencePenalty();
      if (presP2 != 0.0) postBody['presence_penalty'] = presP2;

      final response = await http.post(
        Uri.parse(fullUrl),
        headers: headers,
        body: jsonEncode(postBody),
      );

      if (response.statusCode != 200) {
        final errorData = jsonDecode(response.body);
        throw Exception('API 錯誤: ${errorData['error']?['message'] ?? response.statusCode}');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final content = data['choices']?[0]?['message']?['content'] ?? '';

      _currentSession!.messages.add(Message(
        id: const Uuid().v4(), content: content, isUser: false, timestamp: DateTime.now(),
      ));
      await _finalizeSession();
    }
  }

  // ═══════════════════════════════════════════
  // Google Gemini Format
  // ═══════════════════════════════════════════
  Future<void> _executeGoogle(String baseUrl, String apiPath, String apiKey, String modelName, String systemPrompt, List<Message> limitedMessages) async {
    // Google uses ?key= in the URL
    final fullUrl = '$baseUrl$apiPath?key=$apiKey';
    final headers = {'Content-Type': 'application/json'};

    // Build Google-format contents
    final contents = <Map<String, dynamic>>[];

    for (var m in limitedMessages) {
      final role = m.isUser ? 'user' : 'model';

      if (m.isUser && m.attachmentPaths.isNotEmpty) {
        final parts = <Map<String, dynamic>>[{'text': m.content}];
        for (var path in m.attachmentPaths) {
          try {
            final file = File(path);
            if (file.existsSync()) {
              final bytes = file.readAsBytesSync();
              final base64Image = base64Encode(bytes);
              final mimeType = lookupMimeType(path) ?? 'image/jpeg';
              parts.add({
                'inline_data': {'mime_type': mimeType, 'data': base64Image},
              });
            }
          } catch (e) {
            print('Error loading attachment: $e');
          }
        }
        contents.add({'role': role, 'parts': parts});
      } else {
        contents.add({
          'role': role,
          'parts': [{'text': m.content}],
        });
      }
    }

    final requestBody = {
      'contents': contents,
      'systemInstruction': {
        'parts': [{'text': systemPrompt}],
      },
      'generationConfig': {
        'temperature': _storage.getTemperature(),
        'topP': _storage.getTopP(),
        'topK': _storage.getTopK(),
        'maxOutputTokens': _storage.getMaxTokens(),
      },
    };

    final isStream = _storage.getStreamResponse();

    if (isStream) {
      // Streaming: use streamGenerateContent
      final streamUrl = fullUrl.replaceFirst(':generateContent', ':streamGenerateContent');
      final request = http.Request('POST', Uri.parse(streamUrl));
      request.headers.addAll(headers);
      request.body = jsonEncode(requestBody);

      final response = await http.Client().send(request);
      if (response.statusCode != 200) {
        final bodyBytes = await response.stream.toBytes();
        throw Exception('API Error: ${response.statusCode} ${utf8.decode(bodyBytes)}');
      }

      final messageId = const Uuid().v4();
      _currentSession!.messages.add(Message(
        id: messageId, content: '', isUser: false, timestamp: DateTime.now(),
      ));
      final msgIndex = _currentSession!.messages.length - 1;
      notifyListeners();

      String accumulated = '';
      String buffer = '';
      final stream = response.stream.transform(utf8.decoder);

      await for (final chunk in stream) {
        if (_isRequestCancelled) break;
        buffer += chunk;

        // Google streams as JSON array: [{...}, {...}, ...]
        while (true) {
          buffer = buffer.trimLeft();
          if (buffer.startsWith('[')) buffer = buffer.substring(1).trimLeft();
          if (buffer.startsWith(',')) buffer = buffer.substring(1).trimLeft();
          if (buffer.isEmpty || buffer == ']') break;

          // Find complete JSON object
          int braceCount = 0;
          int endIdx = -1;
          for (int i = 0; i < buffer.length; i++) {
            if (buffer[i] == '{') braceCount++;
            if (buffer[i] == '}') braceCount--;
            if (braceCount == 0 && i > 0) {
              endIdx = i;
              break;
            }
          }

          if (endIdx == -1) break;

          final jsonStr = buffer.substring(0, endIdx + 1);
          buffer = buffer.substring(endIdx + 1);

          try {
            final data = jsonDecode(jsonStr);
            final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';
            if (text.isNotEmpty) {
              accumulated += text;
              _currentSession!.messages[msgIndex] = _currentSession!.messages[msgIndex].copyWith(content: accumulated);
              notifyListeners();
            }
          } catch (e) {
            print('Google stream parse error: $e');
          }
        }
      }

      await _finalizeSession();
    } else {
      final response = await http.post(
        Uri.parse(fullUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      if (response.statusCode != 200) {
        final errorData = jsonDecode(response.body);
        throw Exception('API 錯誤: ${errorData['error']?['message'] ?? response.statusCode}');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final content = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';

      _currentSession!.messages.add(Message(
        id: const Uuid().v4(), content: content, isUser: false, timestamp: DateTime.now(),
      ));
      await _finalizeSession();
    }
  }

  // ═══════════════════════════════════════════
  // Anthropic Format (with memory tools)
  // ═══════════════════════════════════════════
  Future<void> _executeAnthropic(String baseUrl, String apiPath, String apiKey, String modelName, String systemPrompt, List<Message> limitedMessages, bool memoryEnabled) async {
    final fullUrl = '$baseUrl$apiPath';

    // Prepare headers
    Map<String, String> headers = {
      'Content-Type': 'application/json',
    };

    if (baseUrl.contains('openrouter')) {
      headers['Authorization'] = 'Bearer $apiKey';
      headers['HTTP-Referer'] = 'com.example.claude_chat_app';
    } else {
      headers['x-api-key'] = apiKey;
      headers['anthropic-version'] = '2023-06-01';
    }

    // Build Anthropic-format conversation history
    final conversationHistory = limitedMessages.map<List<Map<String, dynamic>>>((m) {
      String timestampPrefix = '[${m.formattedTimestamp}] ';
      if (m.isUser) {
        timestampPrefix = '【当前时间：${m.formattedTimestamp}，此信息仅供AI参考】\n\n';
      }

      if (m.isUser) {
        if (m.attachmentPaths.isNotEmpty) {
          final content = <Map<String, dynamic>>[
            {'type': 'text', 'text': '$timestampPrefix${m.content}'}
          ];
          for (var path in m.attachmentPaths) {
            try {
              final file = File(path);
              print('Attachment path: $path, exists: ${file.existsSync()}');
              if (file.existsSync()) {
                final bytes = file.readAsBytesSync();
                final base64Image = base64Encode(bytes);
                final mimeType = lookupMimeType(path) ?? 'image/jpeg';
                print('Image loaded: ${bytes.length} bytes, mime: $mimeType, b64 length: ${base64Image.length}');
                content.add({
                  'type': 'image',
                  'source': {
                    'type': 'base64',
                    'media_type': mimeType,
                    'data': base64Image,
                  }
                });
              } else {
                print('Attachment file does not exist: $path');
              }
            } catch (e) {
              print('Error loading attachment for API: $e');
            }
          }
          print('User message content blocks: ${content.length}');
          return [{'role': 'user', 'content': content}];
        }

        return [{'role': 'user', 'content': '$timestampPrefix${m.content}'}];
      } else {
        // Assistant messages - skip tool_use and tool_results for reconstruction
        // to avoid consecutive user messages (tool_results + next user message)
        final List<Map<String, dynamic>> blocks = [];

        final List<Map<String, dynamic>> assistantContent = [];
        if (m.thinking != null) {
          // Note: thinking blocks without signature can't be sent back to Anthropic
          // We skip them in conversation history to avoid API errors
        }
        // Skip toolCalls in reconstruction - already processed
        if (m.content.isNotEmpty) {
          assistantContent.add({'type': 'text', 'text': m.content});
        }

        blocks.add({
          'role': 'assistant',
          'content': assistantContent.isNotEmpty ? assistantContent : [{'type': 'text', 'text': ' '}],
        });

        // Skip toolResults - already processed, would cause consecutive user messages

        return blocks;
      }
    }).expand((list) => list).toList();

    // Memory tools
    final tools = [
      {
        'name': 'create_memory',
        'description': 'Create a new memory to store information about the user.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'content': {'type': 'string', 'description': 'The content of the memory to store.'}
          },
          'required': ['content']
        }
      },
      {
        'name': 'update_memory',
        'description': 'Update an existing memory by its ID.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string', 'description': 'The ID of the memory to update.'},
            'content': {'type': 'string', 'description': 'The new content of the memory.'}
          },
          'required': ['id', 'content']
        }
      },
      {
        'name': 'delete_memory',
        'description': 'Delete a memory by its ID.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string', 'description': 'The ID of the memory to delete.'}
          },
          'required': ['id']
        }
      }
    ];

    bool keepGoing = true;
    String accumulatedThinking = '';
    String accumulatedText = '';
    String? assistantMessageId;
    List<Map<String, dynamic>> allAssistantToolCalls = [];
    List<Map<String, dynamic>> allAssistantToolResults = [];

    while (keepGoing) {
      if (_isRequestCancelled) break;
      Map<String, dynamic> responseData;
      final isStreamCallback = _storage.getStreamResponse();

      if (isStreamCallback) {
        final body = <String, dynamic>{
          'model': modelName,
          'max_tokens': _storage.getMaxTokens(),
          'system': systemPrompt,
          'messages': conversationHistory,
          'stream': true,
          'temperature': _storage.getTemperature(),
          'top_p': _storage.getTopP(),
        };
        if (memoryEnabled) body['tools'] = tools;
        responseData = await _streamRequest(
          url: fullUrl,
          headers: headers,
          body: body,
          accumulatedThinking: accumulatedThinking,
          accumulatedText: accumulatedText,
          existingMessageId: assistantMessageId,
        );
        assistantMessageId = responseData['message_id'];
      } else {
        final body = <String, dynamic>{
          'model': modelName,
          'max_tokens': _storage.getMaxTokens(),
          'system': systemPrompt,
          'messages': conversationHistory,
          'temperature': _storage.getTemperature(),
          'top_p': _storage.getTopP(),
        };
        if (memoryEnabled) body['tools'] = tools;
        final response = await http.post(
          Uri.parse(fullUrl),
          headers: headers,
          body: jsonEncode(body),
        );

        if (response.statusCode != 200) {
          final errorData = jsonDecode(response.body);
          throw Exception('API 錯誤: ${errorData['error']?['message'] ?? response.statusCode}');
        }
        responseData = jsonDecode(utf8.decode(response.bodyBytes));
      }

      if (responseData['content'] != null) {
        final contentList = responseData['content'] as List;
        String textContent = '';
        List<Map<String, dynamic>> toolCalls = [];

        for (var item in contentList) {
          if (item['type'] == 'text') {
            textContent += item['text'];
          } else if (item['type'] == 'thinking') {
            accumulatedThinking += '${item['thinking']}\n\n';
          } else if (item['type'] == 'tool_use') {
            toolCalls.add({
              'id': item['id'],
              'name': item['name'],
              'input': item['input'],
            });
          }
        }

        if (toolCalls.isNotEmpty) {
          allAssistantToolCalls.addAll(toolCalls);
        }

        accumulatedText += textContent;

        conversationHistory.add({
          'role': 'assistant',
          'content': contentList,
        });

        if (toolCalls.isNotEmpty) {
          List<Map<String, dynamic>> toolResults = [];
          for (var call in toolCalls) {
            String result = '';
            try {
              if (call['name'] == 'create_memory') {
                final content = call['input']['content'];
                final memory = Memory.create(content);
                await _storage.saveMemory(memory);
                result = 'Memory created with ID: ${memory.id}';
              } else if (call['name'] == 'update_memory') {
                final id = call['input']['id'];
                final content = call['input']['content'];
                final memories = _storage.loadAllMemories();
                final exists = memories.any((m) => m.id == id);
                if (exists) {
                  final m = memories.firstWhere((m) => m.id == id);
                  m.content = content;
                  m.updatedAt = DateTime.now();
                  await _storage.saveMemory(m);
                  result = 'Memory updated.';
                } else {
                  result = 'Error: Memory ID not found.';
                }
              } else if (call['name'] == 'delete_memory') {
                final id = call['input']['id'];
                await _storage.deleteMemory(id);
                result = 'Memory deleted.';
              } else {
                result = 'Error: Unknown tool.';
              }
            } catch (e) {
              result = 'Error executing tool: $e';
            }

            toolResults.add({
              'type': 'tool_result',
              'tool_use_id': call['id'],
              'content': result,
            });
          }

          conversationHistory.add({
            'role': 'user',
            'content': toolResults,
          });

          allAssistantToolResults.addAll(toolResults);
        } else {
          keepGoing = false;

          if (!isStreamCallback) {
            if (assistantMessageId == null) {
              assistantMessageId = const Uuid().v4();
              final assistantMessage = Message(
                id: assistantMessageId!,
                content: accumulatedText,
                isUser: false,
                timestamp: DateTime.now(),
                thinking: accumulatedThinking.trim().isNotEmpty ? accumulatedThinking.trim() : null,
                toolCalls: allAssistantToolCalls.isNotEmpty ? allAssistantToolCalls : null,
                toolResults: allAssistantToolResults.isNotEmpty ? allAssistantToolResults : null,
              );
              _currentSession!.messages.add(assistantMessage);
            } else {
              final index = _currentSession!.messages.indexWhere((m) => m.id == assistantMessageId);
              if (index != -1) {
                _currentSession!.messages[index] = _currentSession!.messages[index].copyWith(
                  content: accumulatedText,
                  thinking: accumulatedThinking.trim().isNotEmpty ? accumulatedThinking.trim() : null,
                  toolCalls: allAssistantToolCalls.isNotEmpty ? allAssistantToolCalls : null,
                  toolResults: allAssistantToolResults.isNotEmpty ? allAssistantToolResults : null,
                );
              }
            }
          } else {
            final index = _currentSession!.messages.indexWhere((m) => m.id == assistantMessageId);
            if (index != -1) {
              _currentSession!.messages[index] = _currentSession!.messages[index].copyWith(
                thinking: accumulatedThinking.trim().isNotEmpty ? accumulatedThinking.trim() : null,
                toolCalls: allAssistantToolCalls.isNotEmpty ? allAssistantToolCalls : null,
                toolResults: allAssistantToolResults.isNotEmpty ? allAssistantToolResults : null,
              );
            }
          }

          await _finalizeSession();
        }
      } else {
        throw Exception('Unexpected response format');
      }
    }
  }

  // ═══════════════════════════════════════════
  // Shared helpers
  // ═══════════════════════════════════════════
  Future<void> _finalizeSession() async {
    _currentSession!.updatedAt = DateTime.now();
    await _storage.saveSession(_currentSession!);
    _sessions.remove(_currentSession);
    _sessions.insert(0, _currentSession!);
  }

  Future<void> sendMessage(String text, {List<String> attachmentPaths = const []}) async {
    if ((text.trim().isEmpty && attachmentPaths.isEmpty) || _currentSession == null) return;
    
    final userMessage = Message(
      id: const Uuid().v4(),
      content: text,
      isUser: true,
      timestamp: DateTime.now(),
      attachmentPaths: attachmentPaths,
    );
    _currentSession!.messages.add(userMessage);
    _currentSession!.updatedAt = DateTime.now();
    
    if (_currentSession!.messages.length == 1) {
      _currentSession!.autoTitle();
    }
    
    await _executeChatTurn(text);
  }

  Future<String?> exportToFile() async {
    if (_currentSession == null || _currentSession!.messages.isEmpty) return null;
    return await _storage.exportSessionToFile(_currentSession!);
  }

  String getSessionExportContent() {
    if (_currentSession == null) return '';
    final buffer = StringBuffer();
    buffer.writeln('Chat Export: ${_currentSession!.title}');
    buffer.writeln('Date: ${_currentSession!.createdAt}');
    buffer.writeln('-' * 20);
    for (final msg in _currentSession!.messages) {
      final role = msg.isUser ? 'User' : 'Associate';
      buffer.writeln('[$role] (${msg.timestamp})');
      buffer.writeln(msg.content);
      if (msg.thinking != null) {
        buffer.writeln('[Thinking]: ${msg.thinking}');
      }
      buffer.writeln('-' * 20);
    }
    return buffer.toString();
  }

  Future<bool> importFromFile(String filePath) async {
    final session = await _storage.importSessionFromFile(filePath);
    if (session != null) {
      final newSession = ChatSession(
        title: session.title,
        messages: session.messages,
      );
      _sessions.insert(0, newSession);
      await _storage.saveSession(newSession);
      _currentSession = newSession;
      await _storage.saveCurrentSessionId(newSession.id);
      notifyListeners();
      return true;
    }
    return false;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ═══════════════════════════════════════════
  // Anthropic Streaming (SSE)
  // ═══════════════════════════════════════════
  Future<Map<String, dynamic>> _streamRequest({
    required String url,
    required Map<String, String> headers,
    required Map<String, dynamic> body,
    required String accumulatedThinking,
    required String accumulatedText,
    String? existingMessageId,
  }) async {
    final request = http.Request('POST', Uri.parse(url));
    request.headers.addAll(headers);
    request.body = jsonEncode(body);

    final response = await http.Client().send(request);

    if (response.statusCode != 200) {
      final bodyBytes = await response.stream.toBytes();
      throw Exception('API Error: ${response.statusCode} ${utf8.decode(bodyBytes)}');
    }

    final messageId = existingMessageId ?? const Uuid().v4();
    var currentMessageIndex = _currentSession!.messages.indexWhere((m) => m.id == messageId);

    if (currentMessageIndex == -1) {
      final newMessage = Message(
        id: messageId,
        content: accumulatedText,
        isUser: false,
        timestamp: DateTime.now(),
        thinking: accumulatedThinking.isNotEmpty ? accumulatedThinking : null,
      );
      _currentSession!.messages.add(newMessage);
      currentMessageIndex = _currentSession!.messages.length - 1;
    }

    var currentMessage = _currentSession!.messages[currentMessageIndex];
    notifyListeners();

    String turnContent = '';
    String turnThinking = '';

    List<Map<String, dynamic>> contentBlockList = [];
    Map<int, Map<String, dynamic>> activeBlocks = {};

    final stream = response.stream.transform(utf8.decoder).transform(const LineSplitter());

    await for (final line in stream) {
      if (_isRequestCancelled) break;
      if (line.startsWith('data: ')) {
        final dataStr = line.substring(6);
        if (dataStr == '[DONE]') break;

        try {
          final data = jsonDecode(dataStr);
          final type = data['type'];

          // Handle Anthropic stream errors (returned inside 200 response)
          if (type == 'error') {
            final errorMsg = data['error']?['message'] ?? data['error']?.toString() ?? 'Unknown stream error';
            print('Anthropic stream error: $errorMsg');
            throw Exception('API 串流錯誤: $errorMsg');
          }

          if (type == 'content_block_start') {
            final index = data['index'];
            final contentBlock = data['content_block'];
            activeBlocks[index] = Map<String, dynamic>.from(contentBlock);
            activeBlocks[index]!['index'] = index;

            if (activeBlocks[index]!['type'] == 'text') {
              activeBlocks[index]!['text'] ??= '';
            } else if (activeBlocks[index]!['type'] == 'thinking') {
              activeBlocks[index]!['thinking'] ??= '';
            } else if (activeBlocks[index]!['type'] == 'tool_use') {
              // Force to empty string — Anthropic sends input:{} (Map) but we
              // need a string for accumulating input_json_delta partial_json chunks
              activeBlocks[index]!['input'] = '';
            }

          } else if (type == 'content_block_delta') {
            final index = data['index'];
            final delta = data['delta'];

            if (activeBlocks[index] != null) {
              final blockType = activeBlocks[index]!['type'];

              if (blockType == 'text' && delta['type'] == 'text_delta') {
                final text = delta['text'];
                activeBlocks[index]!['text'] += text;
                turnContent += text;

                currentMessage = currentMessage.copyWith(content: accumulatedText + turnContent);
                _currentSession!.messages[currentMessageIndex] = currentMessage;
                notifyListeners();

              } else if (blockType == 'thinking' && delta['type'] == 'thinking_delta') {
                final thinkingText = delta['thinking'];
                activeBlocks[index]!['thinking'] += thinkingText;
                turnThinking += thinkingText;

                final visibleThinking = accumulatedThinking + turnThinking;
                currentMessage = currentMessage.copyWith(thinking: visibleThinking);
                _currentSession!.messages[currentMessageIndex] = currentMessage;
                notifyListeners();

              } else if (blockType == 'tool_use' && delta['type'] == 'input_json_delta') {
                activeBlocks[index]!['input'] += delta['partial_json'];
              }
            }

          } else if (type == 'content_block_stop') {
            final index = data['index'];
            if (activeBlocks[index] != null) {
              final block = activeBlocks[index]!;

              if (block['type'] == 'tool_use') {
                try {
                  block['input'] = jsonDecode(block['input']);
                } catch (e) {
                  print('Error parsing tool input JSON: $e');
                }
              }

              contentBlockList.add(block);

              if (block['type'] == 'tool_use') {
                final currentToolCalls = contentBlockList
                    .where((b) => b['type'] == 'tool_use')
                    .map((b) => {
                          'id': b['id'],
                          'name': b['name'],
                          'input': b['input'],
                        })
                    .toList();

                currentMessage = currentMessage.copyWith(toolCalls: currentToolCalls);
                _currentSession!.messages[currentMessageIndex] = currentMessage;
                notifyListeners();
              }
            }
          } else if (type == 'message_start' || type == 'message_delta' || type == 'message_stop' || type == 'ping') {
            // Known event types, no action needed
          } else {
            print('Unknown SSE event type: $type, data: $dataStr');
          }
        } catch (e) {
          if (e.toString().contains('API 串流錯誤')) rethrow;
          print('SSE Parse Error: $e');
        }
      }
    }

    contentBlockList.sort((a, b) => (a['index'] as int).compareTo(b['index'] as int));

    final cleanContentBlockList = contentBlockList.map((block) {
      final cleanBlock = Map<String, dynamic>.from(block);
      cleanBlock.remove('index');
      return cleanBlock;
    }).toList();

    return {
      'role': 'assistant',
      'content': cleanContentBlockList,
      'message_id': messageId,
    };
  }
}
