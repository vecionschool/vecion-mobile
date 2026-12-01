import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import 'exams_models.dart';

class ExamsRepository {
  final ApiClient _client;
  ExamsRepository(this._client);

  Future<List<ExamSummary>> getMyExams() async {
    final json = await _client.get<List<dynamic>>('/cbt/exams/mine');
    return json.map((e) => ExamSummary.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<QuestionBankItem>> getQuestions(String subjectId) async {
    final json = await _client.get<List<dynamic>>('/cbt/questions', query: {'subjectId': subjectId});
    return json.map((e) => QuestionBankItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<QuestionBankItem> createQuestion({
    required String subjectId,
    required QuestionType type,
    required String text,
    List<String>? options,
    String? correctAnswer,
    int marks = 1,
    QuestionDifficulty difficulty = QuestionDifficulty.medium,
    String? topic,
  }) async {
    final json = await _client.post<Map<String, dynamic>>(
      '/cbt/questions',
      body: {
        'subjectId': subjectId,
        'type': questionTypeToApiString(type),
        'text': text,
        if (options != null) 'options': options,
        if (correctAnswer != null) 'correctAnswer': correctAnswer,
        'marks': marks,
        'difficulty': difficultyToApiString(difficulty),
        if (topic != null && topic.isNotEmpty) 'topic': topic,
      },
    );
    return QuestionBankItem.fromJson(json);
  }

  Future<QuestionBankItem> updateQuestion({
    required String questionId,
    required String subjectId,
    required QuestionType type,
    required String text,
    List<String>? options,
    String? correctAnswer,
    int marks = 1,
    QuestionDifficulty difficulty = QuestionDifficulty.medium,
    String? topic,
  }) async {
    final json = await _client.patch<Map<String, dynamic>>(
      '/cbt/questions/$questionId',
      body: {
        'subjectId': subjectId,
        'type': questionTypeToApiString(type),
        'text': text,
        if (options != null) 'options': options,
        if (correctAnswer != null) 'correctAnswer': correctAnswer,
        'marks': marks,
        'difficulty': difficultyToApiString(difficulty),
        if (topic != null && topic.isNotEmpty) 'topic': topic,
      },
    );
    return QuestionBankItem.fromJson(json);
  }

  Future<void> deleteQuestion(String questionId) {
    return _client.delete('/cbt/questions/$questionId');
  }

  Future<String> createExam(ExamDraft draft) async {
    final json = await _client.post<Map<String, dynamic>>(
      '/cbt/exams',
      body: {
        'name': draft.name,
        'classId': draft.classId,
        'subjectId': draft.subjectId,
        'durationMinutes': draft.durationMinutes,
        'startTime': draft.startTime.toUtc().toIso8601String(),
        'endTime': draft.endTime.toUtc().toIso8601String(),
        'examQuestions': draft.questions.map((q) => q.toJson()).toList(),
        'academicSession': draft.academicSession,
        'term': draft.term,
        if (draft.instructions != null && draft.instructions!.isNotEmpty) 'instructions': draft.instructions,
        if (draft.targetStudentIds != null && draft.targetStudentIds!.isNotEmpty)
          'targetStudentIds': draft.targetStudentIds,
      },
    );
    return json['id'] as String;
  }

  Future<ExamDetail> getExamDetail(String examId) async {
    final json = await _client.get<Map<String, dynamic>>('/cbt/exams/$examId');
    return ExamDetail.fromJson(json);
  }

  Future<void> updateExam(String examId, ExamDraft draft) {
    return _client.patch(
      '/cbt/exams/$examId',
      body: {
        'name': draft.name,
        'durationMinutes': draft.durationMinutes,
        'startTime': draft.startTime.toUtc().toIso8601String(),
        'endTime': draft.endTime.toUtc().toIso8601String(),
        'examQuestions': draft.questions.map((q) => q.toJson()).toList(),
        if (draft.instructions != null && draft.instructions!.isNotEmpty) 'instructions': draft.instructions,
        if (draft.targetStudentIds != null && draft.targetStudentIds!.isNotEmpty)
          'targetStudentIds': draft.targetStudentIds,
      },
    );
  }

  Future<void> sendForReview(String examId) {
    return _client.patch('/cbt/exams/$examId/send-for-review');
  }

  Future<void> deleteExam(String examId) {
    return _client.delete('/cbt/exams/$examId');
  }

  Future<List<ExamAttemptResult>> getAttempts(String examId) async {
    final json = await _client.get<List<dynamic>>('/cbt/exams/$examId/attempts');
    return json.map((e) => ExamAttemptResult.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<UngradedEssayAnswer>> getUngradedEssays(String examId) async {
    final json = await _client.get<List<dynamic>>('/cbt/exams/$examId/ungraded-essays');
    return json.map((e) => UngradedEssayAnswer.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> gradeEssayAnswer(String answerId, {required int marksAwarded, String? comment}) {
    return _client.patch(
      '/cbt/answers/$answerId/grade',
      body: {'marksAwarded': marksAwarded, if (comment != null && comment.isNotEmpty) 'comment': comment},
    );
  }
}

final examsRepositoryProvider = Provider<ExamsRepository>((ref) {
  return ExamsRepository(ref.watch(apiClientProvider));
});

final myExamsListProvider = FutureProvider.autoDispose<List<ExamSummary>>((ref) {
  return ref.watch(examsRepositoryProvider).getMyExams();
});

final examAttemptsProvider = FutureProvider.autoDispose.family<List<ExamAttemptResult>, String>((ref, examId) {
  return ref.watch(examsRepositoryProvider).getAttempts(examId);
});

final questionsProvider = FutureProvider.autoDispose.family<List<QuestionBankItem>, String>((ref, subjectId) {
  return ref.watch(examsRepositoryProvider).getQuestions(subjectId);
});

final ungradedEssaysProvider = FutureProvider.autoDispose.family<List<UngradedEssayAnswer>, String>((ref, examId) {
  return ref.watch(examsRepositoryProvider).getUngradedEssays(examId);
});

final examDetailProvider = FutureProvider.autoDispose.family<ExamDetail, String>((ref, examId) {
  return ref.watch(examsRepositoryProvider).getExamDetail(examId);
});
