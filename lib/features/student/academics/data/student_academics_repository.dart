import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import 'student_academics_models.dart';

class StudentAcademicsRepository {
  final ApiClient _client;
  StudentAcademicsRepository(this._client);

  Future<List<SubjectTeacher>> getMySubjectTeachers() async {
    final json = await _client.get<List<dynamic>>('/students/me/subject-teachers');
    return json.map((e) => SubjectTeacher.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<StudentAssignment>> getMyAssignments() async {
    final json = await _client.get<List<dynamic>>('/assignments/me');
    return json.map((e) => StudentAssignment.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> submitAssignment(String assignmentId, List<String> filePaths) async {
    final form = FormData.fromMap({
      'files': [
        for (final path in filePaths) await MultipartFile.fromFile(path, filename: path.split('/').last),
      ],
    });
    await _client.post('/assignments/$assignmentId/submissions', body: form);
  }

  Future<List<StudentExam>> getMyExams() async {
    final json = await _client.get<List<dynamic>>('/cbt/exams/me');
    return json.map((e) => StudentExam.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ExamAttemptView> startExamAttempt(String examId) async {
    final json = await _client.post<Map<String, dynamic>>('/cbt/exams/$examId/start');
    return ExamAttemptView.fromJson(json);
  }

  Future<void> saveExamAnswer(String attemptId, {required String questionId, String? answerText, bool? isFlagged}) {
    return _client.patch('/cbt/attempts/$attemptId/answer', body: {
      'questionId': questionId,
      if (answerText != null) 'answerText': answerText,
      if (isFlagged != null) 'isFlagged': isFlagged,
    });
  }

  Future<ExamSubmitResult> submitExamAttempt(String attemptId, Map<String, String> answers) async {
    final json = await _client.post<Map<String, dynamic>>('/cbt/attempts/$attemptId/submit', body: {
      'answers': answers.entries.map((e) => {'questionId': e.key, 'answerText': e.value}).toList(),
    });
    return ExamSubmitResult.fromJson(json);
  }

  Future<ReportCard> getReportCard({required String academicSession, required String term}) async {
    final json = await _client.get<Map<String, dynamic>>('/results/report-card', query: {
      'academicSession': academicSession,
      'term': term,
    });
    return ReportCard.fromJson(json);
  }

  Future<List<int>> downloadReportCardPdf({required String academicSession, required String term}) {
    return _client.getBytes('/results/report-card/pdf', query: {
      'academicSession': academicSession,
      'term': term,
    });
  }
}

final studentAcademicsRepositoryProvider = Provider<StudentAcademicsRepository>((ref) {
  return StudentAcademicsRepository(ref.watch(apiClientProvider));
});

final mySubjectTeachersProvider = FutureProvider.autoDispose<List<SubjectTeacher>>((ref) {
  return ref.watch(studentAcademicsRepositoryProvider).getMySubjectTeachers();
});

final myAssignmentsAsStudentProvider = FutureProvider.autoDispose<List<StudentAssignment>>((ref) {
  return ref.watch(studentAcademicsRepositoryProvider).getMyAssignments();
});

final myExamsProvider = FutureProvider.autoDispose<List<StudentExam>>((ref) {
  return ref.watch(studentAcademicsRepositoryProvider).getMyExams();
});
