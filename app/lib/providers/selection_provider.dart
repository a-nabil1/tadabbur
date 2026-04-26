import 'package:flutter/foundation.dart';
import '../models/ayah.dart';
import '../models/explanation.dart';
import '../services/explanation_service.dart';

class SelectionProvider extends ChangeNotifier {
  final Set<int> _selectedAyahs = {};
  int? _currentSurah;
  bool _isSelectionMode = false;
  bool _isLoadingExplanation = false;
  ExplainResponse? _currentExplanation;
  String? _error;

  Set<int> get selectedAyahs => Set.unmodifiable(_selectedAyahs);
  int? get currentSurah => _currentSurah;
  bool get isSelectionMode => _isSelectionMode;
  bool get isLoadingExplanation => _isLoadingExplanation;
  ExplainResponse? get currentExplanation => _currentExplanation;
  String? get error => _error;
  bool get hasSelection => _selectedAyahs.isNotEmpty;

  /// Start selection mode for a surah
  void startSelection(int surahNumber, int ayahNumber) {
    _currentSurah = surahNumber;
    _selectedAyahs.clear();
    _selectedAyahs.add(ayahNumber);
    _isSelectionMode = true;
    _currentExplanation = null;
    _error = null;
    notifyListeners();
  }

  /// Toggle an ayah selection
  void toggleAyah(int ayahNumber) {
    if (_selectedAyahs.contains(ayahNumber)) {
      _selectedAyahs.remove(ayahNumber);
      if (_selectedAyahs.isEmpty) {
        _isSelectionMode = false;
      }
    } else {
      _selectedAyahs.add(ayahNumber);
    }
    notifyListeners();
  }

  /// Select a range of ayahs
  void selectRange(int start, int end) {
    for (int i = start; i <= end; i++) {
      _selectedAyahs.add(i);
    }
    notifyListeners();
  }

  /// Clear selection
  void clearSelection() {
    _selectedAyahs.clear();
    _isSelectionMode = false;
    _currentExplanation = null;
    _error = null;
    notifyListeners();
  }

  /// Check if an ayah is selected
  bool isSelected(int ayahNumber) => _selectedAyahs.contains(ayahNumber);

  /// Get selected ayahs as sorted list
  List<int> get selectedAyahsList => _selectedAyahs.toList()..sort();

  /// Request explanation for selected ayahs
  Future<ExplainResponse> getExplanation({required String mode}) async {
    if (_currentSurah == null || _selectedAyahs.isEmpty) {
      throw Exception('No ayahs selected');
    }

    _isLoadingExplanation = true;
    _error = null;
    notifyListeners();

    try {
      _currentExplanation = await ExplanationService.explain(
        surah: _currentSurah!,
        ayahs: selectedAyahsList,
        mode: mode,
      );
      return _currentExplanation!;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoadingExplanation = false;
      notifyListeners();
    }
  }
}
