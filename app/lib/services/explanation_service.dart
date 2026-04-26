import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';
import '../models/explanation.dart';

class ExplanationService {
  /// Request an explanation for selected ayahs
  ///
  /// [surah] - Surah number
  /// [ayahs] - List of ayah numbers to explain
  /// [mode] - 'quick' for brief summary, 'explore' for full breakdown
  static Future<ExplainResponse> explain({
    required int surah,
    required List<int> ayahs,
    required String mode,
  }) async {
    final response = await SupabaseService.client.functions.invoke(
      'explain',
      body: {
        'surah': surah,
        'ayahs': ayahs,
        'mode': mode,
      },
    );

    if (response.status != 200) {
      final error = response.data is Map ? response.data['error'] : 'Unknown error';
      throw Exception('Failed to get explanation: $error');
    }

    return ExplainResponse.fromJson(response.data);
  }

  /// Get raw tafsir for ayahs (without AI processing)
  static Future<List<Map<String, dynamic>>> getTafsir({
    required int surah,
    required List<int> ayahs,
  }) async {
    final response = await SupabaseService.client
        .rpc('get_tafsir_for_ayahs', params: {
          'p_surah': surah,
          'p_ayahs': ayahs,
        });

    return List<Map<String, dynamic>>.from(response);
  }
}
