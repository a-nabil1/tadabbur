class Note {
  final String id;
  final String userId;
  final int surahNumber;
  final List<int> ayahNumbers;
  final String noteContent;
  final DateTime createdAt;
  final DateTime updatedAt;

  Note({
    required this.id,
    required this.userId,
    required this.surahNumber,
    required this.ayahNumbers,
    required this.noteContent,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'],
      userId: json['user_id'],
      surahNumber: json['surah_number'],
      ayahNumbers: List<int>.from(json['ayah_numbers']),
      noteContent: json['note_content'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'surah_number': surahNumber,
      'ayah_numbers': ayahNumbers,
      'note_content': noteContent,
    };
  }

  /// Returns a formatted reference string like "2:255" or "2:1-5"
  String get ayahReference {
    if (ayahNumbers.isEmpty) return '';
    if (ayahNumbers.length == 1) {
      return '$surahNumber:${ayahNumbers.first}';
    }

    // Check if consecutive
    final sorted = List<int>.from(ayahNumbers)..sort();
    bool isConsecutive = true;
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i] != sorted[i - 1] + 1) {
        isConsecutive = false;
        break;
      }
    }

    if (isConsecutive) {
      return '$surahNumber:${sorted.first}-${sorted.last}';
    } else {
      return '$surahNumber:${sorted.join(", ")}';
    }
  }

  /// Returns a preview of the note content (first 100 chars)
  String get preview {
    if (noteContent.length <= 100) return noteContent;
    return '${noteContent.substring(0, 100)}...';
  }
}
