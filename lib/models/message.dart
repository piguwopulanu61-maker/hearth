class Message {
  final String id;
  final String content;
  final bool isUser;
  final DateTime timestamp;
  final String? thinking;  // For chain of thought
  final List<String> attachmentPaths;
  final List<Map<String, dynamic>>? toolCalls;
  final List<Map<String, dynamic>>? toolResults;

  Message({
    required this.id,
    required this.content,
    required this.isUser,
    required this.timestamp,
    this.thinking,
    this.attachmentPaths = const [],
    this.toolCalls,
    this.toolResults,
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
  };

  factory Message.fromJson(Map<String, dynamic> json) => Message(
    id: json['id'] as String,
    content: json['content'] as String,
    isUser: json['isUser'] as bool,
    timestamp: DateTime.parse(json['timestamp'] as String),
    thinking: json['thinking'] as String?,
    attachmentPaths: (json['attachmentPaths'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
    toolCalls: json['toolCalls'] != null ? List<Map<String, dynamic>>.from(json['toolCalls']) : null,
    toolResults: json['toolResults'] != null ? List<Map<String, dynamic>>.from(json['toolResults']) : null,
  );

  String get formattedTimestamp {
    final year = timestamp.year;
    final month = timestamp.month.toString().padLeft(2, '0');
    final date = timestamp.day.toString().padLeft(2, '0');
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$year-$month-$date $hour:$minute';
  }
}
