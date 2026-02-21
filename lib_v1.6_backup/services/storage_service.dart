import 'dart:convert';
import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import '../models/message.dart';
import '../models/session.dart';
import '../models/memory.dart';

class StorageService {
  late Box<String> _sessionsBox;
  late Box<String> _settingsBox;
  late Box<String> _memoriesBox; // Added declaration for _memoriesBox
  final _secureStorage = const FlutterSecureStorage();

  Future<void> init() async {
    _sessionsBox = await Hive.openBox<String>('sessions');
    _settingsBox = await Hive.openBox<String>('settings');
    _memoriesBox = await Hive.openBox<String>('memories'); // Opened memories box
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
    return _settingsBox.get('api_base_url', defaultValue: 
      'https://api.anthropic.com')!;
  }

  // API Path management
  Future<void> saveApiPath(String path) async {
    await _settingsBox.put('api_path', path);
  }

  String getApiPath() {
    return _settingsBox.get('api_path', defaultValue: '/v1/messages')!;
  }

  // Model name management
  Future<void> saveModelName(String model) async {
    await _settingsBox.put('model_name', model);
  }

  String getModelName() {
    return _settingsBox.get('model_name', defaultValue: 'claude-opus-4-5-20251101-thinking')!;
  }

  // Context message limit management
  Future<void> saveContextLimit(int limit) async {
    await _settingsBox.put('context_limit', limit.toString());
  }

  int getContextLimit() {
    final value = _settingsBox.get('context_limit', defaultValue: '20');
    return int.tryParse(value!) ?? 20;
  }

  // Theme color management
  Future<void> saveThemeColor(int colorIndex) async {
    await _settingsBox.put('theme_color', colorIndex.toString());
  }

  int getThemeColor() {
    final value = _settingsBox.get('theme_color', defaultValue: '0');
    return int.tryParse(value!) ?? 0;
  }

  // Theme Mode management (0: System, 1: Light, 2: Dark)
  Future<void> saveThemeMode(int mode) async {
    await _settingsBox.put('theme_mode', mode.toString());
  }

  int getThemeMode() {
    final value = _settingsBox.get('theme_mode', defaultValue: '2'); // Default to Dark
    return int.tryParse(value!) ?? 2;
  }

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
}
