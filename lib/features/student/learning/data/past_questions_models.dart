class PastQuestionPaper {
  final String paperId;
  final String subjectTag;
  final String examBoard;
  final int? year;
  final int questionCount;

  const PastQuestionPaper({
    required this.paperId,
    required this.subjectTag,
    required this.examBoard,
    required this.year,
    required this.questionCount,
  });

  String get examBoardLabel => examBoardDisplayName(examBoard);
  String get title =>
      '$examBoardLabel${year != null ? ' $year' : ''} $subjectTag';

  factory PastQuestionPaper.fromJson(Map<String, dynamic> json) {
    return PastQuestionPaper(
      paperId: json['paperId'] as String,
      subjectTag: json['subjectTag'] as String,
      examBoard: json['examBoard'] as String,
      year: json['year'] as int?,
      questionCount: json['questionCount'] as int,
    );
  }
}

class PastQuestionPaperDetail {
  final String paperId;
  final String subjectTag;
  final String examBoard;
  final int? year;
  final List<PastQuestionItem> questions;

  const PastQuestionPaperDetail({
    required this.paperId,
    required this.subjectTag,
    required this.examBoard,
    required this.year,
    required this.questions,
  });

  factory PastQuestionPaperDetail.fromJson(Map<String, dynamic> json) {
    return PastQuestionPaperDetail(
      paperId: json['paperId'] as String,
      subjectTag: json['subjectTag'] as String,
      examBoard: json['examBoard'] as String,
      year: json['year'] as int?,
      questions: (json['questions'] as List<dynamic>)
          .map((e) => PastQuestionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PastQuestionItem {
  final String id;
  final String text;
  final List<String> options;
  final String correctAnswer;
  final String? explanation;
  final bool isSample;

  const PastQuestionItem({
    required this.id,
    required this.text,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.isSample,
  });

  factory PastQuestionItem.fromJson(Map<String, dynamic> json) {
    return PastQuestionItem(
      id: json['id'] as String,
      text: json['text'] as String,
      options: (json['options'] as List<dynamic>).cast<String>(),
      correctAnswer: json['correctAnswer'] as String,
      explanation: json['explanation'] as String?,
      isSample: json['isSample'] as bool? ?? true,
    );
  }
}

/// Readable name for a backend exam board value (e.g. 'common_entrance' → 'Common Entrance').
String examBoardDisplayName(String examBoard) => switch (examBoard) {
  'sample' => 'Sample',
  'post_utme' => 'POST-UTME',
  'common_entrance' => 'Common Entrance',
  _ => examBoard.toUpperCase(),
};
