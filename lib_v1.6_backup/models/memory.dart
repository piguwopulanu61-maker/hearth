import 'package:uuid/uuid.dart';

class Memory {
  final String id;
  String content;
  final DateTime createdAt;
  DateTime updatedAt;

  Memory({
    required this.id,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Memory.create(String content) {
    final now = DateTime.now();
    return Memory(
      id: const Uuid().v4(),
      content: content,
      createdAt: now,
      updatedAt: now,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'content': content,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Memory.fromJson(Map<String, dynamic> json) => Memory(
    id: json['id'] as String,
    content: json['content'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}
