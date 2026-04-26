class Surah {
  final int surahNumber;
  final String nameArabic;
  final String nameEnglish;
  final String nameTransliteration;
  final int ayahCount;
  final String revelationType;

  Surah({
    required this.surahNumber,
    required this.nameArabic,
    required this.nameEnglish,
    required this.nameTransliteration,
    required this.ayahCount,
    required this.revelationType,
  });

  factory Surah.fromJson(Map<String, dynamic> json) {
    return Surah(
      surahNumber: json['surah_number'],
      nameArabic: json['name_arabic'],
      nameEnglish: json['name_english'],
      nameTransliteration: json['name_transliteration'],
      ayahCount: json['ayah_count'],
      revelationType: json['revelation_type'],
    );
  }

  bool get isMeccan => revelationType == 'meccan';
}
