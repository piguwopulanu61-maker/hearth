import 'dart:convert';
import '../services/prompt_builder.dart';

class PromptPreset {
  final String id;
  String name;
  List<PromptBlock> blockOrder;
  Map<PromptBlock, bool> blockEnabled;

  PromptPreset({
    required this.id,
    required this.name,
    required this.blockOrder,
    required this.blockEnabled,
  });

  factory PromptPreset.defaultPreset() {
    return PromptPreset(
      id: 'default',
      name: '預設格式',
      blockOrder: [
        PromptBlock.systemPrompt,
        PromptBlock.personality,
        PromptBlock.scenario,
        PromptBlock.memoryBank,
        PromptBlock.worldBook,
        PromptBlock.exampleDialogue,
        PromptBlock.chatHistory,
        PromptBlock.authorsNote,
      ],
      blockEnabled: {
        PromptBlock.systemPrompt: true,
        PromptBlock.personality: true,
        PromptBlock.scenario: true,
        PromptBlock.memoryBank: true,
        PromptBlock.worldBook: true,
        PromptBlock.exampleDialogue: true,
        PromptBlock.chatHistory: true,
        PromptBlock.authorsNote: true,
      },
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'blockOrder': blockOrder.map((b) => b.name).toList(),
      'blockEnabled': blockEnabled.map((k, v) => MapEntry(k.name, v)),
    };
  }

  factory PromptPreset.fromMap(Map<String, dynamic> map) {
    return PromptPreset(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      blockOrder: (map['blockOrder'] as List<dynamic>?)
              ?.map((b) => PromptBlock.values.firstWhere((e) => e.name == b, orElse: () => PromptBlock.systemPrompt))
              .toList() ??
          [],
      blockEnabled: (map['blockEnabled'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(
              PromptBlock.values.firstWhere((e) => e.name == k, orElse: () => PromptBlock.systemPrompt),
              v as bool,
            ),
          ) ??
          {},
    );
  }

  String toJson() => json.encode(toMap());

  factory PromptPreset.fromJson(String source) => PromptPreset.fromMap(json.decode(source));
}
