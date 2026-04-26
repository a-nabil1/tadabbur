class Ayah {
  final int id;
  final int surahNumber;
  final int ayahNumber;
  final String arabicText;
  final String translation;

  Ayah({
    required this.id,
    required this.surahNumber,
    required this.ayahNumber,
    required this.arabicText,
    required this.translation,
  });

  factory Ayah.fromJson(Map<String, dynamic> json) {
    return Ayah(
      id: json['id'],
      surahNumber: json['surah_number'],
      ayahNumber: json['ayah_number'],
      arabicText: json['arabic_text'],
      translation: json['translation'],
    );
  }

  String get reference => '$surahNumber:$ayahNumber';
}
