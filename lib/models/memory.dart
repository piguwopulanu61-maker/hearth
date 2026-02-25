import 'package:uuid/uuid.dart';

class Memory {
  final String id;
  String content;
  final DateTime createdAt;
  DateTime updatedAt;
  String? characterId;

  Memory({
    required this.id,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.characterId,
  });

  factory Memory.create(String content, {String? characterId}) {
    final now = DateTime.now();
    return Memory(
      id: const Uuid().v4(),
      content: content,
      createdAt: now,
      updatedAt: now,
      characterId: characterId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'content': content,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    if (characterId != null) 'characterId': characterId,
  };

  factory Memory.fromJson(Map<String, dynamic> json) => Memory(
    id: json['id'] as String,
    content: json['content'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    characterId: json['characterId'] as String?,
  );
}
