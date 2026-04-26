import 'package:flutter/foundation.dart';
import '../models/chat_message.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  String? _conversationId;
  int? _surahNumber;
  List<int> _ayahNumbers = [];
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isSummarizing = false;
  String? _error;

  // Getters
  String? get conversationId => _conversationId;
  int? get surahNumber => _surahNumber;
  List<int> get ayahNumbers => List.unmodifiable(_ayahNumbers);
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  bool get isSummarizing => _isSummarizing;
  String? get error => _error;
  bool get hasMessages => _messages.isNotEmpty;

  /// Start a new conversation for selected ayahs
  void startConversation(int surah, List<int> ayahs) {
    _conversationId = null;
    _surahNumber = surah;
    _ayahNumbers = List.from(ayahs)..sort();
    _messages.clear();
    _error = null;
    _isLoading = false;
    _isSummarizing = false;
    notifyListeners();
  }

  /// Build history array for the API from current messages
  List<Map<String, String>> _buildHistory() {
    return _messages.map((m) => {
      'role': m.role,
      'content': m.content,
    }).toList();
  }

  /// Format ayah reference string
  String get ayahReference {
    if (_surahNumber == null || _ayahNumbers.isEmpty) return '';
    if (_ayahNumbers.length == 1) return '$_surahNumber:${_ayahNumbers.first}';

    // Check if consecutive
    final sorted = List<int>.from(_ayahNumbers)..sort();
    bool isConsecutive = true;
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i] != sorted[i - 1] + 1) {
        isConsecutive = false;
        break;
      }
    }

    if (isConsecutive) {
      return '$_surahNumber:${sorted.first}-${sorted.last}';
    }
    return '$_surahNumber:${sorted.join(",")}';
  }

  /// Send a message and get AI response
  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || _surahNumber == null) return;

    _error = null;

    // Add user message optimistically
    final userMessage = ChatMessage.local(
      role: 'user',
      content: text.trim(),
      conversationId: _conversationId ?? '',
    );
    _messages.add(userMessage);
    _isLoading = true;
    notifyListeners();

    try {
      final history = _buildHistory();
      // Remove the last user message from history since we send it separately
      if (history.isNotEmpty) history.removeLast();

      final response = await ChatService.sendMessage(
        conversationId: _conversationId,
        surah: _surahNumber!,
        ayahs: _ayahNumbers,
        message: text.trim(),
        history: history,
      );

      // Update conversation ID
      _conversationId = response['conversation_id'] as String?;

      // Add assistant response
      final msgData = response['message'] as Map<String, dynamic>;
      final assistantMessage = ChatMessage.local(
        role: 'assistant',
        content: msgData['content'] as String,
        conversationId: _conversationId ?? '',
        sourcesUsed: List<String>.from(msgData['sources_used'] ?? []),
      );
      _messages.add(assistantMessage);
    } catch (e) {
      _error = e.toString();
      // Remove the optimistic user message on failure
      _messages.removeLast();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Generate a summary of the conversation for saving as a note
  Future<String> generateSummary() async {
    _isSummarizing = true;
    _error = null;
    notifyListeners();

    try {
      final summary = await ChatService.summarizeConversation(
        conversationId: _conversationId,
        surah: _surahNumber!,
        ayahs: _ayahNumbers,
        history: _buildHistory(),
      );
      return summary;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isSummarizing = false;
      notifyListeners();
    }
  }

  /// Clear conversation state
  void clearConversation() {
    _conversationId = null;
    _surahNumber = null;
    _ayahNumbers = [];
    _messages.clear();
    _error = null;
    _isLoading = false;
    _isSummarizing = false;
    notifyListeners();
  }
}
