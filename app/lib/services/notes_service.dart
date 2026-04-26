import 'supabase_service.dart';
import '../models/note.dart';

class NotesService {
  /// Fetch all notes for the current user
  static Future<List<Note>> getUserNotes() async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) return [];

    final response = await SupabaseService.client
        .from('user_notes')
        .select()
        .eq('user_id', userId)
        .order('updated_at', ascending: false);

    return (response as List)
        .map((json) => Note.fromJson(json))
        .toList();
  }

  /// Fetch notes for a specific surah
  static Future<List<Note>> getNotesForSurah(int surahNumber) async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) return [];

    final response = await SupabaseService.client
        .from('user_notes')
        .select()
        .eq('user_id', userId)
        .eq('surah_number', surahNumber)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => Note.fromJson(json))
        .toList();
  }

  /// Check which ayahs have notes in a surah
  static Future<Set<int>> getAyahsWithNotes(int surahNumber) async {
    final notes = await getNotesForSurah(surahNumber);
    final ayahsWithNotes = <int>{};

    for (final note in notes) {
      ayahsWithNotes.addAll(note.ayahNumbers);
    }

    return ayahsWithNotes;
  }

  /// Create a new note
  static Future<Note> createNote({
    required int surahNumber,
    required List<int> ayahNumbers,
    required String noteContent,
  }) async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await SupabaseService.client
        .from('user_notes')
        .insert({
          'user_id': userId,
          'surah_number': surahNumber,
          'ayah_numbers': ayahNumbers,
          'note_content': noteContent,
        })
        .select()
        .single();

    return Note.fromJson(response);
  }

  /// Update an existing note
  static Future<Note> updateNote({
    required String noteId,
    required String noteContent,
  }) async {
    final response = await SupabaseService.client
        .from('user_notes')
        .update({
          'note_content': noteContent,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', noteId)
        .select()
        .single();

    return Note.fromJson(response);
  }

  /// Delete a note
  static Future<void> deleteNote(String noteId) async {
    await SupabaseService.client
        .from('user_notes')
        .delete()
        .eq('id', noteId);
  }
}
