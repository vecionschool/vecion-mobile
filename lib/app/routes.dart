/// Central route path constants — screens navigate via these instead of
/// hardcoded strings, and app/router.dart maps them to actual screens.
class Routes {
  Routes._();

  /// The persona-appropriate landing screen for a given role — the single
  /// source of truth for "where does this user's Home live," used by both
  /// the router's redirect logic and any screen that needs a role-aware
  /// fallback (e.g. AppHeaderBar's back button with no back stack to pop).
  static String homeForRole(String? role) => switch (role) {
    'student' => studentHome,
    'parent' => parentHome,
    _ => home,
  };

  static const splash = '/';
  static const schoolSelect = '/school-select';
  static const login = '/login';
  static const accountSuspended = '/account-suspended';
  static const forgotPassword = '/forgot-password';
  static const biometricGate = '/biometric-gate';
  static const home = '/home';
  static const notifications = '/notifications';
  static const academics = '/academics';
  static const communication = '/communication';
  static const profile = '/profile';
  static const classes = '/classes';
  static const classOverview = '/classes/overview';
  static const classList = '/classes/list';
  static const classListRoster = '/classes/list/roster';
  static const markAttendance = '/attendance/mark';
  static const attendanceSuccess = '/attendance/success';

  static const assignmentCreate = '/academics/assignments/create';
  static const assignmentDetails = '/academics/assignments/details';
  static const gradeAssignmentSubmission = '/academics/assignments/grade';

  static const examCreate = '/academics/exams/create';
  static const examDetail = '/academics/exams/detail';
  static const examPreview = '/academics/exams/preview';
  static const examSentForReview = '/academics/exams/sent-for-review';
  static const gradeStudents = '/academics/exams/grade-students';
  static const gradeEssay = '/academics/exams/grade-essay';
  static const questionBank = '/academics/question-bank';

  static const conversationThread = '/communication/thread';
  static const newMessage = '/communication/new-message';
  static const announcementDetail = '/communication/announcement';
  static const newAnnouncement = '/communication/new-announcement';
  static const notificationSettings = '/communication/notification-settings';

  static const myInfo = '/profile/my-info';
  static const leave = '/profile/leave';
  static const leaveDetails = '/profile/leave/details';
  static const newLeaveRequest = '/profile/leave/new';
  static const downloadReports = '/profile/download-reports';

  static const gallery = '/profile/gallery';
  static const photoLightbox = '/profile/gallery/photo';
  static const settings = '/profile/settings';
  static const changePassword = '/profile/settings/change-password';

  static const preJoinLobby = '/online-class/lobby';

  // ---------- Student persona ----------
  static const studentHome = '/student/home';
  static const studentAcademics = '/student/academics';
  static const studentCommunication = '/student/communication';
  static const studentLearning = '/student/learning';
  static const studentProfile = '/student/profile';

  static const studentAssignmentSubmit = '/student/assignments/submit';
  static const studentExamStart = '/student/exams/start';
  static const studentExamQuestion = '/student/exams/question';

  static const studentQuizQuestion = '/student/learning/quiz/question';
  static const studentQuizResult = '/student/learning/quiz/result';
  static const studentPastQuestionPaper =
      '/student/learning/past-question-paper';
  static const studentOfTheWeek = '/student/academics/student-of-the-week';
  static const studentOfTheMonth = '/academics/student-of-the-month';

  // ---------- Parent persona ----------
  static const parentHome = '/parent/home';
  static const parentAcademics = '/parent/academics';
  static const parentFees = '/parent/fees';
  static const parentSchoolLife = '/parent/school-life';
  static const parentCommunication = '/parent/communication';
  static const parentGallery = '/parent/gallery';
  static const parentProfile = '/parent/profile';

  static const parentPayInvoice = '/parent/fees/pay-invoice';
  static const parentPaymentHistory = '/parent/fees/payment-history';
  static const parentPayFine = '/parent/school-life/pay-fine';

  // ---------- Shared: Student of the Week (also reached from Teacher) ----------
  static const rateBehavior = '/classes/rate-behavior';
}
