import 'package:flutter/foundation.dart';
import '../models/note.dart';
import '../services/notes_service.dart';

class NotesProvider extends ChangeNotifier {
  List<Note> _notes = [];
  Map<int, Set<int>> _ayahsWithNotes = {}; // surah -> ayahs with notes
  bool _isLoading = false;
  String? _error;

  List<Note> get notes => _notes;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Check if an ayah has notes
  bool hasNote(int surahNumber, int ayahNumber) {
    return _ayahsWithNotes[surahNumber]?.contains(ayahNumber) ?? false;
  }

  /// Get ayahs with notes for a surah
  Set<int> getAyahsWithNotes(int surahNumber) {
    return _ayahsWithNotes[surahNumber] ?? {};
  }

  /// Load all user notes
  Future<void> loadNotes() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _notes = await NotesService.getUserNotes();
      _buildAyahsWithNotesCache();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load notes for a specific surah (and cache ayah indicators)
  Future<void> loadNotesForSurah(int surahNumber) async {
    try {
      final ayahsWithNotes = await NotesService.getAyahsWithNotes(surahNumber);
      _ayahsWithNotes[surahNumber] = ayahsWithNotes;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// Create a new note
  Future<Note> createNote({
    required int surahNumber,
    required List<int> ayahNumbers,
    required String noteContent,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final note = await NotesService.createNote(
        surahNumber: surahNumber,
        ayahNumbers: ayahNumbers,
        noteContent: noteContent,
      );
      _notes.insert(0, note);
      _addToAyahsCache(surahNumber, ayahNumbers);
      return note;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update an existing note
  Future<Note> updateNote({
    required String noteId,
    required String noteContent,
  }) async {
    try {
      final updatedNote = await NotesService.updateNote(
        noteId: noteId,
        noteContent: noteContent,
      );

      final index = _notes.indexWhere((n) => n.id == noteId);
      if (index != -1) {
        _notes[index] = updatedNote;
      }

      notifyListeners();
      return updatedNote;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  /// Delete a note
  Future<void> deleteNote(String noteId) async {
    try {
      final note = _notes.firstWhere((n) => n.id == noteId);
      await NotesService.deleteNote(noteId);
      _notes.removeWhere((n) => n.id == noteId);
      _rebuildAyahsCacheForSurah(note.surahNumber);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  /// Get notes for specific ayahs
  List<Note> getNotesForAyahs(int surahNumber, List<int> ayahNumbers) {
    return _notes.where((note) {
      if (note.surahNumber != surahNumber) return false;
      return note.ayahNumbers.any((a) => ayahNumbers.contains(a));
    }).toList();
  }

  void _buildAyahsWithNotesCache() {
    _ayahsWithNotes.clear();
    for (final note in _notes) {
      _addToAyahsCache(note.surahNumber, note.ayahNumbers);
    }
  }

  void _addToAyahsCache(int surahNumber, List<int> ayahNumbers) {
    _ayahsWithNotes[surahNumber] ??= {};
    _ayahsWithNotes[surahNumber]!.addAll(ayahNumbers);
  }

  void _rebuildAyahsCacheForSurah(int surahNumber) {
    _ayahsWithNotes[surahNumber] = {};
    for (final note in _notes.where((n) => n.surahNumber == surahNumber)) {
      _ayahsWithNotes[surahNumber]!.addAll(note.ayahNumbers);
    }
  }
}
