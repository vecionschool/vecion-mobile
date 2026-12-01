/// One row from `GET /students/me/subject-teachers`.
class SubjectTeacher {
  final String subjectId;
  final String subjectName;
  final String teacherUserId;
  final String teacherName;

  const SubjectTeacher({
    required this.subjectId,
    required this.subjectName,
    required this.teacherUserId,
    required this.teacherName,
  });

  factory SubjectTeacher.fromJson(Map<String, dynamic> json) {
    return SubjectTeacher(
      subjectId: json['subjectId'] as String,
      subjectName: json['subjectName'] as String,
      teacherUserId: json['teacherUserId'] as String,
      teacherName: json['teacherName'] as String,
    );
  }
}

/// One row from `GET /assignments/me` (student view — includes `submission`).
class StudentAssignment {
  final String id;
  final String title;
  final String? description;
  final String subjectId;
  final String subjectName;
  final DateTime deadline;
  final int maxScore;
  final bool allowLateSubmission;
  final List<String>? attachmentUrls;
  final AssignmentSubmissionInfo? submission;

  const StudentAssignment({
    required this.id,
    required this.title,
    required this.description,
    required this.subjectId,
    required this.subjectName,
    required this.deadline,
    required this.maxScore,
    required this.allowLateSubmission,
    required this.attachmentUrls,
    required this.submission,
  });

  bool get isSubmitted => submission != null;
  bool get isOverdue => !isSubmitted && DateTime.now().isAfter(deadline);

  factory StudentAssignment.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>?;
    final submissionJson = json['submission'] as Map<String, dynamic>?;
    return StudentAssignment(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      subjectId: json['subjectId'] as String,
      subjectName: subject?['name'] as String? ?? '',
      deadline: DateTime.parse(json['deadline'] as String),
      maxScore: json['maxScore'] as int,
      allowLateSubmission: json['allowLateSubmission'] as bool? ?? true,
      attachmentUrls: (json['attachmentUrls'] as List<dynamic>?)?.cast<String>(),
      submission: submissionJson != null ? AssignmentSubmissionInfo.fromJson(submissionJson) : null,
    );
  }
}

class AssignmentSubmissionInfo {
  final String id;
  final List<String> submissionUrls;
  final DateTime submittedAt;
  final bool isLate;
  final double? score;
  final String? feedback;

  const AssignmentSubmissionInfo({
    required this.id,
    required this.submissionUrls,
    required this.submittedAt,
    required this.isLate,
    required this.score,
    required this.feedback,
  });

  bool get isGraded => score != null;

  factory AssignmentSubmissionInfo.fromJson(Map<String, dynamic> json) {
    return AssignmentSubmissionInfo(
      id: json['id'] as String,
      submissionUrls: (json['submissionUrls'] as List<dynamic>? ?? []).cast<String>(),
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      isLate: json['isLate'] as bool? ?? false,
      score: json['score'] != null ? double.tryParse(json['score'].toString()) : null,
      feedback: json['feedback'] as String?,
    );
  }
}

/// One row from `GET /cbt/exams/me` (student view).
class StudentExam {
  final String id;
  final String name;
  final String subjectId;
  final String subjectName;
  final int durationMinutes;
  final DateTime startTime;
  final DateTime endTime;
  final int totalMarks;
  final String? attemptStatus; // null | 'in_progress' | 'submitted' | 'auto_submitted'
  final double? score;

  const StudentExam({
    required this.id,
    required this.name,
    required this.subjectId,
    required this.subjectName,
    required this.durationMinutes,
    required this.startTime,
    required this.endTime,
    required this.totalMarks,
    required this.attemptStatus,
    required this.score,
  });

  bool get isTaken => attemptStatus == 'submitted' || attemptStatus == 'auto_submitted';
  bool get isInProgress => attemptStatus == 'in_progress';
  bool get isOpen => DateTime.now().isAfter(startTime) && DateTime.now().isBefore(endTime);

  factory StudentExam.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>;
    return StudentExam(
      id: json['id'] as String,
      name: json['name'] as String,
      subjectId: subject['id'] as String,
      subjectName: subject['name'] as String,
      durationMinutes: json['durationMinutes'] as int,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      totalMarks: json['totalMarks'] as int,
      attemptStatus: json['attemptStatus'] as String?,
      score: json['score'] != null ? double.tryParse(json['score'].toString()) : null,
    );
  }
}

/// `POST /cbt/exams/:examId/start`'s response.
class ExamAttemptView {
  final String attemptId;
  final String examId;
  final int durationMinutes;
  final DateTime startedAt;
  final DateTime endsAt;
  final List<ExamQuestionView> questions;

  const ExamAttemptView({
    required this.attemptId,
    required this.examId,
    required this.durationMinutes,
    required this.startedAt,
    required this.endsAt,
    required this.questions,
  });

  factory ExamAttemptView.fromJson(Map<String, dynamic> json) {
    return ExamAttemptView(
      attemptId: json['attemptId'] as String,
      examId: json['examId'] as String,
      durationMinutes: json['durationMinutes'] as int,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endsAt: DateTime.parse(json['endsAt'] as String),
      questions: (json['questions'] as List<dynamic>)
          .map((e) => ExamQuestionView.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ExamQuestionView {
  final String id;
  final String type; // 'multiple_choice' | 'true_false' | 'essay'
  final String text;
  final List<String>? options;

  const ExamQuestionView({required this.id, required this.type, required this.text, required this.options});

  factory ExamQuestionView.fromJson(Map<String, dynamic> json) {
    return ExamQuestionView(
      id: json['id'] as String,
      type: json['type'] as String,
      text: json['text'] as String,
      options: (json['options'] as List<dynamic>?)?.cast<String>(),
    );
  }
}

class ExamSubmitResult {
  final String attemptId;
  final double? score;
  final int totalPossible;

  const ExamSubmitResult({required this.attemptId, required this.score, required this.totalPossible});

  factory ExamSubmitResult.fromJson(Map<String, dynamic> json) {
    return ExamSubmitResult(
      attemptId: json['attemptId'] as String,
      score: json['score'] != null ? double.tryParse(json['score'].toString()) : null,
      totalPossible: json['totalPossible'] as int,
    );
  }
}

/// `GET /results/report-card`'s response.
class ReportCard {
  final String academicSession;
  final String term;
  final List<ReportCardSubject> subjects;
  final double totalScore;
  final double average;
  final double gpa;
  final int? rank;
  final int? totalStudents;

  /// When the report card was released — null if never published (e.g. an
  /// older row from before this field existed, or genuinely unpublished).
  final DateTime? publishedAt;

  /// The PDF download window's end — null when [publishedAt] is null.
  final DateTime? downloadExpiresAt;

  /// Whether `GET /results/report-card/pdf` will currently succeed. The
  /// backend enforces this for real (a 403 past the window); this is only
  /// for UI — showing/disabling the download button ahead of that request.
  final bool downloadable;

  const ReportCard({
    required this.academicSession,
    required this.term,
    required this.subjects,
    required this.totalScore,
    required this.average,
    required this.gpa,
    required this.rank,
    required this.totalStudents,
    required this.publishedAt,
    required this.downloadExpiresAt,
    required this.downloadable,
  });

  factory ReportCard.fromJson(Map<String, dynamic> json) {
    return ReportCard(
      academicSession: json['academicSession'] as String,
      term: json['term'] as String,
      subjects: (json['subjects'] as List<dynamic>)
          .map((e) => ReportCardSubject.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalScore: double.parse(json['totalScore'].toString()),
      average: double.parse(json['average'].toString()),
      gpa: double.parse(json['gpa'].toString()),
      rank: json['rank'] as int?,
      totalStudents: json['totalStudents'] as int?,
      publishedAt: json['publishedAt'] != null ? DateTime.parse(json['publishedAt'] as String) : null,
      downloadExpiresAt: json['downloadExpiresAt'] != null ? DateTime.parse(json['downloadExpiresAt'] as String) : null,
      downloadable: json['downloadable'] as bool? ?? false,
    );
  }
}

class ReportCardSubject {
  final String subjectId;
  final String subjectName;
  final double? caScore;
  final double? testScore;
  final double? examScore;
  final double totalScore;
  final String? grade;
  final String? teacherRemark;

  const ReportCardSubject({
    required this.subjectId,
    required this.subjectName,
    required this.caScore,
    required this.testScore,
    required this.examScore,
    required this.totalScore,
    required this.grade,
    required this.teacherRemark,
  });

  factory ReportCardSubject.fromJson(Map<String, dynamic> json) {
    double? asDouble(dynamic v) => v == null ? null : double.tryParse(v.toString());
    return ReportCardSubject(
      subjectId: json['subjectId'] as String,
      subjectName: json['subjectName'] as String,
      caScore: asDouble(json['caScore']),
      testScore: asDouble(json['testScore']),
      examScore: asDouble(json['examScore']),
      totalScore: asDouble(json['totalScore']) ?? 0,
      grade: json['grade'] as String?,
      teacherRemark: json['teacherRemark'] as String?,
    );
  }
}
