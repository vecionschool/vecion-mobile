import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../online_class/data/online_class_models.dart';
import '../../../online_class/data/online_class_repository.dart';
import 'past_questions_models.dart';
import 'quiz_models.dart';

class LearningRepository {
  final ApiClient _client;
  LearningRepository(this._client);

  Future<List<QuizSubject>> getQuizSubjects() async {
    final json = await _client.get<List<dynamic>>('/quizzes/subjects');
    return json
        .map((e) => QuizSubject.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<QuizSession> startQuiz(String subjectTag) async {
    final json = await _client.post<Map<String, dynamic>>(
      '/quizzes/start',
      body: {'subjectTag': subjectTag},
    );
    return QuizSession.fromJson(json);
  }

  Future<QuizResult> submitQuiz({
    required String subjectTag,
    required List<String> questionIds,
    required Map<String, String> answers,
    required DateTime startedAt,
  }) async {
    final json = await _client.post<Map<String, dynamic>>(
      '/quizzes/submit',
      body: {
        'subjectTag': subjectTag,
        'questionIds': questionIds,
        'answers': answers,
        'startedAt': startedAt.toUtc().toIso8601String(),
      },
    );
    return QuizResult.fromJson(json);
  }

  Future<List<LeaderboardEntry>> getLeaderboard(String subjectTag) async {
    final json = await _client.get<List<dynamic>>(
      '/quizzes/leaderboard',
      query: {'subjectTag': subjectTag},
    );
    return json
        .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// [studentId] is for parents: the linked child whose rank is returned
  /// (and highlighted). Students leave it out and get their own rank.
  Future<SchoolTopStudents> getSchoolTopStudents(
    String subjectTag, {
    String? studentId,
  }) async {
    final json = await _client.get<Map<String, dynamic>>(
      '/quizzes/leaderboard/my-school',
      query: {'subjectTag': subjectTag, 'studentId': ?studentId},
    );
    return SchoolTopStudents.fromJson(json);
  }

  Future<List<PastQuestionPaper>> listPastQuestionPapers({
    String? subjectTag,
    String? examBoard,
  }) async {
    final json = await _client.get<List<dynamic>>(
      '/past-questions/papers',
      query: {
        if (subjectTag != null) 'subjectTag': subjectTag,
        if (examBoard != null) 'examBoard': examBoard,
      },
    );
    return json
        .map((e) => PastQuestionPaper.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PastQuestionPaperDetail> getPastQuestionPaper(String paperId) async {
    final json = await _client.get<Map<String, dynamic>>(
      '/past-questions/papers/$paperId',
    );
    return PastQuestionPaperDetail.fromJson(json);
  }
}

final learningRepositoryProvider = Provider<LearningRepository>((ref) {
  return LearningRepository(ref.watch(apiClientProvider));
});

final quizSubjectsProvider = FutureProvider.autoDispose<List<QuizSubject>>((
  ref,
) {
  return ref.watch(learningRepositoryProvider).getQuizSubjects();
});

final pastQuestionPapersProvider =
    FutureProvider.autoDispose<List<PastQuestionPaper>>((ref) {
      return ref.watch(learningRepositoryProvider).listPastQuestionPapers();
    });

/// Feeds the Learning tab's Live sub-tab, keyed by classId.
final classroomSessionsForClassProvider = FutureProvider.autoDispose
    .family<List<ClassroomSessionInfo>, String>((ref, classId) {
      return ref
          .watch(onlineClassRepositoryProvider)
          .listSessionsForClass(classId);
    });
