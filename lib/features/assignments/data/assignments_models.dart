/// Mirrors `AssignmentsService.listAllForTeacher`'s per-row shape.
class AssignmentSummary {
  final String id;
  final String title;
  final DateTime deadline;
  final int maxScore;
  final String subjectId;
  final String subjectName;
  final String classId;
  final String className;
  final int submittedCount;
  final int totalStudents;

  const AssignmentSummary({
    required this.id,
    required this.title,
    required this.deadline,
    required this.maxScore,
    required this.subjectId,
    required this.subjectName,
    required this.classId,
    required this.className,
    required this.submittedCount,
    required this.totalStudents,
  });

  factory AssignmentSummary.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>;
    return AssignmentSummary(
      id: json['id'] as String,
      title: json['title'] as String,
      deadline: DateTime.parse(json['deadline'] as String),
      maxScore: json['maxScore'] as int,
      subjectId: subject['id'] as String,
      subjectName: subject['name'] as String,
      classId: schoolClass['id'] as String,
      className: schoolClass['name'] as String,
      submittedCount: json['submittedCount'] as int,
      totalStudents: json['totalStudents'] as int,
    );
  }
}

enum SubmissionStatus { missing, submitted, graded }

SubmissionStatus _statusFromString(String raw) {
  switch (raw) {
    case 'submitted':
      return SubmissionStatus.submitted;
    case 'graded':
      return SubmissionStatus.graded;
    default:
      return SubmissionStatus.missing;
  }
}

/// One roster row from `AssignmentsService.getRosterForAssignment`.
class AssignmentRosterEntry {
  final String studentId;
  final String admissionNumber;
  final String name;
  final String? submissionId;
  final List<String> submissionUrls;
  final DateTime? submittedAt;
  final bool isLate;
  final double? score;
  final String? feedback;
  final SubmissionStatus status;

  const AssignmentRosterEntry({
    required this.studentId,
    required this.admissionNumber,
    required this.name,
    required this.submissionId,
    required this.submissionUrls,
    required this.submittedAt,
    required this.isLate,
    required this.score,
    required this.feedback,
    required this.status,
  });

  factory AssignmentRosterEntry.fromJson(Map<String, dynamic> json) {
    return AssignmentRosterEntry(
      studentId: json['studentId'] as String,
      admissionNumber: json['admissionNumber'] as String,
      name: json['name'] as String,
      submissionId: json['submissionId'] as String?,
      submissionUrls: (json['submissionUrls'] as List<dynamic>? ?? []).cast<String>(),
      submittedAt: json['submittedAt'] != null ? DateTime.parse(json['submittedAt'] as String) : null,
      isLate: json['isLate'] as bool? ?? false,
      score: json['score'] != null ? (json['score'] as num).toDouble() : null,
      feedback: json['feedback'] as String?,
      status: _statusFromString(json['status'] as String),
    );
  }
}

class AssignmentDetails {
  final String id;
  final String title;
  final String? description;
  final List<String> attachmentUrls;
  final int maxScore;
  final DateTime deadline;
  final String className;
  final String subjectName;
  final bool isTargeted;

  const AssignmentDetails({
    required this.id,
    required this.title,
    required this.description,
    required this.attachmentUrls,
    required this.maxScore,
    required this.deadline,
    required this.className,
    required this.subjectName,
    required this.isTargeted,
  });

  factory AssignmentDetails.fromJson(Map<String, dynamic> json) {
    return AssignmentDetails(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      attachmentUrls: (json['attachmentUrls'] as List<dynamic>? ?? []).cast<String>(),
      maxScore: json['maxScore'] as int,
      deadline: DateTime.parse(json['deadline'] as String),
      className: json['className'] as String,
      subjectName: json['subjectName'] as String,
      isTargeted: json['isTargeted'] as bool? ?? false,
    );
  }
}

class AssignmentRoster {
  final AssignmentDetails assignment;
  final List<AssignmentRosterEntry> roster;

  const AssignmentRoster({required this.assignment, required this.roster});

  factory AssignmentRoster.fromJson(Map<String, dynamic> json) {
    return AssignmentRoster(
      assignment: AssignmentDetails.fromJson(json['assignment'] as Map<String, dynamic>),
      roster: (json['roster'] as List<dynamic>)
          .map((e) => AssignmentRosterEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
