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

class StorageService {
  late Box<String> _sessionsBox;
  late Box<String> _settingsBox;
  late Box<String> _memoriesBox;
  late Box<String> _profilesBox;
  late Box<String> _charactersBox;
  final _secureStorage = const FlutterSecureStorage();

  Future<void> init() async {
    _sessionsBox = await Hive.openBox<String>('sessions');
    _settingsBox = await Hive.openBox<String>('settings');
    _memoriesBox = await Hive.openBox<String>('memories');
    _profilesBox = await Hive.openBox<String>('api_profiles');
    _charactersBox = await Hive.openBox<String>('character_cards');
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

  // Import session from file
  Future<ChatSession?> importSessionFromFile(String filePath) async {
    try {
      final file = File(filePath);
      final json = await file.readAsString();
      return ChatSession.fromJson(jsonDecode(json));
    } catch (e) {
      return null;
    }
  }
  // --- Memory Methods ---

  List<Memory> loadAllMemories() {
    final box = Hive.box<String>('memories');
    return box.values.map((e) {
      final map = Map<String, dynamic>.from(jsonDecode(e));
      return Memory.fromJson(map);
    }).toList();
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
}
