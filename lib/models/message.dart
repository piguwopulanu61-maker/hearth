class Message {
  final String id;
  final String content;
  final bool isUser;
  final DateTime timestamp;
  final String? thinking;  // For chain of thought
  final List<String> attachmentPaths;
  final List<Map<String, dynamic>>? toolCalls;
  final List<Map<String, dynamic>>? toolResults;
  final String? parentId; // ID of the message this message replies to

  Message({
    required this.id,
    required this.content,
    required this.isUser,
    required this.timestamp,
    this.thinking,
    this.attachmentPaths = const [],
    this.toolCalls,
    this.toolResults,
    this.parentId,
  });

  Message copyWith({
    String? id,
    String? content,
    bool? isUser,
    DateTime? timestamp,
    String? thinking,
    List<String>? attachmentPaths,
    List<Map<String, dynamic>>? toolCalls,
    List<Map<String, dynamic>>? toolResults,
    String? parentId,
  }) {
    return Message(
      id: id ?? this.id,
      content: content ?? this.content,
      isUser: isUser ?? this.isUser,
      timestamp: timestamp ?? this.timestamp,
      thinking: thinking ?? this.thinking,
      attachmentPaths: attachmentPaths ?? this.attachmentPaths,
      toolCalls: toolCalls ?? this.toolCalls,
      toolResults: toolResults ?? this.toolResults,
      parentId: parentId ?? this.parentId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'content': content,
    'isUser': isUser,
    'timestamp': timestamp.toIso8601String(),
    'thinking': thinking,
    'attachmentPaths': attachmentPaths,
    'toolCalls': toolCalls,
    'toolResults': toolResults,
    'parentId': parentId,
  };

  factory Message.fromJson(Map<String, dynamic> json) {
    // Flexible isUser detection: support both 'isUser' boolean and 'role' string
    bool isUser;
    if (json.containsKey('isUser')) {
      isUser = json['isUser'] == true || json['isUser'] == 'true';
    } else if (json.containsKey('role')) {
      isUser = json['role'] == 'user';
    } else {
      isUser = false;
    }

    // Flexible content: support 'content' (string or list) 
    String content;
    if (json['content'] is String) {
      content = json['content'] as String;
    } else if (json['content'] is List) {
      // Some formats store content as [{type: "text", text: "..."}]
      content = (json['content'] as List)
          .where((c) => c is Map && c['type'] == 'text')
          .map((c) => c['text']?.toString() ?? '')
          .join('\n');
    } else {
      content = json['content']?.toString() ?? '';
    }

    return Message(
      id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      isUser: isUser,
      timestamp: json['timestamp'] != null 
          ? (DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now())
          : DateTime.now(),
      thinking: json['thinking']?.toString(),
      attachmentPaths: (json['attachmentPaths'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      toolCalls: json['toolCalls'] != null ? List<Map<String, dynamic>>.from(json['toolCalls']) : null,
      toolResults: json['toolResults'] != null ? List<Map<String, dynamic>>.from(json['toolResults']) : null,
      parentId: json['parentId']?.toString(),
    );
  }

  String get formattedTimestamp {
    final year = timestamp.year;
    final month = timestamp.month.toString().padLeft(2, '0');
    final date = timestamp.day.toString().padLeft(2, '0');
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$year-$month-$date $hour:$minute';
  }
}
