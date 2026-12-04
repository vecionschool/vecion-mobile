class QuizSubject {
  final String subjectTag;
  final int questionCount;

  const QuizSubject({required this.subjectTag, required this.questionCount});

  factory QuizSubject.fromJson(Map<String, dynamic> json) {
    return QuizSubject(
      subjectTag: json['subjectTag'] as String,
      questionCount: json['questionCount'] as int,
    );
  }
}

class QuizSession {
  final String subjectTag;
  final int durationMinutes;
  final DateTime startedAt;
  final List<QuizQuestion> questions;

  const QuizSession({
    required this.subjectTag,
    required this.durationMinutes,
    required this.startedAt,
    required this.questions,
  });

  factory QuizSession.fromJson(Map<String, dynamic> json) {
    return QuizSession(
      subjectTag: json['subjectTag'] as String,
      durationMinutes: json['durationMinutes'] as int,
      startedAt: DateTime.parse(json['startedAt'] as String),
      questions: (json['questions'] as List<dynamic>)
          .map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class QuizQuestion {
  final String id;
  final String text;
  final List<String> options;
  final String examBoard;
  final bool isSample;

  const QuizQuestion({
    required this.id,
    required this.text,
    required this.options,
    required this.examBoard,
    required this.isSample,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      id: json['id'] as String,
      text: json['text'] as String,
      options: (json['options'] as List<dynamic>).cast<String>(),
      examBoard: json['examBoard'] as String,
      isSample: json['isSample'] as bool? ?? true,
    );
  }
}

class QuizResult {
  final int score;
  final int totalQuestions;
  final int durationSeconds;
  final List<QuizBreakdownItem> breakdown;
  final int? leaderboardRank;

  const QuizResult({
    required this.score,
    required this.totalQuestions,
    required this.durationSeconds,
    required this.breakdown,
    required this.leaderboardRank,
  });

  int get wrongCount => totalQuestions - score;
  double get percent =>
      totalQuestions == 0 ? 0 : (score / totalQuestions) * 100;

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    return QuizResult(
      score: json['score'] as int,
      totalQuestions: json['totalQuestions'] as int,
      durationSeconds: json['durationSeconds'] as int,
      breakdown: (json['breakdown'] as List<dynamic>)
          .map((e) => QuizBreakdownItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      leaderboardRank: json['leaderboardRank'] as int?,
    );
  }
}

class QuizBreakdownItem {
  final String questionId;
  final String text;
  final String? givenAnswer;
  final String correctAnswer;
  final String? explanation;
  final bool isCorrect;

  const QuizBreakdownItem({
    required this.questionId,
    required this.text,
    required this.givenAnswer,
    required this.correctAnswer,
    required this.explanation,
    required this.isCorrect,
  });

  factory QuizBreakdownItem.fromJson(Map<String, dynamic> json) {
    return QuizBreakdownItem(
      questionId: json['questionId'] as String,
      text: json['text'] as String,
      givenAnswer: json['givenAnswer'] as String?,
      correctAnswer: json['correctAnswer'] as String,
      explanation: json['explanation'] as String?,
      isCorrect: json['isCorrect'] as bool,
    );
  }
}

class LeaderboardEntry {
  final int rank;
  final String schoolName;
  final int bestScore;
  final double averageScore;
  final int attemptCount;

  const LeaderboardEntry({
    required this.rank,
    required this.schoolName,
    required this.bestScore,
    required this.averageScore,
    required this.attemptCount,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: json['rank'] as int,
      schoolName: json['schoolName'] as String,
      bestScore: json['bestScore'] as int,
      averageScore: double.parse(json['averageScore'].toString()),
      attemptCount: json['attemptCount'] as int,
    );
  }
}

/// One student's best result in their own school for a subject.
class SchoolTopStudent {
  final int rank;
  final String studentName;
  final int bestScore;
  final int totalQuestions;
  final int attemptCount;
  final bool isMe;

  const SchoolTopStudent({
    required this.rank,
    required this.studentName,
    required this.bestScore,
    required this.totalQuestions,
    required this.attemptCount,
    required this.isMe,
  });

  factory SchoolTopStudent.fromJson(Map<String, dynamic> json) {
    return SchoolTopStudent(
      rank: json['rank'] as int,
      studentName: json['studentName'] as String,
      bestScore: json['bestScore'] as int,
      totalQuestions: json['totalQuestions'] as int,
      attemptCount: json['attemptCount'] as int,
      isMe: json['isMe'] as bool? ?? false,
    );
  }
}

/// "Top students in your school" for a subject, plus the signed-in student's own position.
class SchoolTopStudents {
  final String schoolName;
  final int studentCount;
  final List<SchoolTopStudent> top;
  final SchoolTopStudent? me;

  const SchoolTopStudents({
    required this.schoolName,
    required this.studentCount,
    required this.top,
    required this.me,
  });

  factory SchoolTopStudents.fromJson(Map<String, dynamic> json) {
    return SchoolTopStudents(
      schoolName: json['schoolName'] as String,
      studentCount: json['studentCount'] as int,
      top: (json['top'] as List<dynamic>)
          .map((e) => SchoolTopStudent.fromJson(e as Map<String, dynamic>))
          .toList(),
      me: json['me'] == null
          ? null
          : SchoolTopStudent.fromJson(json['me'] as Map<String, dynamic>),
    );
  }
}
