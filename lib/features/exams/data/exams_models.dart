enum QuestionType { multipleChoice, trueFalse, essay }

QuestionType questionTypeFromString(String raw) {
  switch (raw) {
    case 'true_false':
      return QuestionType.trueFalse;
    case 'essay':
      return QuestionType.essay;
    default:
      return QuestionType.multipleChoice;
  }
}

String questionTypeToApiString(QuestionType type) {
  switch (type) {
    case QuestionType.trueFalse:
      return 'true_false';
    case QuestionType.essay:
      return 'essay';
    case QuestionType.multipleChoice:
      return 'multiple_choice';
  }
}

enum QuestionDifficulty { easy, medium, hard }

QuestionDifficulty difficultyFromString(String? raw) {
  switch (raw) {
    case 'easy':
      return QuestionDifficulty.easy;
    case 'hard':
      return QuestionDifficulty.hard;
    default:
      return QuestionDifficulty.medium;
  }
}

String difficultyToApiString(QuestionDifficulty d) {
  switch (d) {
    case QuestionDifficulty.easy:
      return 'easy';
    case QuestionDifficulty.hard:
      return 'hard';
    case QuestionDifficulty.medium:
      return 'medium';
  }
}

/// A question-bank item — mirrors `CbtService.listQuestions`'s response
/// (now annotated with `usedInExamsCount`).
class QuestionBankItem {
  final String id;
  final String subjectId;
  final QuestionType type;
  final String text;
  final List<String>? options;
  final String? correctAnswer;
  final int marks;
  final QuestionDifficulty difficulty;
  final String? topic;
  final int usedInExamsCount;

  const QuestionBankItem({
    required this.id,
    required this.subjectId,
    required this.type,
    required this.text,
    required this.options,
    required this.correctAnswer,
    required this.marks,
    required this.difficulty,
    required this.topic,
    required this.usedInExamsCount,
  });

  factory QuestionBankItem.fromJson(Map<String, dynamic> json) {
    return QuestionBankItem(
      id: json['id'] as String,
      subjectId: json['subjectId'] as String,
      type: questionTypeFromString(json['type'] as String),
      text: json['text'] as String,
      options: (json['options'] as List<dynamic>?)?.cast<String>(),
      correctAnswer: json['correctAnswer'] as String?,
      marks: json['marks'] as int,
      difficulty: difficultyFromString(json['difficulty'] as String?),
      topic: json['topic'] as String?,
      usedInExamsCount: json['usedInExamsCount'] as int? ?? 0,
    );
  }
}

/// Mirrors `CbtService.listAllExamsForTeacher`'s per-row shape.
class ExamSummary {
  final String id;
  final String name;
  final String status;
  final String reviewBadge;
  final bool hasAttempts;
  final int questionCount;
  final int durationMinutes;
  final DateTime startTime;
  final DateTime endTime;
  final DateTime updatedAt;
  final int totalStudents;
  final String subjectId;
  final String subjectName;
  final String classId;
  final String className;

  const ExamSummary({
    required this.id,
    required this.name,
    required this.status,
    required this.reviewBadge,
    required this.hasAttempts,
    required this.questionCount,
    required this.durationMinutes,
    required this.startTime,
    required this.endTime,
    required this.updatedAt,
    required this.totalStudents,
    required this.subjectId,
    required this.subjectName,
    required this.classId,
    required this.className,
  });

  factory ExamSummary.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>;
    return ExamSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      status: json['status'] as String,
      reviewBadge: json['reviewBadge'] as String,
      hasAttempts: json['hasAttempts'] as bool,
      questionCount: json['questionCount'] as int,
      durationMinutes: json['durationMinutes'] as int,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      totalStudents: json['totalStudents'] as int,
      subjectId: subject['id'] as String,
      subjectName: subject['name'] as String,
      classId: schoolClass['id'] as String,
      className: schoolClass['name'] as String,
    );
  }
}

/// `GET /cbt/exams/:id`'s response — full exam detail with resolved
/// questions, used for Preview/Edit of an already-created exam.
class ExamDetail {
  final String id;
  final String name;
  final String status;
  final bool hasAttempts;
  final String classId;
  final String className;
  final String subjectId;
  final String subjectName;
  final int durationMinutes;
  final DateTime startTime;
  final DateTime endTime;
  final String? instructions;
  final List<String>? targetStudentIds;
  final String? academicSession;
  final String? term;
  final List<ExamQuestionSelection> questions;

  const ExamDetail({
    required this.id,
    required this.name,
    required this.status,
    required this.hasAttempts,
    required this.classId,
    required this.className,
    required this.subjectId,
    required this.subjectName,
    required this.durationMinutes,
    required this.startTime,
    required this.endTime,
    required this.instructions,
    required this.targetStudentIds,
    required this.academicSession,
    required this.term,
    required this.questions,
  });

  ExamDraft toDraft() => ExamDraft(
        name: name,
        classId: classId,
        className: className,
        subjectId: subjectId,
        subjectName: subjectName,
        durationMinutes: durationMinutes,
        startTime: startTime,
        endTime: endTime,
        instructions: instructions,
        targetStudentIds: targetStudentIds,
        questions: questions,
        academicSession: academicSession ?? '',
        term: term ?? '',
      );

  factory ExamDetail.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>;
    return ExamDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      status: json['status'] as String,
      hasAttempts: json['hasAttempts'] as bool,
      classId: json['classId'] as String,
      className: schoolClass['name'] as String,
      subjectId: json['subjectId'] as String,
      subjectName: subject['name'] as String,
      durationMinutes: json['durationMinutes'] as int,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      instructions: json['instructions'] as String?,
      targetStudentIds: (json['targetStudentIds'] as List<dynamic>?)?.cast<String>(),
      academicSession: json['academicSession'] as String?,
      term: json['term'] as String?,
      questions: (json['questions'] as List<dynamic>).map((q) {
        final map = q as Map<String, dynamic>;
        return ExamQuestionSelection(
          question: QuestionBankItem.fromJson(map),
          marks: map['marks'] as int,
        );
      }).toList(),
    );
  }
}

/// One selected question + its per-exam marks — built client-side while
/// composing an exam, sent as `CreateExamDto.examQuestions`.
class ExamQuestionSelection {
  final QuestionBankItem question;
  final int marks;

  const ExamQuestionSelection({required this.question, required this.marks});

  ExamQuestionSelection copyWith({int? marks}) {
    return ExamQuestionSelection(question: question, marks: marks ?? this.marks);
  }

  Map<String, dynamic> toJson() => {'questionId': question.id, 'marks': marks};
}

/// Everything gathered across the 3-step exam creation wizard.
class ExamDraft {
  final String name;
  final String classId;
  final String className;
  final String subjectId;
  final String subjectName;
  final int durationMinutes;
  final DateTime startTime;
  final DateTime endTime;
  final String? instructions;
  final List<String>? targetStudentIds;
  final List<ExamQuestionSelection> questions;
  final String academicSession;
  final String term;

  const ExamDraft({
    required this.name,
    required this.classId,
    required this.className,
    required this.subjectId,
    required this.subjectName,
    required this.durationMinutes,
    required this.startTime,
    required this.endTime,
    required this.instructions,
    required this.targetStudentIds,
    required this.questions,
    required this.academicSession,
    required this.term,
  });
}

/// Mirrors `CbtService.listAttemptsForExam`'s per-student row.
class ExamAttemptResult {
  final String studentId;
  final String admissionNumber;
  final String firstName;
  final String lastName;
  final String status; // not_started | in_progress | submitted | auto_submitted
  final double? score;
  final int totalPossible;
  final DateTime? submittedAt;
  final int tabSwitchCount;

  const ExamAttemptResult({
    required this.studentId,
    required this.admissionNumber,
    required this.firstName,
    required this.lastName,
    required this.status,
    required this.score,
    required this.totalPossible,
    required this.submittedAt,
    required this.tabSwitchCount,
  });

  String get fullName => '$firstName $lastName';

  factory ExamAttemptResult.fromJson(Map<String, dynamic> json) {
    return ExamAttemptResult(
      studentId: json['studentId'] as String,
      admissionNumber: json['admissionNumber'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      status: json['status'] as String,
      score: json['score'] != null ? double.tryParse(json['score'].toString()) : null,
      totalPossible: json['totalPossible'] as int,
      submittedAt: json['submittedAt'] != null ? DateTime.parse(json['submittedAt'] as String) : null,
      tabSwitchCount: json['tabSwitchCount'] as int? ?? 0,
    );
  }
}

/// Mirrors `CbtService.listUngradedEssayAnswers`'s per-answer shape.
class UngradedEssayAnswer {
  final String id;
  final String attemptId;
  final String questionId;
  final String answerText;
  final String studentId;
  final String questionText;
  final int maxMarks;
  final String admissionNumber;
  final String firstName;
  final String lastName;

  const UngradedEssayAnswer({
    required this.id,
    required this.attemptId,
    required this.questionId,
    required this.answerText,
    required this.studentId,
    required this.questionText,
    required this.maxMarks,
    required this.admissionNumber,
    required this.firstName,
    required this.lastName,
  });

  /// TypeORM's exact hydration shape for the joined student/user/attempt
  /// fields isn't guaranteed one way or the other from this query — accept
  /// either a flat `student`/`user`/`attempt` at the root (as the existing
  /// web app's equivalent type assumes) or nested under `attempt`.
  factory UngradedEssayAnswer.fromJson(Map<String, dynamic> json) {
    final question = json['question'] as Map<String, dynamic>;
    final attempt = json['attempt'] as Map<String, dynamic>?;
    final student = (json['student'] ?? attempt?['student']) as Map<String, dynamic>?;
    final user = (json['user'] ?? attempt?['student']?['user'] ?? student?['user']) as Map<String, dynamic>?;
    return UngradedEssayAnswer(
      id: json['id'] as String,
      attemptId: json['attemptId'] as String,
      questionId: json['questionId'] as String,
      answerText: json['answerText'] as String? ?? '',
      studentId: json['studentId'] as String? ?? attempt?['studentId'] as String? ?? '',
      questionText: question['text'] as String,
      maxMarks: question['marks'] as int,
      admissionNumber: student?['admissionNumber'] as String? ?? '',
      firstName: user?['firstName'] as String? ?? '',
      lastName: user?['lastName'] as String? ?? '',
    );
  }
}
