import 'supabase_service.dart';
import '../models/surah.dart';
import '../models/ayah.dart';

class QuranService {
  /// Fetch all surahs
  static Future<List<Surah>> getSurahs() async {
    final response = await SupabaseService.client
        .from('surahs')
        .select()
        .order('surah_number', ascending: true);

    return (response as List)
        .map((json) => Surah.fromJson(json))
        .toList();
  }

  /// Fetch a single surah by number
  static Future<Surah?> getSurah(int surahNumber) async {
    final response = await SupabaseService.client
        .from('surahs')
        .select()
        .eq('surah_number', surahNumber)
        .single();

    return Surah.fromJson(response);
  }

  /// Fetch all ayahs for a surah
  static Future<List<Ayah>> getAyahs(int surahNumber) async {
    final response = await SupabaseService.client
        .from('ayahs')
        .select()
        .eq('surah_number', surahNumber)
        .order('ayah_number', ascending: true);

    return (response as List)
        .map((json) => Ayah.fromJson(json))
        .toList();
  }

  /// Fetch specific ayahs
  static Future<List<Ayah>> getSpecificAyahs(int surahNumber, List<int> ayahNumbers) async {
    final response = await SupabaseService.client
        .from('ayahs')
        .select()
        .eq('surah_number', surahNumber)
        .inFilter('ayah_number', ayahNumbers)
        .order('ayah_number', ascending: true);

    return (response as List)
        .map((json) => Ayah.fromJson(json))
        .toList();
  }
}
