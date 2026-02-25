import 'dart:convert';
import 'package:uuid/uuid.dart';

class CharacterCard {
  final String id;
  String name;
  String description;       // Short description shown in list
  String systemPrompt;      // Full system prompt (replaces default)
  String firstMessage;      // First message sent by AI when starting a chat
  String? avatarPath;       // Optional custom avatar image path
  
  // V2 Spec Fields
  String personality;       // Character persona/traits
  String scenario;          // Current scenario/world context
  String mesExample;        // Example dialogue for few-shot prompting
  String creatorNotes;      // Notes from creator (not sent to LLM)
  String postHistoryInstructions; // Author's note placed at the end of chat
  List<String> alternateGreetings; // Array of alternate greetings
  List<String> tags;        // Character tags

  DateTime createdAt;

  CharacterCard({
    String? id,
    required this.name,
    this.description = '',
    this.systemPrompt = '',
    this.firstMessage = '',
    this.avatarPath,
    this.personality = '',
    this.scenario = '',
    this.mesExample = '',
    this.creatorNotes = '',
    this.postHistoryInstructions = '',
    this.alternateGreetings = const [],
    this.tags = const [],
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
    'personality': personality,
    'scenario': scenario,
    'mesExample': mesExample,
    'creatorNotes': creatorNotes,
    'postHistoryInstructions': postHistoryInstructions,
    'alternateGreetings': alternateGreetings,
    'tags': tags,
    'createdAt': createdAt.toIso8601String(),
  };

  factory CharacterCard.fromJson(Map<String, dynamic> json) => CharacterCard(
    id: json['id'],
    name: json['name'] ?? '',
    description: json['description'] ?? '',
    systemPrompt: json['systemPrompt'] ?? '',
    firstMessage: json['firstMessage'] ?? json['first_mes'] ?? '',
    avatarPath: json['avatarPath'],
    personality: json['personality'] ?? json['char_persona'] ?? '',
    scenario: json['scenario'] ?? json['world_scenario'] ?? '',
    mesExample: json['mesExample'] ?? json['mes_example'] ?? '',
    creatorNotes: json['creatorNotes'] ?? json['creator_notes'] ?? '',
    postHistoryInstructions: json['postHistoryInstructions'] ?? json['post_history_instructions'] ?? '',
    alternateGreetings: ((json['alternateGreetings'] ?? json['alternate_greetings']) as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
  );

  String serialize() => jsonEncode(toJson());
  static CharacterCard deserialize(String data) => CharacterCard.fromJson(jsonDecode(data));
}
