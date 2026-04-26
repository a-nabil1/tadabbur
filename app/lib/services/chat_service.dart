import 'supabase_service.dart';

class ChatService {
  /// Send a chat message and get AI response
  static Future<Map<String, dynamic>> sendMessage({
    required String? conversationId,
    required int surah,
    required List<int> ayahs,
    required String message,
    required List<Map<String, String>> history,
  }) async {
    final response = await SupabaseService.client.functions.invoke(
      'chat',
      body: {
        'conversation_id': conversationId,
        'surah': surah,
        'ayahs': ayahs,
        'message': message,
        'history': history,
        'mode': 'chat',
      },
    );

    if (response.status != 200) {
      final error = response.data is Map ? response.data['error'] : 'Unknown error';
      throw Exception('Failed to send message: $error');
    }

    return Map<String, dynamic>.from(response.data);
  }

  /// Summarize a conversation for saving as a note
  static Future<String> summarizeConversation({
    required String? conversationId,
    required int surah,
    required List<int> ayahs,
    required List<Map<String, String>> history,
  }) async {
    final response = await SupabaseService.client.functions.invoke(
      'chat',
      body: {
        'conversation_id': conversationId,
        'surah': surah,
        'ayahs': ayahs,
        'message': '',
        'history': history,
        'mode': 'summarize',
      },
    );

    if (response.status != 200) {
      final error = response.data is Map ? response.data['error'] : 'Unknown error';
      throw Exception('Failed to summarize: $error');
    }

    return response.data['message']['content'] as String;
  }
}
