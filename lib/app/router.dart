import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api/api_client.dart';
import '../core/storage/biometric_settings.dart';
import '../core/storage/school_storage.dart';
import '../features/academics/presentation/academics_screen.dart';
import '../features/assignments/presentation/assignment_details_screen.dart';
import '../features/assignments/presentation/create_assignment_screen.dart';
import '../features/assignments/presentation/grade_assignment_submission_screen.dart';
import '../features/attendance/presentation/attendance_success_screen.dart';
import '../features/attendance/presentation/mark_attendance_screen.dart';
import '../features/auth/data/auth_controller.dart';
import '../features/auth/presentation/account_suspended_screen.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/biometric_gate_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/classes/presentation/class_list_roster_screen.dart';
import '../features/classes/presentation/class_list_screen.dart';
import '../features/classes/presentation/class_overview_screen.dart';
import '../features/classes/presentation/classes_screen.dart';
import '../features/communication/presentation/announcement_detail_screen.dart';
import '../features/communication/presentation/communication_screen.dart';
import '../features/communication/presentation/conversation_thread_screen.dart';
import '../features/communication/presentation/new_announcement_screen.dart';
import '../features/communication/presentation/new_message_screen.dart';
import '../features/notifications/presentation/notification_settings_screen.dart';
import '../features/exams/data/exams_models.dart';
import '../features/exams/presentation/create_exam_screen.dart';
import '../features/exams/presentation/question_bank_screen.dart';
import '../features/exams/presentation/exam_preview_screen.dart';
import '../features/exams/presentation/exam_sent_for_review_screen.dart';
import '../features/exams/presentation/grade_essay_screen.dart';
import '../features/exams/presentation/grade_students_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/gallery/data/gallery_models.dart';
import '../features/gallery/presentation/gallery_screen.dart';
import '../shared/widgets/parent_bottom_nav.dart';
import '../features/gallery/presentation/photo_lightbox_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/online_class/data/online_class_models.dart';
import '../features/online_class/presentation/pre_join_lobby_screen.dart';
import '../features/profile/data/profile_models.dart';
import '../features/profile/presentation/download_reports_screen.dart';
import '../features/profile/presentation/leave_detail_screen.dart';
import '../features/profile/presentation/leave_screen.dart';
import '../features/profile/presentation/my_info_screen.dart';
import '../features/profile/presentation/new_leave_request_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/settings/presentation/change_password_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/school_select/presentation/school_select_screen.dart';
import '../features/student/academics/data/student_academics_models.dart';
import '../features/student/academics/presentation/assignment_submit_screen.dart';
import '../features/student/academics/presentation/exam_question_screen.dart';
import '../features/student/academics/presentation/exam_start_screen.dart';
import '../features/student/academics/presentation/student_academics_screen.dart';
import '../features/student/communication/presentation/student_communication_screen.dart';
import '../features/student/home/presentation/student_home_screen.dart';
import '../features/student/learning/data/quiz_models.dart';
import '../features/student/learning/presentation/past_question_paper_screen.dart';
import '../features/student/learning/presentation/quiz_question_screen.dart';
import '../features/student/learning/presentation/quiz_result_screen.dart';
import '../features/student/learning/presentation/student_learning_screen.dart';
import '../features/student/profile/presentation/student_profile_screen.dart';
import '../features/classes/presentation/rate_behavior_screen.dart';
import '../features/parent/academics/presentation/parent_academics_screen.dart';
import '../features/parent/communication/presentation/parent_communication_screen.dart';
import '../features/parent/fees/data/parent_fees_models.dart';
import '../features/parent/fees/presentation/parent_fees_screen.dart';
import '../features/parent/fees/presentation/pay_invoice_screen.dart';
import '../features/parent/fees/presentation/payment_history_screen.dart';
import '../features/parent/home/presentation/parent_home_screen.dart';
import '../features/parent/profile/presentation/parent_profile_screen.dart';
import '../features/parent/school_life/data/parent_school_life_models.dart';
import '../features/parent/school_life/presentation/parent_school_life_screen.dart';
import '../features/parent/school_life/presentation/pay_fine_screen.dart';
import '../features/shared/student_recognition/presentation/student_of_the_week_screen.dart';
import 'router_refresh.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: ref.watch(routerRefreshProvider),
    redirect: (context, state) {
      final school = ref.read(selectedSchoolProvider);
      final authState = ref.read(authControllerProvider);
      final loc = state.matchedLocation;

      if (authState.isLoading) return null;

      if (school == null) {
        return loc == Routes.schoolSelect ? null : Routes.schoolSelect;
      }

      if (ref.read(accountSuspendedProvider)) {
        return loc == Routes.accountSuspended ? null : Routes.accountSuspended;
      }

      final user = authState.value;
      const authRoutes = {Routes.login, Routes.forgotPassword};

      if (user == null) {
        return authRoutes.contains(loc) ? null : Routes.login;
      }

      final biometricEnabled = ref.read(biometricEnabledProvider);
      final unlocked = ref.read(appUnlockedProvider);
      if (biometricEnabled && !unlocked) {
        return loc == Routes.biometricGate ? null : Routes.biometricGate;
      }

      final homeForRole = Routes.homeForRole(user.role);
      if (loc == Routes.splash ||
          loc == Routes.schoolSelect ||
          loc == Routes.biometricGate ||
          loc == Routes.accountSuspended ||
          authRoutes.contains(loc)) {
        return homeForRole;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const _SplashScreen(),
      ),
      GoRoute(
        path: Routes.schoolSelect,
        builder: (context, state) => const SchoolSelectScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: Routes.biometricGate,
        builder: (context, state) => const BiometricGateScreen(),
      ),
      GoRoute(
        path: Routes.accountSuspended,
        builder: (context, state) => const AccountSuspendedScreen(),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: Routes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: Routes.academics,
        builder: (context, state) => const AcademicsScreen(),
      ),
      GoRoute(
        path: Routes.communication,
        builder: (context, state) =>
            CommunicationScreen(initialTabIndex: state.extra as int? ?? 0),
      ),
      GoRoute(
        path: Routes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: Routes.classes,
        builder: (context, state) => const ClassesScreen(),
      ),
      GoRoute(
        path: Routes.classList,
        builder: (context, state) => const ClassListScreen(),
      ),
      GoRoute(
        path: Routes.classListRoster,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ClassListRosterScreen(
            classId: extra['classId'] as String,
            className: extra['className'] as String,
            levelLabel: extra['levelLabel'] as String? ?? '',
          );
        },
      ),
      GoRoute(
        path: Routes.classOverview,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ClassOverviewScreen(
            classId: extra['classId'] as String,
            className: extra['className'] as String,
            subjectId: extra['subjectId'] as String,
            subjectName: extra['subjectName'] as String,
            room: extra['room'] as String?,
          );
        },
      ),
      GoRoute(
        path: Routes.markAttendance,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return MarkAttendanceScreen(
            classId: extra['classId'] as String,
            className: extra['className'] as String,
            subjectId: extra['subjectId'] as String,
            subjectName: extra['subjectName'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.attendanceSuccess,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return AttendanceSuccessScreen(
            className: extra['className'] as String,
            total: extra['total'] as int,
          );
        },
      ),
      GoRoute(
        path: Routes.assignmentCreate,
        builder: (context, state) => const CreateAssignmentScreen(),
      ),
      GoRoute(
        path: Routes.assignmentDetails,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return AssignmentDetailsScreen(
            assignmentId: extra['assignmentId'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.gradeAssignmentSubmission,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return GradeAssignmentSubmissionScreen(
            assignmentId: extra['assignmentId'] as String,
            submissionId: extra['submissionId'] as String,
            studentName: extra['studentName'] as String,
            admissionNumber: extra['admissionNumber'] as String,
            maxScore: extra['maxScore'] as int,
            existingScore: extra['existingScore'] as double?,
            existingFeedback: extra['existingFeedback'] as String?,
          );
        },
      ),
      GoRoute(
        path: Routes.examCreate,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return CreateExamScreen(
            existingExam: extra?['existingExam'] as ExamDetail?,
          );
        },
      ),
      GoRoute(
        path: Routes.examDetail,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ExamDetailPreviewScreen(examId: extra['examId'] as String);
        },
      ),
      GoRoute(
        path: Routes.questionBank,
        builder: (context, state) => const QuestionBankScreen(),
      ),
      GoRoute(
        path: Routes.examPreview,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ExamPreviewScreen(
            draft: extra['draft'] as ExamDraft,
            onSend: extra['onSend'] as Future<void> Function(),
          );
        },
      ),
      GoRoute(
        path: Routes.examSentForReview,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ExamSentForReviewScreen(examName: extra['examName'] as String);
        },
      ),
      GoRoute(
        path: Routes.gradeStudents,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return GradeStudentsScreen(
            examId: extra['examId'] as String,
            examName: extra['examName'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.gradeEssay,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return GradeEssayScreen(
            examId: extra['examId'] as String,
            studentName: extra['studentName'] as String,
            admissionNumber: extra['admissionNumber'] as String,
            totalScore: extra['totalScore'] as double?,
            totalPossible: extra['totalPossible'] as int,
            answers: extra['answers'] as List<UngradedEssayAnswer>,
          );
        },
      ),
      GoRoute(
        path: Routes.conversationThread,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ConversationThreadScreen(
            userId: extra['userId'] as String,
            name: extra['name'] as String,
            roleLabel: extra['roleLabel'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.newMessage,
        builder: (context, state) => const NewMessageScreen(),
      ),
      GoRoute(
        path: Routes.newAnnouncement,
        builder: (context, state) => const NewAnnouncementScreen(),
      ),
      GoRoute(
        path: Routes.notificationSettings,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: Routes.announcementDetail,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return AnnouncementDetailScreen(
            announcementId: extra['announcementId'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.myInfo,
        builder: (context, state) => const MyInfoScreen(),
      ),
      GoRoute(
        path: Routes.leave,
        builder: (context, state) => const LeaveScreen(),
      ),
      GoRoute(
        path: Routes.leaveDetails,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return LeaveDetailScreen(
            leaveRequest: extra['leaveRequest'] as LeaveRequestItem,
          );
        },
      ),
      GoRoute(
        path: Routes.newLeaveRequest,
        builder: (context, state) => const NewLeaveRequestScreen(),
      ),
      GoRoute(
        path: Routes.downloadReports,
        builder: (context, state) => const DownloadReportsScreen(),
      ),
      GoRoute(
        path: Routes.gallery,
        builder: (context, state) => const GalleryScreen(),
      ),
      GoRoute(
        path: Routes.photoLightbox,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PhotoLightboxScreen(photo: extra['photo'] as GalleryPhoto);
        },
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: Routes.changePassword,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: Routes.preJoinLobby,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PreJoinLobbyScreen(
            session: extra['session'] as ClassroomSessionInfo,
            title: extra['title'] as String,
            className: extra['className'] as String,
          );
        },
      ),

      // ---------- Student persona ----------
      GoRoute(
        path: Routes.studentHome,
        builder: (context, state) => const StudentHomeScreen(),
      ),
      GoRoute(
        path: Routes.studentAcademics,
        builder: (context, state) => const StudentAcademicsScreen(),
      ),
      GoRoute(
        path: Routes.studentCommunication,
        builder: (context, state) => const StudentCommunicationScreen(),
      ),
      GoRoute(
        path: Routes.studentLearning,
        builder: (context, state) => StudentLearningScreen(
          // Keyed so "/student/learning?tab=quiz" re-opens on that tab even
          // when the Learning screen is already showing.
          key: ValueKey(state.uri.queryParameters['tab']),
          initialTab: state.uri.queryParameters['tab'],
        ),
      ),
      GoRoute(
        path: Routes.studentProfile,
        builder: (context, state) => const StudentProfileScreen(),
      ),
      GoRoute(
        path: Routes.studentAssignmentSubmit,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return AssignmentSubmitScreen(
            assignment: extra['assignment'] as StudentAssignment,
          );
        },
      ),
      GoRoute(
        path: Routes.studentExamStart,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ExamStartScreen(exam: extra['exam'] as StudentExam);
        },
      ),
      GoRoute(
        path: Routes.studentExamQuestion,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ExamQuestionScreen(
            exam: extra['exam'] as StudentExam,
            attempt: extra['attempt'] as ExamAttemptView,
          );
        },
      ),
      GoRoute(
        path: Routes.studentQuizQuestion,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return QuizQuestionScreen(session: extra['session'] as QuizSession);
        },
      ),
      GoRoute(
        path: Routes.studentQuizResult,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return QuizResultScreen(
            result: extra['result'] as QuizResult,
            subjectTag: extra['subjectTag'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.studentPastQuestionPaper,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PastQuestionPaperScreen(
            paperId: extra['paperId'] as String,
            title: extra['title'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.studentOfTheWeek,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return StudentOfTheWeekScreen(
            classId: extra['classId'] as String,
            className: extra['className'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.studentOfTheMonth,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return StudentOfTheMonthScreen(
            classId: extra['classId'] as String,
            className: extra['className'] as String,
          );
        },
      ),

      // ---------- Shared: Teacher-side behavior rating ----------
      GoRoute(
        path: Routes.rateBehavior,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return RateBehaviorScreen(
            classId: extra['classId'] as String,
            className: extra['className'] as String,
          );
        },
      ),

      // ---------- Parent persona ----------
      GoRoute(
        path: Routes.parentHome,
        builder: (context, state) => const ParentHomeScreen(),
      ),
      GoRoute(
        path: Routes.parentAcademics,
        builder: (context, state) =>
            ParentAcademicsScreen(initialTabIndex: state.extra as int? ?? 0),
      ),
      GoRoute(
        path: Routes.parentFees,
        builder: (context, state) => const ParentFeesScreen(),
      ),
      GoRoute(
        path: Routes.parentSchoolLife,
        builder: (context, state) => const ParentSchoolLifeScreen(),
      ),
      GoRoute(
        path: Routes.parentCommunication,
        builder: (context, state) =>
            ParentCommunicationScreen(initialTabIndex: state.extra as int? ?? 0),
      ),
      GoRoute(
        path: Routes.parentGallery,
        builder: (context, state) => const GalleryScreen(
          bottomNavigationBar: ParentBottomNav(current: ParentTab.gallery),
        ),
      ),
      GoRoute(
        path: Routes.parentProfile,
        builder: (context, state) => const ParentProfileScreen(),
      ),
      GoRoute(
        path: Routes.parentPayInvoice,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PayInvoiceScreen(
            invoice: extra['invoice'] as ChildInvoice,
            studentId: extra['studentId'] as String,
          );
        },
      ),
      GoRoute(
        path: Routes.parentPaymentHistory,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PaymentHistoryScreen(studentId: extra['studentId'] as String);
        },
      ),
      GoRoute(
        path: Routes.parentPayFine,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PayFineScreen(
            studentId: extra['studentId'] as String,
            records: extra['records'] as List<LibraryBorrowRecord>,
            total: extra['total'] as double,
          );
        },
      ),
    ],
  );
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
