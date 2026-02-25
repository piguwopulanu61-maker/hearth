import 'dart:convert';
import 'package:uuid/uuid.dart';

class WorldBookEntry {
  final String id;
  String title;
  String content;
  List<String> keywords;
  bool isEnabled;

  WorldBookEntry({
    required this.id,
    required this.title,
    required this.content,
    required this.keywords,
    this.isEnabled = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'keywords': keywords,
      'isEnabled': isEnabled,
    };
  }

  factory WorldBookEntry.fromMap(Map<String, dynamic> map) {
    return WorldBookEntry(
      id: map['id'] ?? const Uuid().v4(),
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      keywords: List<String>.from(map['keywords'] ?? []),
      isEnabled: map['isEnabled'] ?? true,
    );
  }

  String toJson() => json.encode(toMap());

  factory WorldBookEntry.fromJson(String source) => WorldBookEntry.fromMap(json.decode(source));
}
