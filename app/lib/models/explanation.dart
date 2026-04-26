class Explanation {
  final String summary;
  final String? contextOfRevelation;
  final List<String> keyLessons;
  final List<String> relatedHadith;
  final String? scholarlyDifferences;
  final List<String> sourcesUsed;

  Explanation({
    required this.summary,
    this.contextOfRevelation,
    required this.keyLessons,
    required this.relatedHadith,
    this.scholarlyDifferences,
    required this.sourcesUsed,
  });

  factory Explanation.fromJson(Map<String, dynamic> json) {
    return Explanation(
      summary: json['summary'] ?? '',
      contextOfRevelation: json['context_of_revelation'],
      keyLessons: List<String>.from(json['key_lessons'] ?? []),
      relatedHadith: List<String>.from(json['related_hadith'] ?? []),
      scholarlyDifferences: json['scholarly_differences'],
      sourcesUsed: List<String>.from(json['sources_used'] ?? []),
    );
  }

  /// Quick mode constructor - just a summary
  factory Explanation.quick(String summary) {
    return Explanation(
      summary: summary,
      keyLessons: [],
      relatedHadith: [],
      sourcesUsed: [],
    );
  }
}

class ExplainResponse {
  final int surah;
  final List<int> ayahs;
  final String mode;
  final Explanation explanation;

  ExplainResponse({
    required this.surah,
    required this.ayahs,
    required this.mode,
    required this.explanation,
  });

  factory ExplainResponse.fromJson(Map<String, dynamic> json) {
    final explanationData = json['explanation'];
    final explanation = json['mode'] == 'quick'
        ? Explanation.quick(explanationData['summary'] ?? explanationData.toString())
        : Explanation.fromJson(explanationData);

    return ExplainResponse(
      surah: json['surah'],
      ayahs: List<int>.from(json['ayahs']),
      mode: json['mode'],
      explanation: explanation,
    );
  }
}
