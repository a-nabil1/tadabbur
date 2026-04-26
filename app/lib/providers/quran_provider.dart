import 'package:flutter/foundation.dart';
import '../models/surah.dart';
import '../models/ayah.dart';
import '../services/quran_service.dart';

class QuranProvider extends ChangeNotifier {
  List<Surah> _surahs = [];
  Map<int, List<Ayah>> _ayahsCache = {};
  Surah? _currentSurah;
  bool _isLoading = false;
  String? _error;

  List<Surah> get surahs => _surahs;
  Surah? get currentSurah => _currentSurah;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Ayah> getAyahs(int surahNumber) => _ayahsCache[surahNumber] ?? [];

  /// Load all surahs
  Future<void> loadSurahs() async {
    if (_surahs.isNotEmpty) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _surahs = await QuranService.getSurahs();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load ayahs for a surah
  Future<void> loadAyahs(int surahNumber) async {
    if (_ayahsCache.containsKey(surahNumber)) {
      _currentSurah = _surahs.firstWhere((s) => s.surahNumber == surahNumber);
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final ayahs = await QuranService.getAyahs(surahNumber);
      _ayahsCache[surahNumber] = ayahs;
      _currentSurah = _surahs.firstWhere((s) => s.surahNumber == surahNumber);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear current surah selection
  void clearCurrentSurah() {
    _currentSurah = null;
    notifyListeners();
  }
}
