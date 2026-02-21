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
    
    // Load current session or create new one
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

  // Create new session
  void newSession() {
    _currentSession = _createNewSession();
    notifyListeners();
  }

  // Switch to session
  void switchToSession(String sessionId) {
    final session = _sessions.firstWhere(
      (s) => s.id == sessionId,
      orElse: () => _currentSession!,
    );
    _currentSession = session;
    _storage.saveCurrentSessionId(session.id);
    notifyListeners();
  }

  // Delete session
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

  // Rename session
  Future<void> renameSession(String sessionId, String newTitle) async {
    final index = _sessions.indexWhere((s) => s.id == sessionId);
    if (index != -1) {
      _sessions[index].title = newTitle;
      await _storage.saveSession(_sessions[index]);
      notifyListeners();
    }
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

    // We want to regenerate THIS assistant message.
    // So we need to find the User message before it.
    // And usually verify this IS an assistant message.
    
    // Simplification: Remove this message and everything after it.
    // Then trigger sendMessage with the content of the LAST message (which should be the User's prompt).
    
    // 1. Remove this message and subsequent messages
    _currentSession!.messages.removeRange(index, _currentSession!.messages.length);
    
    // 2. Get the last message (which should be the user's input)
    if (_currentSession!.messages.isEmpty) return; // Should not happen if flow is correct
    
    final lastMessage = _currentSession!.messages.last;
    if (!lastMessage.isUser) {
      // Something is wrong with the flow, or we are regenerating a user message (which shouldn't happen via this method)
      notifyListeners();
      return;
    }

    // 3. Resend
    // We don't need to add the user message again, sendMessage usually adds it.
    // But sendMessage takes text.
    // We need a version of sendMessage that just "runs" from current state or we extract text and call sendMessage.
    // BUT sendMessage adds a NEW user message. We don't want that.
    
    // Refactoring sendMessage to separate "add user message" and "call API".
    // Or, for now, just manually trigger the API call part.
    
    // Actually, distinct `sendMessage` (UI action) vs `_executeChatTurn` (logic).
    // Let's call a internal method to execute.
    
    await _executeChatTurn(lastMessage.content); 
  }
  
  // Edit User Message
  Future<void> editMessage(String messageId, String newContent) async {
    if (_currentSession == null) return;
    
    final index = _currentSession!.messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;
    
    // 1. Update content
    final oldMessage = _currentSession!.messages[index];
    _currentSession!.messages[index] = oldMessage.copyWith(content: newContent);

    // 2. Remove everything AFTER this message (invalidated history)
    if (index + 1 < _currentSession!.messages.length) {
      _currentSession!.messages.removeRange(index + 1, _currentSession!.messages.length);
    }
    
    // 3. Re-execute turn
    await _executeChatTurn(newContent);
  }

  // internal helper to run API loop (extracted from sendMessage)
  Future<void> _executeChatTurn(String lastUserText) async {
      _error = null;
      _isLoading = true;
      notifyListeners();

      try {
        final apiKey = await _storage.getApiKey();
        if (apiKey == null || apiKey.isEmpty) {
          _error = '請先在設置中輸入 API Key';
          notifyListeners();
          return;
        }

        // Get custom API settings
        final baseUrl = _storage.getApiBaseUrl();
        final apiPath = _storage.getApiPath();
        final modelName = _storage.getModelName();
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

        // Build context (previous messages)
        // NOTE: message list already contains the "triggering" user message at the end
        final contextLimit = _storage.getContextLimit();
        final allMessages = _currentSession!.messages.toList(); 
        // We need to send ALL messages up to the one we just added/edited?
        // Actually Anthropic API expects the full conversation history including the last user message.
        
        final limitedMessages = allMessages.length <= contextLimit 
            ? allMessages 
            : allMessages.sublist(allMessages.length - contextLimit);
        
        final conversationHistory = limitedMessages.map<Map<String, dynamic>>((m) {
          if (m.toolCalls != null) {
            return {
              'role': 'assistant',
              'content': [
                if (m.content.isNotEmpty) {'type': 'text', 'text': m.content},
                ...m.toolCalls!.map((t) => {
                  'type': 'tool_use',
                  'id': t['id'],
                  'name': t['name'],
                  'input': t['input'],
                }),
              ],
            };
          } else if (m.toolResults != null) {
            return {
              'role': 'user',
              'content': m.toolResults!.map((r) => {
                'type': 'tool_result',
                'tool_use_id': r['tool_use_id'],
                'content': r['content'],
              }).toList(),
            };
          } else {
            return {
              'role': m.isUser ? 'user' : 'assistant',
              'content': m.content, 
            };
          }
        }).toList();

        // Prepare System Prompt with Memories
        String systemPrompt = _storage.getSystemPrompt();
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

        final tools = [
          {
            'name': 'create_memory',
            'description': 'Create a new memory to store information about the user.',
            'input_schema': {
              'type': 'object',
              'properties': {
                'content': {
                  'type': 'string',
                  'description': 'The content of the memory to store.'
                }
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
                'id': {
                  'type': 'string',
                  'description': 'The ID of the memory to update.'
                },
                'content': {
                  'type': 'string',
                  'description': 'The new content of the memory.'
                }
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
                'id': {
                  'type': 'string',
                  'description': 'The ID of the memory to delete.'
                }
              },
              'required': ['id']
            }
          }
        ];

        bool keepGoing = true;
        String accumulatedThinking = ''; 

        while (keepGoing) {
          Map<String, dynamic> responseData;
          final isStreamCallback = _storage.getStreamResponse();

          if (isStreamCallback) {
            responseData = await _streamRequest(
              url: fullUrl,
              headers: headers,
              body: {
                'model': modelName,
                'max_tokens': 4096,
                'system': systemPrompt,
                'messages': conversationHistory,
                'tools': tools,
                'stream': true,
              },
              accumulatedThinking: accumulatedThinking,
            );
          } else {
            final response = await http.post(
              Uri.parse(fullUrl),
              headers: headers,
              body: jsonEncode({
                'model': modelName,
                'max_tokens': 4096,
                'system': systemPrompt,
                'messages': conversationHistory,
                'tools': tools,
              }),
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
            
            conversationHistory.add({
              'role': 'assistant',
              'content': contentList,
            });
            
            if (toolCalls.isNotEmpty) {
                // Execute Tools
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
                
            } else {
              keepGoing = false;
              
              if (!isStreamCallback) {
                 final assistantMessage = Message(
                  id: const Uuid().v4(),
                  content: textContent,
                  isUser: false,
                  timestamp: DateTime.now(),
                  thinking: accumulatedThinking.trim().isNotEmpty ? accumulatedThinking.trim() : null,
                );
                _currentSession!.messages.add(assistantMessage);
              } else {
                final lastMsg = _currentSession!.messages.last;
                final updatedMsg = lastMsg.copyWith(
                  thinking: accumulatedThinking.trim().isNotEmpty ? accumulatedThinking.trim() : null
                );
                _currentSession!.messages.last = updatedMsg;
              }

              _currentSession!.updatedAt = DateTime.now();
              await _storage.saveSession(_currentSession!);
              
              _sessions.remove(_currentSession);
              _sessions.insert(0, _currentSession!);
            }
          } else {
              throw Exception('Unexpected response format');
          }
        }
      } catch (e) {
        _error = '網絡錯誤: $e';
        // Only if we were in the middle of generating a NEW response do we potentially have a dangling user message?
        // But here we might be strictly in retry mode.
        // If we failed to generate response, the user message remains at the end without a response.
        // This is fine. User can retry.
      }

      _isLoading = false;
      notifyListeners();
  }

  Future<void> sendMessage(String text, {List<String> attachmentPaths = const []}) async {
    if ((text.trim().isEmpty && attachmentPaths.isEmpty) || _currentSession == null) return;
    
    // Add user message
    final userMessage = Message(
      id: const Uuid().v4(),
      content: text,
      isUser: true,
      timestamp: DateTime.now(),
      attachmentPaths: attachmentPaths,
    );
    _currentSession!.messages.add(userMessage);
    _currentSession!.updatedAt = DateTime.now();
    
    // Auto-title if first message
    if (_currentSession!.messages.length == 1) {
      _currentSession!.autoTitle();
    }
    
    await _executeChatTurn(text);
  }

  // Export current session to file
  Future<String?> exportToFile() async {
    if (_currentSession == null || _currentSession!.messages.isEmpty) return null;
    
    // Use FilePicker to save file
    // Note: file_picker 8.x saveFile returns String? (path)
    // IMPORTANT: 'saveFile' is not supported on Web, but fine for mobile/desktop usually if proper version.
    // However, on Android/iOS standard file_picker limits.
    // We are on Windows mostly? User said "save a file to my local".
    // We will try using file_picker's saveFile method.
    
    /* 
     ERROR CHECK: logic layer doesn't usually import UI packages like file_picker if we can avoid it, 
     but `storage_service` uses it? No, storage service likely uses path_provider.
     We need to import file_picker here or in UI. 
     Usually ChatService is Logic. It shouldn't open UI dialogs.
     The UI should call FilePicker, then pass path to ChatService (or ChatService returns content).
     Refactoring:
     1. UI calls exportToFile() -> returns String content.
     2. UI calls FilePicker.saveFile.
     3. UI writes content to file.
     
     Wait, existing `exportToFile` in storage_service calls `exportSessionToFile` which does `File(path).writeAsString`.
     Let's check `StorageService.exportSessionToFile`.
    */
    
    return await _storage.exportSessionToFile(_currentSession!);
  }
  
  // New helper to just get the export content string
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

  // Import session from file
  Future<bool> importFromFile(String filePath) async {
    final session = await _storage.importSessionFromFile(filePath);
    if (session != null) {
      // Generate new ID to avoid conflicts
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

  // Handle Streaming Request
  Future<Map<String, dynamic>> _streamRequest({
    required String url,
    required Map<String, String> headers,
    required Map<String, dynamic> body,
    required String accumulatedThinking,
  }) async {
    final request = http.Request('POST', Uri.parse(url));
    request.headers.addAll(headers);
    request.body = jsonEncode(body);

    final response = await http.Client().send(request);

    if (response.statusCode != 200) {
       final bodyBytes = await response.stream.toBytes();
       throw Exception('API Error: ${response.statusCode} ${utf8.decode(bodyBytes)}');
    }

    // Create a scaffold message for streaming UI
    final messageId = const Uuid().v4();
    var currentMessage = Message(
      id: messageId,
      content: '', // Start empty
      isUser: false,
      timestamp: DateTime.now(),
      thinking: accumulatedThinking.isNotEmpty ? accumulatedThinking : null, 
    );
    
    // Check if we already have a partial message for this turn (re-entrance not possible in single await, but good to know)
    // We add this message to the UI immediately
    _currentSession!.messages.add(currentMessage);
    notifyListeners();

    // Data accumulation for returning full JSON
    String fullContent = '';
    String currentThinking = '';
    
    // We need to reconstruct the content list for the return value
    // Structure: [{type: 'text', text: '...'}, {type: 'thinking', thinking: '...'}, {type: 'tool_use', ...}]
    // We will build this map as we go.
    
    List<Map<String, dynamic>> contentBlockList = [];
    Map<int, Map<String, dynamic>> activeBlocks = {}; // index -> block data

    final stream = response.stream.transform(utf8.decoder).transform(const LineSplitter());

    await for (final line in stream) {
      if (line.startsWith('data: ')) {
        final dataStr = line.substring(6);
        if (dataStr == '[DONE]') break;
        
        try {
          final data = jsonDecode(dataStr);
          final type = data['type'];

          if (type == 'content_block_start') {
            final index = data['index'];
            final contentBlock = data['content_block'];
            activeBlocks[index] = Map<String, dynamic>.from(contentBlock);
            activeBlocks[index]!['index'] = index; // track index
            
            // Initialize buffer
            if (activeBlocks[index]!['type'] == 'text') {
               activeBlocks[index]!['text'] ??= '';
            } else if (activeBlocks[index]!['type'] == 'thinking') {
               activeBlocks[index]!['thinking'] ??= '';
            } else if (activeBlocks[index]!['type'] == 'tool_use') {
               // tool_use usually comes with id and name in raw block
               activeBlocks[index]!['input'] ??= ''; // JSON accumulator
            }
             
          } else if (type == 'content_block_delta') {
            final index = data['index'];
            final delta = data['delta'];
            
            if (activeBlocks[index] != null) {
               final blockType = activeBlocks[index]!['type'];
               
               if (blockType == 'text' && delta['type'] == 'text_delta') {
                 final text = delta['text'];
                 activeBlocks[index]!['text'] += text;
                 fullContent += text;
                 
                 // Update UI
                 currentMessage = currentMessage.copyWith(content: fullContent);
                 _currentSession!.messages.last = currentMessage;
                 notifyListeners();
                 
               } else if (blockType == 'thinking' && delta['type'] == 'thinking_delta') {
                 final thinkingText = delta['thinking'];
                 activeBlocks[index]!['thinking'] += thinkingText;
                 currentThinking += thinkingText;
                 
                 // Update UI
                 final visibleThinking = accumulatedThinking + currentThinking;
                 currentMessage = currentMessage.copyWith(thinking: visibleThinking);
                 _currentSession!.messages.last = currentMessage;
                 notifyListeners();

               } else if (blockType == 'tool_use' && delta['type'] == 'input_json_delta') {
                 activeBlocks[index]!['input'] += delta['partial_json'];
               }
            }
            
          } else if (type == 'content_block_stop') {
             final index = data['index'];
             if (activeBlocks[index] != null) {
                // Finalize block
                final block = activeBlocks[index]!;
                
                if (block['type'] == 'tool_use') {
                  // Parse JSON input
                  try {
                    block['input'] = jsonDecode(block['input']);
                  } catch (e) {
                    print('Error parsing tool input JSON: $e');
                  }
                }
                
                // Add to list, maintaining order (though indices should be sequential)
                // We'll just sort by index at the end or assume sequential.
                contentBlockList.add(block);
             }
          }
        } catch (e) {
          print('SSE Parse Error: $e');
        }
      }
    }
    
    // Sort content blocks by index just in case
    contentBlockList.sort((a, b) => (a['index'] as int).compareTo(b['index'] as int));

    // Remove index from blocks
    final cleanContentBlockList = contentBlockList.map((block) {
      final cleanBlock = Map<String, dynamic>.from(block);
      cleanBlock.remove('index');
      return cleanBlock;
    }).toList();

    // Construct final response map compatible with non-stream
    return {
      'role': 'assistant',
      'content': cleanContentBlockList,
    };
  }
}
