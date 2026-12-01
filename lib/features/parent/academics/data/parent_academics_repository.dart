import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../student/academics/data/student_academics_models.dart';
import '../../../student/home/data/student_home_models.dart';

class ParentAcademicsRepository {
  final ApiClient _client;
  ParentAcademicsRepository(this._client);

  Future<List<StudentTimetableEntry>> getChildTimetable(
    String studentId,
  ) async {
    final json = await _client.get<List<dynamic>>(
      '/timetable/me',
      query: {'studentId': studentId},
    );
    return json
        .map((e) => StudentTimetableEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<StudentAssignment>> getChildAssignments(String studentId) async {
    final json = await _client.get<List<dynamic>>(
      '/assignments/me',
      query: {'studentId': studentId},
    );
    return json
        .map((e) => StudentAssignment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReportCard> getChildReportCard(
    String studentId, {
    required String academicSession,
    required String term,
  }) async {
    final json = await _client.get<Map<String, dynamic>>(
      '/results/report-card',
      query: {
        'studentId': studentId,
        'academicSession': academicSession,
        'term': term,
      },
    );
    return ReportCard.fromJson(json);
  }

  Future<List<int>> downloadReportCardPdf(
    String studentId, {
    required String academicSession,
    required String term,
  }) {
    return _client.getBytes(
      '/results/report-card/pdf',
      query: {
        'studentId': studentId,
        'academicSession': academicSession,
        'term': term,
      },
    );
  }

  Future<List<ChildExamResult>> getChildExamResults(String studentId) async {
    final json = await _client.get<List<dynamic>>(
      '/cbt/exams/child-results',
      query: {'studentId': studentId},
    );
    return json
        .map((e) => ChildExamResult.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<int>> downloadExamResultPdf(
    String examId, {
    required String studentId,
  }) {
    return _client.getBytes(
      '/cbt/exams/$examId/child-result/pdf',
      query: {'studentId': studentId},
    );
  }
}

class ChildExamResult {
  final String examId;
  final String examAttemptId;
  final String examName;
  final String subjectName;
  final String teacherName;
  final DateTime date;
  final num score;
  final num totalMarks;
  final int percent;
  final String grade;

  const ChildExamResult({
    required this.examId,
    required this.examAttemptId,
    required this.examName,
    required this.subjectName,
    required this.teacherName,
    required this.date,
    required this.score,
    required this.totalMarks,
    required this.percent,
    required this.grade,
  });

  factory ChildExamResult.fromJson(Map<String, dynamic> json) {
    return ChildExamResult(
      examId: json['examId'] as String,
      examAttemptId: json['examAttemptId'] as String,
      examName: json['examName'] as String,
      subjectName: json['subjectName'] as String,
      teacherName: json['teacherName'] as String,
      date: DateTime.parse(json['date'] as String),
      score: json['score'] as num,
      totalMarks: json['totalMarks'] as num,
      percent: json['percent'] as int,
      grade: json['grade'] as String,
    );
  }
}

final parentAcademicsRepositoryProvider = Provider<ParentAcademicsRepository>((
  ref,
) {
  return ParentAcademicsRepository(ref.watch(apiClientProvider));
});

final childTimetableProvider = FutureProvider.autoDispose
    .family<List<StudentTimetableEntry>, String>((ref, studentId) {
      return ref
          .watch(parentAcademicsRepositoryProvider)
          .getChildTimetable(studentId);
    });

final childAssignmentsProvider = FutureProvider.autoDispose
    .family<List<StudentAssignment>, String>((ref, studentId) {
      return ref
          .watch(parentAcademicsRepositoryProvider)
          .getChildAssignments(studentId);
    });

final childReportCardProvider = FutureProvider.autoDispose
    .family<
      ReportCard,
      ({String studentId, String academicSession, String term})
    >((ref, args) {
      return ref
          .watch(parentAcademicsRepositoryProvider)
          .getChildReportCard(
            args.studentId,
            academicSession: args.academicSession,
            term: args.term,
          );
    });

final childExamResultsProvider = FutureProvider.autoDispose
    .family<List<ChildExamResult>, String>((ref, studentId) {
      return ref
          .watch(parentAcademicsRepositoryProvider)
          .getChildExamResults(studentId);
    });
