import 'package:uuid/uuid.dart';
import 'message.dart';

class ChatSession {
  final String id;
  String title;
  String? characterId;
  String? currentHeadId;
  final DateTime createdAt;
  DateTime updatedAt;
  List<Message> messages;

  List<Message> get activeMessages {
    if (messages.isEmpty) return [];
    if (currentHeadId == null) return [];

    final result = <Message>[];
    String? currentId = currentHeadId;

    while (currentId != null) {
      final msg = messages.firstWhere((m) => m.id == currentId, orElse: () => messages.first);
      result.add(msg);
      currentId = msg.parentId;
      // Safety break to prevent infinite loops in corrupted data
      if (result.length > messages.length) break;
    }
    
    return result.reversed.toList();
  }

  ChatSession({
    String? id,
    required this.title,
    this.characterId,
    this.currentHeadId,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<Message>? messages,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now(),
        messages = messages ?? [];

  ChatSession copyWith({
    String? id,
    String? title,
    String? characterId,
    String? currentHeadId,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<Message>? messages,
  }) {
    return ChatSession(
      id: id ?? this.id,
      title: title ?? this.title,
      characterId: characterId ?? this.characterId,
      currentHeadId: currentHeadId ?? this.currentHeadId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'characterId': characterId,
    'currentHeadId': currentHeadId,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'messages': messages.map((m) => m.toJson()).toList(),
  };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    final parsedMessages = _parseMessages(json['messages']);

    return ChatSession(
      id: json['id']?.toString(),
      title: json['title']?.toString() ?? '匯入的對話',
      characterId: json['characterId']?.toString(),
      currentHeadId: json['currentHeadId']?.toString() ?? (parsedMessages.isNotEmpty ? parsedMessages.last.id : null),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) : null,
      messages: parsedMessages,
    );
  }

  /// Robust message parser that handles multiple formats
  static List<Message> _parseMessages(dynamic messagesData) {
    if (messagesData == null) return [];
    if (messagesData is! List) return [];
    
    final List<Message> result = [];
    for (var item in messagesData) {
      try {
        if (item is Map<String, dynamic>) {
          result.add(Message.fromJson(item));
        }
      } catch (e) {
        // Skip malformed messages but continue parsing
        print('Skipping malformed message during import: $e');
      }
    }

    // Auto-link old flat list formats to the new tree format backward compatibly
    for (int i = 1; i < result.length; i++) {
        if (result[i].parentId == null) {
            result[i] = result[i].copyWith(parentId: result[i-1].id);
        }
    }

    return result;
  }

  // Auto-generate title from first message
  void autoTitle() {
    if (messages.isNotEmpty) {
      final firstUserMsg = messages.firstWhere(
        (m) => m.isUser,
        orElse: () => messages.first,
      );
      title = firstUserMsg.content.length > 30
          ? '${firstUserMsg.content.substring(0, 30)}...'
          : firstUserMsg.content;
    }
  }
}
