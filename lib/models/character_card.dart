import 'dart:convert';
import 'package:uuid/uuid.dart';

class CharacterCard {
  final String id;
  String name;
  String description;       // Short description shown in list
  String systemPrompt;      // Full system prompt (replaces default)
  String firstMessage;      // First message sent by AI when starting a chat
  String? avatarPath;       // Optional custom avatar image path
  DateTime createdAt;

  CharacterCard({
    String? id,
    required this.name,
    this.description = '',
    this.systemPrompt = '',
    this.firstMessage = '',
    this.avatarPath,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'systemPrompt': systemPrompt,
    'firstMessage': firstMessage,
    'avatarPath': avatarPath,
    'createdAt': createdAt.toIso8601String(),
  };

  factory CharacterCard.fromJson(Map<String, dynamic> json) => CharacterCard(
    id: json['id'],
    name: json['name'] ?? '',
    description: json['description'] ?? '',
    systemPrompt: json['systemPrompt'] ?? '',
    firstMessage: json['firstMessage'] ?? '',
    avatarPath: json['avatarPath'],
    createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
  );

  String serialize() => jsonEncode(toJson());
  static CharacterCard deserialize(String data) => CharacterCard.fromJson(jsonDecode(data));
}
