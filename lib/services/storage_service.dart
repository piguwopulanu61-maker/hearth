import 'dart:convert';
import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import '../models/message.dart';
import '../models/session.dart';
import '../models/memory.dart';
import '../models/api_profile.dart';
import '../models/character_card.dart';

import '../models/prompt_preset.dart';
import '../models/world_book_entry.dart';

class StorageService {
  late Box<String> _sessionsBox;
  late Box<String> _settingsBox;
  late Box<String> _memoriesBox;
  late Box<String> _profilesBox;
  late Box<String> _charactersBox;
  late Box<String> _presetsBox;
  late Box<String> _worldBookBox;
  final _secureStorage = const FlutterSecureStorage();

  Future<void> init() async {
    _sessionsBox = await Hive.openBox<String>('sessions');
    _settingsBox = await Hive.openBox<String>('settings');
    _memoriesBox = await Hive.openBox<String>('memories');
    _profilesBox = await Hive.openBox<String>('api_profiles');
    _charactersBox = await Hive.openBox<String>('character_cards');
    _presetsBox = await Hive.openBox<String>('prompt_presets');
    _worldBookBox = await Hive.openBox<String>('world_book_entries');
    _memoriesBox = await Hive.openBox<String>('memories');
    _profilesBox = await Hive.openBox<String>('api_profiles');
    _charactersBox = await Hive.openBox<String>('character_cards');
    _presetsBox = await Hive.openBox<String>('prompt_presets');
  }

  // API Key management (secure storage)
  Future<void> saveApiKey(String apiKey) async {
    await _secureStorage.write(key: 'claude_api_key', value: apiKey);
  }

  Future<String?> getApiKey() async {
    return await _secureStorage.read(key: 'claude_api_key');
  }

  // API Base URL management
  Future<void> saveApiBaseUrl(String url) async {
    await _settingsBox.put('api_base_url', url);
  }

  String getApiBaseUrl() {
    return _settingsBox.get('api_base_url', defaultValue: '')!;
  }

  // API Path management
  Future<void> saveApiPath(String path) async {
    await _settingsBox.put('api_path', path);
  }

  String getApiPath() {
    return _settingsBox.get('api_path', defaultValue: '')!;
  }

  // Model name management
  Future<void> saveModelName(String model) async {
    await _settingsBox.put('model_name', model);
  }

  String getModelName() {
    return _settingsBox.get('model_name', defaultValue: '')!;
  }

  // API Format management (anthropic, openai, google)
  Future<void> saveApiFormat(String format) async {
    await _settingsBox.put('api_format', format);
  }

  String getApiFormat() {
    return _settingsBox.get('api_format', defaultValue: 'anthropic')!;
  }

  // Context message limit management
  Future<void> saveContextLimit(int limit) async {
    await _settingsBox.put('context_limit', limit.toString());
  }

  int getContextLimit() {
    final value = _settingsBox.get('context_limit', defaultValue: '20');
    return int.tryParse(value!) ?? 20;
  }

  // Theme methods removed


  // Background image management
  Future<void> saveBackgroundPath(String? path) async {
    if (path == null) {
      await _settingsBox.delete('background_path');
    } else {
      await _settingsBox.put('background_path', path);
    }
  }

  String? getBackgroundPath() {
    return _settingsBox.get('background_path');
  }

  // Avatar management
  Future<void> saveUserAvatar(String? path) async {
    if (path == null) {
      await _settingsBox.delete('user_avatar');
    } else {
      await _settingsBox.put('user_avatar', path);
    }
  }

  String? getUserAvatar() {
    return _settingsBox.get('user_avatar');
  }

  Future<void> saveClaudeAvatar(String? path) async {
    if (path == null) {
      await _settingsBox.delete('claude_avatar');
    } else {
      await _settingsBox.put('claude_avatar', path);
    }
  }

  String? getClaudeAvatar() {
    return _settingsBox.get('claude_avatar');
  }

  // System prompt management
  Future<void> saveSystemPrompt(String prompt) async {
    await _settingsBox.put('system_prompt', prompt);
  }

  String getSystemPrompt() {
    return _settingsBox.get('system_prompt', defaultValue: 
      'You are Claude, a helpful AI assistant created by Anthropic. '
      'Be helpful, harmless, and honest.')!;
  }

  // Stream Response setting
  Future<void> saveStreamResponse(bool enabled) async {
    await _settingsBox.put('stream_response', enabled.toString());
  }

  // AI Bubble styling
  Future<void> saveAiBubbleLikeUser(bool enabled) async {
    await _settingsBox.put('ai_bubble_like_user', enabled.toString());
  }

  bool getAiBubbleLikeUser() {
    final value = _settingsBox.get('ai_bubble_like_user', defaultValue: 'false');
    return value == 'true';
  }

  bool getStreamResponse() {
    final value = _settingsBox.get('stream_response', defaultValue: 'false');
    return value == 'true';
  }

  // User profile visibility management
  Future<void> saveHideUserProfile(bool hide) async {
    await _settingsBox.put('hide_user_profile', hide.toString());
  }

  bool getHideUserProfile() {
    final value = _settingsBox.get('hide_user_profile', defaultValue: 'false');
    return value == 'true';
  }

  // Memory Status visibility management
  Future<void> saveShowMemoryStatus(bool show) async {
    await _settingsBox.put('show_memory_status', show.toString());
  }

  bool getShowMemoryStatus() {
    final value = _settingsBox.get('show_memory_status', defaultValue: 'true');
    return value == 'true';
  }

  Future<void> saveUserMessageRightAlign(bool right) async {
    await _settingsBox.put('user_message_right_align', right.toString());
  }

  bool getUserMessageRightAlign() {
    final value = _settingsBox.get('user_message_right_align', defaultValue: 'true');
    return value == 'true';
  }

  // Session management
  Future<void> saveSession(ChatSession session) async {
    await _sessionsBox.put(session.id, jsonEncode(session.toJson()));
  }

  Future<void> deleteSession(String sessionId) async {
    await _sessionsBox.delete(sessionId);
  }

  List<ChatSession> loadAllSessions() {
    final sessions = <ChatSession>[];
    for (final key in _sessionsBox.keys) {
      final data = _sessionsBox.get(key);
      if (data != null) {
        try {
          sessions.add(ChatSession.fromJson(jsonDecode(data)));
        } catch (e) {
          // Skip invalid sessions
        }
      }
    }
    // Sort by updatedAt descending
    sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return sessions;
  }

  ChatSession? loadSession(String sessionId) {
    final data = _sessionsBox.get(sessionId);
    if (data == null) return null;
    try {
      return ChatSession.fromJson(jsonDecode(data));
    } catch (e) {
      return null;
    }
  }

  // Current session ID
  Future<void> saveCurrentSessionId(String? sessionId) async {
    if (sessionId == null) {
      await _settingsBox.delete('current_session_id');
    } else {
      await _settingsBox.put('current_session_id', sessionId);
    }
  }

  String? getCurrentSessionId() {
    return _settingsBox.get('current_session_id');
  }

  // Export session to file
  Future<String?> exportSessionToFile(ChatSession session) async {
    try {
      final directory = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
      final file = File('${directory.path}/claude_session_$timestamp.json');
      final json = const JsonEncoder.withIndent('  ').convert(session.toJson());
      await file.writeAsString(json);
      return file.path;
    } catch (e) {
      return null;
    }
  }

  // Import session from json string - supports multiple JSON formats
  Future<ChatSession> importSessionFromJson(String jsonStr) async {
    try {
      dynamic decoded;
      bool isJsonParsed = false;
      String lastError = '';

      try {
        // First, attempt to parse the entire text as JSON
        decoded = jsonDecode(jsonStr);
        isJsonParsed = true;
      } catch (e) {
        lastError = e.toString();
        // If it fails, brute-force search for the start of a valid JSON object or array.
        // Some systems prepend "Chat Export: " or other meaningless text headers.
        int attempts = 0;
        for (int i = 0; i < jsonStr.length; i++) {
          final char = jsonStr[i];
          if (char == '{' || char == '[') {
            attempts++;
            try {
              decoded = jsonDecode(jsonStr.substring(i));
              isJsonParsed = true;
              break;
            } catch (innerError) {
              lastError = innerError.toString();
              // Ignore and keep searching
            }
            if (attempts > 100) break; // Optimization: give up if we fail 100 times
          }
        }
      }

      if (!isJsonParsed) {
        // Fallback: The file is likely a Plaintext Transcript rather than JSON at all.
        // E.g. "[User] (2026-02-20)\nHello"
        final textMessages = _parsePlainTextTranscript(jsonStr);
        if (textMessages.isNotEmpty) {
          final session = ChatSession(
            title: '純文字匯入的對話',
            messages: textMessages,
          );
          session.autoTitle();
          return session;
        }

        throw Exception('無法識別 JSON 結構，這份檔案可能是一般的純文字對話紀錄或是格式不支援。\n(例如：$lastError)');
      }

      // Format 1: Hearth native format — a Map with 'messages' key
      if (decoded is Map<String, dynamic>) {
        if (decoded.containsKey('messages')) {
          return ChatSession.fromJson(decoded);
        }
        // Format 1b: Maybe a single message object? Wrap it.
        if (decoded.containsKey('content') || decoded.containsKey('role')) {
          return ChatSession(
            title: '匯入的對話',
            messages: [Message.fromJson(decoded)],
          );
        }
        // Fallback: try to parse whatever Map this is
        try {
          return ChatSession.fromJson(decoded);
        } catch (e) {
          throw Exception('格式錯誤：無法識別該 JSON 物件');
        }
      }

      // Format 2: Bare array of message objects
      if (decoded is List) {
        final messages = <Message>[];
        for (var item in decoded) {
          try {
            if (item is Map<String, dynamic>) {
              messages.add(Message.fromJson(item));
            }
          } catch (e) {
            print('Skipping malformed message in array import: $e');
          }
        }
        if (messages.isNotEmpty) {
          final session = ChatSession(
            title: '匯入的對話',
            messages: messages,
          );
          session.autoTitle();
          return session;
        } else {
          throw Exception('格式錯誤：JSON 陣列中找不到有效的對話內容');
        }
      }

      throw Exception('格式錯誤：無法識別這是不含對話的結構 (${decoded.runtimeType})');
    } catch (e) {
      if (e is Exception && e.toString().startsWith('Exception:')) {
        rethrow;
      }
      throw Exception('未知的匯入錯誤: $e');
    }
  }

  /// Helper to cleanly parse plain text transcripts if JSON parsing fails entirely
  List<Message> _parsePlainTextTranscript(String text) {
    final messages = <Message>[];
    
    // Pattern to match: [Name] (Optional Date)
    // Matches: [User] (2026-02-20 17:09:13.014873)
    final pattern = RegExp(r'^\[(.*?)\](?:\s*\((.*?)\))?', multiLine: true);
    final matches = pattern.allMatches(text).toList();
    
    if (matches.isEmpty) return [];
    
    for (int i = 0; i < matches.length; i++) {
      final match = matches[i];
      final name = match.group(1) ?? '';
      final dateStr = match.group(2);
      
      final isUser = name.toLowerCase() == 'user' || name.toLowerCase() == 'you';
      
      final startContent = match.end;
      final endContent = (i + 1 < matches.length) ? matches[i + 1].start : text.length;
      
      final content = text.substring(startContent, endContent).trim();
      
      if (content.isEmpty) continue;

      DateTime? timestamp;
      if (dateStr != null && dateStr.isNotEmpty) {
        try { 
          // Replace common inconsistencies just in case
          timestamp = DateTime.parse(dateStr.replaceAll('/', '-')); 
        } catch (_) {}
      }
      
      messages.add(Message(
        id: DateTime.now().millisecondsSinceEpoch.toString() + i.toString(),
        content: content,
        isUser: isUser,
        timestamp: timestamp ?? DateTime.now(),
      ));
    }
    
    return messages;
  }

  // --- Memory Methods ---

  List<Memory> loadAllMemories({String? characterId}) {
    final box = Hive.box<String>('memories');
    var list = box.values.map((e) {
      final map = Map<String, dynamic>.from(jsonDecode(e));
      return Memory.fromJson(map);
    }).toList();
    
    if (characterId != null) {
      list = list.where((m) => m.characterId == characterId).toList();
    }
    
    return list;
  }

  Future<void> saveMemory(Memory memory) async {
    final box = Hive.box<String>('memories');
    await box.put(memory.id, jsonEncode(memory.toJson()));
  }

  Future<void> deleteMemory(String id) async {
    final box = Hive.box<String>('memories');
    await box.delete(id);
  }

  Future<void> clearAllMemories() async {
    final box = Hive.box<String>('memories');
    await box.clear();
  }

  // Memory Feature Toggle
  Future<void> saveMemoryEnabled(bool enabled) async {
    await _settingsBox.put('memory_enabled', enabled.toString());
  }

  bool getMemoryEnabled() {
    final value = _settingsBox.get('memory_enabled', defaultValue: 'true');
    return value == 'true'; // Default to true
  }

  // Custom Display Names
  Future<void> saveUserDisplayName(String name) async {
    await _settingsBox.put('user_display_name', name);
  }

  String getUserDisplayName() {
    return _settingsBox.get('user_display_name', defaultValue: '你')!;
  }

  Future<void> saveModelDisplayName(String name) async {
    await _settingsBox.put('model_display_name', name);
  }

  String getModelDisplayName() {
    return _settingsBox.get('model_display_name', defaultValue: 'Hearth')!;
  }

  // ═══════════════════════════════════════════
  // Generation Parameters
  // ═══════════════════════════════════════════
  Future<void> saveTemperature(double value) async {
    await _settingsBox.put('gen_temperature', value.toString());
  }
  double getTemperature() {
    return double.tryParse(_settingsBox.get('gen_temperature', defaultValue: '0.7')!) ?? 0.7;
  }

  Future<void> saveTopP(double value) async {
    await _settingsBox.put('gen_top_p', value.toString());
  }
  double getTopP() {
    return double.tryParse(_settingsBox.get('gen_top_p', defaultValue: '0.95')!) ?? 0.95;
  }

  Future<void> saveTopK(int value) async {
    await _settingsBox.put('gen_top_k', value.toString());
  }
  int getTopK() {
    return int.tryParse(_settingsBox.get('gen_top_k', defaultValue: '40')!) ?? 40;
  }

  Future<void> saveMaxTokens(int value) async {
    await _settingsBox.put('gen_max_tokens', value.toString());
  }
  int getMaxTokens() {
    return int.tryParse(_settingsBox.get('gen_max_tokens', defaultValue: '4096')!) ?? 4096;
  }

  Future<void> saveFrequencyPenalty(double value) async {
    await _settingsBox.put('gen_frequency_penalty', value.toString());
  }
  double getFrequencyPenalty() {
    return double.tryParse(_settingsBox.get('gen_frequency_penalty', defaultValue: '0.0')!) ?? 0.0;
  }

  Future<void> savePresencePenalty(double value) async {
    await _settingsBox.put('gen_presence_penalty', value.toString());
  }
  double getPresencePenalty() {
    return double.tryParse(_settingsBox.get('gen_presence_penalty', defaultValue: '0.0')!) ?? 0.0;
  }

  // ═══════════════════════════════════════════
  // API Profiles
  // ═══════════════════════════════════════════
  List<ApiProfile> loadAllProfiles() {
    return _profilesBox.values.map((json) => ApiProfile.deserialize(json)).toList();
  }

  Future<void> saveProfile(ApiProfile profile) async {
    await _profilesBox.put(profile.id, profile.serialize());
    // Store API key separately in secure storage
    if (profile.apiKey.isNotEmpty) {
      await _secureStorage.write(key: 'profile_key_${profile.id}', value: profile.apiKey);
    }
  }

  Future<String?> getProfileApiKey(String profileId) async {
    return await _secureStorage.read(key: 'profile_key_$profileId');
  }

  Future<void> deleteProfile(String id) async {
    await _profilesBox.delete(id);
    await _secureStorage.delete(key: 'profile_key_$id');
  }

  Future<void> applyProfile(ApiProfile profile) async {
    await saveApiBaseUrl(profile.baseUrl);
    await saveApiPath(profile.apiPath);
    await saveModelName(profile.modelName);
    await saveApiFormat(profile.apiFormat);
    final apiKey = await getProfileApiKey(profile.id);
    if (apiKey != null && apiKey.isNotEmpty) {
      await saveApiKey(apiKey);
    }
  }

  Future<ApiProfile> saveCurrentAsProfile(String name) async {
    final profile = ApiProfile(
      name: name,
      apiFormat: getApiFormat(),
      baseUrl: getApiBaseUrl(),
      apiPath: getApiPath(),
      modelName: getModelName(),
    );
    final currentKey = await getApiKey();
    if (currentKey != null) {
      profile.apiKey = currentKey;
    }
    await saveProfile(profile);
    return profile;
  }

  // ═══════════════════════════════════════════
  // Character Cards
  // ═══════════════════════════════════════════
  List<CharacterCard> loadAllCharacters() {
    return _charactersBox.values.map((json) => CharacterCard.deserialize(json)).toList();
  }

  Future<void> saveCharacter(CharacterCard card) async {
    await _charactersBox.put(card.id, card.serialize());
  }

  Future<void> deleteCharacter(String id) async {
    await _charactersBox.delete(id);

    // Convert associated sessions back to no character
    for (final key in _sessionsBox.keys) {
      final jsonStr = _sessionsBox.get(key);
      if (jsonStr != null) {
        try {
          final session = ChatSession.fromJson(jsonDecode(jsonStr));
          if (session.characterId == id) {
            session.characterId = null;
            await saveSession(session);
          }
        } catch (_) {}
      }
    }

    // If active character was deleted, clear it
    if (getActiveCharacterId() == id) {
      await setActiveCharacter(null);
    }
  }

  CharacterCard? getCharacter(String id) {
    final json = _charactersBox.get(id);
    if (json == null) return null;
    return CharacterCard.deserialize(json);
  }

  String? getActiveCharacterId() {
    return _settingsBox.get('active_character_id');
  }

  Future<void> setActiveCharacter(String? characterId) async {
    if (characterId == null) {
      await _settingsBox.delete('active_character_id');
    } else {
      await _settingsBox.put('active_character_id', characterId);
    }
  }

  CharacterCard? getActiveCharacter() {
    final id = getActiveCharacterId();
    if (id == null) return null;
    return getCharacter(id);
  }

  // ═══════════════════════════════════════════
  // Author's Note
  // ═══════════════════════════════════════════
  String getAuthorsNote() {
    return _settingsBox.get('authors_note', defaultValue: '')!;
  }

  Future<void> saveAuthorsNote(String note) async {
    await _settingsBox.put('authors_note', note);
  }

  int getAuthorsNoteDepth() {
    return int.tryParse(_settingsBox.get('authors_note_depth', defaultValue: '2')!) ?? 2;
  }

  Future<void> saveAuthorsNoteDepth(int depth) async {
    await _settingsBox.put('authors_note_depth', depth.toString());
  }

  bool getAuthorsNoteEnabled() {
    return _settingsBox.get('authors_note_enabled', defaultValue: 'true') == 'true';
  }

  Future<void> saveAuthorsNoteEnabled(bool enabled) async {
    await _settingsBox.put('authors_note_enabled', enabled.toString());
  }

  // ═══════════════════════════════════════════
  // UI Preferences
  // ═══════════════════════════════════════════
  bool getShowChatNameInHeader() {
    return _settingsBox.get('show_chat_name_in_header', defaultValue: 'true') == 'true';
  }

  Future<void> saveShowChatNameInHeader(bool show) async {
    await _settingsBox.put('show_chat_name_in_header', show.toString());
  }

  bool getShowSenderNameInBubble() {
    return _settingsBox.get('show_sender_name_in_bubble', defaultValue: 'true') == 'true';
  }

  Future<void> saveShowSenderNameInBubble(bool show) async {
    await _settingsBox.put('show_sender_name_in_bubble', show.toString());
  }

  bool getShowQuickReplies() {
    return _settingsBox.get('show_quick_replies', defaultValue: 'true') == 'true';
  }

  Future<void> saveShowQuickReplies(bool show) async {
    await _settingsBox.put('show_quick_replies', show.toString());
  }

  // ═══════════════════════════════════════════
  // Prompt Presets
  // ═══════════════════════════════════════════
  List<PromptPreset> loadAllPromptPresets() {
    final presets = _presetsBox.values
        .map((e) => PromptPreset.fromJson(e))
        .toList();
    if (presets.isEmpty) {
      final defaultPreset = PromptPreset.defaultPreset();
      savePromptPreset(defaultPreset);
      saveActivePromptPresetId(defaultPreset.id);
      presets.add(defaultPreset);
    }
    return presets;
  }

  PromptPreset? getPromptPreset(String id) {
    if (!_presetsBox.containsKey(id)) return null;
    return PromptPreset.fromJson(_presetsBox.get(id)!);
  }

  Future<void> savePromptPreset(PromptPreset preset) async {
    await _presetsBox.put(preset.id, preset.toJson());
  }

  Future<void> deletePromptPreset(String id) async {
    await _presetsBox.delete(id);
    if (getActivePromptPresetId() == id) {
      await _settingsBox.delete('active_prompt_preset_id');
    }
  }

  String? getActivePromptPresetId() {
    return _settingsBox.get('active_prompt_preset_id');
  }

  Future<void> saveActivePromptPresetId(String id) async {
    await _settingsBox.put('active_prompt_preset_id', id);
  }

  PromptPreset getActivePromptPreset() {
    final id = getActivePromptPresetId();
    if (id != null) {
      final preset = getPromptPreset(id);
      if (preset != null) return preset;
    }
    // Fallback to default
    return loadAllPromptPresets().firstWhere(
      (p) => p.id == 'default',
      orElse: () => PromptPreset.defaultPreset(),
    );
  }

  // ═══════════════════════════════════════════
  // World Book (Lorebook)
  // ═══════════════════════════════════════════
  List<WorldBookEntry> loadAllWorldBookEntries() {
    return _worldBookBox.values
        .map((e) => WorldBookEntry.fromJson(e))
        .toList();
  }

  WorldBookEntry? getWorldBookEntry(String id) {
    if (!_worldBookBox.containsKey(id)) return null;
    return WorldBookEntry.fromJson(_worldBookBox.get(id)!);
  }

  Future<void> saveWorldBookEntry(WorldBookEntry entry) async {
    await _worldBookBox.put(entry.id, entry.toJson());
  }

  Future<void> deleteWorldBookEntry(String id) async {
    await _worldBookBox.delete(id);
  }
}
