/// `GET /parents/me/attention`'s response — what needs the parent's action
/// right now, across every linked child.
class AttentionItems {
  final int overdueFeesCount;
  final double outstandingFeesAmount;
  final int newResults;
  final int attendanceIssues;
  final int announcements;
  final int achievements;
  final int total;

  const AttentionItems({
    required this.overdueFeesCount,
    required this.outstandingFeesAmount,
    required this.newResults,
    required this.attendanceIssues,
    required this.announcements,
    required this.achievements,
    required this.total,
  });

  factory AttentionItems.fromJson(Map<String, dynamic> json) {
    final fees = json['outstandingFees'] as Map<String, dynamic>? ?? const {};
    return AttentionItems(
      overdueFeesCount: fees['count'] as int? ?? 0,
      outstandingFeesAmount: double.tryParse(fees['amount'].toString()) ?? 0,
      newResults: json['newResults'] as int? ?? 0,
      attendanceIssues: json['attendanceIssues'] as int? ?? 0,
      announcements: json['announcements'] as int? ?? 0,
      achievements: json['achievements'] as int? ?? 0,
      total: json['total'] as int? ?? 0,
    );
  }
}

/// One row from `GET /parents/me/children`.
class ParentChild {
  final String studentId;
  final String firstName;
  final String lastName;
  final String admissionNumber;
  final String? classId;
  final String? className;
  final String? photoUrl;
  final String status; // active | transferred | graduated | withdrawn

  const ParentChild({
    required this.studentId,
    required this.firstName,
    required this.lastName,
    required this.admissionNumber,
    required this.classId,
    required this.className,
    this.photoUrl,
    this.status = 'active',
  });

  String get fullName => '$firstName $lastName';

  /// Mirrors the backend's `Student.status` values — "ENROLLED" is the
  /// display label for "active", matching every other status verbatim.
  String get statusLabel =>
      status == 'active' ? 'ENROLLED' : status.toUpperCase();

  factory ParentChild.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>?;
    return ParentChild(
      studentId: json['id'] as String,
      firstName: user?['firstName'] as String? ?? '',
      lastName: user?['lastName'] as String? ?? '',
      admissionNumber: json['admissionNumber'] as String? ?? '',
      classId: json['classId'] as String?,
      className: schoolClass?['name'] as String?,
      photoUrl: json['photoUrl'] as String?,
      status: json['status'] as String? ?? 'active',
    );
  }
}
