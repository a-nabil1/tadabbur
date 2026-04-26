class ChatMessage {
  final String id;
  final String conversationId;
  final String role; // 'user' or 'assistant'
  final String content;
  final List<String> sourcesUsed;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.sourcesUsed = const [],
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      role: json['role'] as String,
      content: json['content'] as String,
      sourcesUsed: List<String>.from(json['sources_used'] ?? []),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Create a local message (before server response)
  factory ChatMessage.local({
    required String role,
    required String content,
    String conversationId = '',
    List<String> sourcesUsed = const [],
  }) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: conversationId,
      role: role,
      content: content,
      sourcesUsed: sourcesUsed,
      createdAt: DateTime.now(),
    );
  }

  bool get isUser => role == 'user';
  bool get isAssistant => role == 'assistant';
}
