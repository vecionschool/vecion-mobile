/// One subject+class pairing this staff member teaches, as returned inside
/// `GET /staff/me`'s `subjectAssignments` list.
class StaffSubjectAssignment {
  final String subject;
  final String className;

  const StaffSubjectAssignment({required this.subject, required this.className});

  factory StaffSubjectAssignment.fromJson(Map<String, dynamic> json) {
    return StaffSubjectAssignment(
      subject: json['subject'] as String,
      className: json['class'] as String,
    );
  }
}

/// Mirrors the shape returned by `GET /staff/me`.
class MyStaffProfile {
  final String staffId;
  final String? designation;
  final String? qualification;
  final String? department;
  final String employmentType;
  final String? dateJoined;
  final int leaveBalance;
  final String status;
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String role;
  final List<StaffSubjectAssignment> subjectAssignments;
  final String? gender;
  final String? dateOfBirth;
  final String? homeAddress;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? emergencyContactRelationship;

  const MyStaffProfile({
    required this.staffId,
    required this.designation,
    required this.qualification,
    required this.department,
    required this.employmentType,
    required this.dateJoined,
    required this.leaveBalance,
    required this.status,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.role,
    required this.subjectAssignments,
    required this.gender,
    required this.dateOfBirth,
    required this.homeAddress,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.emergencyContactRelationship,
  });

  factory MyStaffProfile.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    final assignments = (json['subjectAssignments'] as List<dynamic>? ?? [])
        .map((e) => StaffSubjectAssignment.fromJson(e as Map<String, dynamic>))
        .toList();
    return MyStaffProfile(
      staffId: json['staffId'] as String,
      designation: json['designation'] as String?,
      qualification: json['qualification'] as String?,
      department: json['department'] as String?,
      employmentType: json['employmentType'] as String,
      dateJoined: json['dateJoined'] as String?,
      leaveBalance: json['leaveBalance'] as int,
      status: json['status'] as String,
      firstName: user['firstName'] as String,
      lastName: user['lastName'] as String,
      email: user['email'] as String,
      phone: user['phone'] as String?,
      role: user['role'] as String,
      subjectAssignments: assignments,
      gender: json['gender'] as String?,
      dateOfBirth: json['dateOfBirth'] as String?,
      homeAddress: json['homeAddress'] as String?,
      emergencyContactName: json['emergencyContactName'] as String?,
      emergencyContactPhone: json['emergencyContactPhone'] as String?,
      emergencyContactRelationship: json['emergencyContactRelationship'] as String?,
    );
  }

  String get fullName => '$firstName $lastName';

  List<String> get assignedClassNames =>
      subjectAssignments.map((a) => a.className).toSet().toList()..sort();

  List<String> get subjectsTaught =>
      subjectAssignments.map((a) => a.subject).toSet().toList()..sort();

  int? get yearsOfExperience {
    final joined = dateJoined;
    if (joined == null) return null;
    final joinedDate = DateTime.tryParse(joined);
    if (joinedDate == null) return null;
    final now = DateTime.now();
    var years = now.year - joinedDate.year;
    final joinedAnniversaryPassed = now.month > joinedDate.month ||
        (now.month == joinedDate.month && now.day >= joinedDate.day);
    if (!joinedAnniversaryPassed) years -= 1;
    return years < 0 ? 0 : years;
  }

  String get employmentTypeLabel {
    switch (employmentType) {
      case 'internal':
        return 'Full-Time';
      case 'external':
        return 'Part-Time';
      default:
        return employmentType;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'active':
        return 'Active';
      case 'on_leave':
        return 'On Leave';
      case 'terminated':
        return 'Terminated';
      default:
        return status;
    }
  }
}

/// One row from `GET /staff/leave` — used for both the Leave list and
/// Leave Details (no separate detail endpoint; the list item is passed
/// straight through via router `extra`).
class LeaveRequestItem {
  final String id;
  final String? leaveType;
  final String startDate;
  final String endDate;
  final String? reason;
  final String status;
  final String? reviewNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LeaveRequestItem({
    required this.id,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.status,
    required this.reviewNote,
    required this.createdAt,
    required this.updatedAt,
  });

  factory LeaveRequestItem.fromJson(Map<String, dynamic> json) {
    return LeaveRequestItem(
      id: json['id'] as String,
      leaveType: json['leaveType'] as String?,
      startDate: json['startDate'] as String,
      endDate: json['endDate'] as String,
      reason: json['reason'] as String?,
      status: json['status'] as String,
      reviewNote: json['reviewNote'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  String get typeLabel {
    switch (leaveType) {
      case 'annual':
        return 'Annual Leave';
      case 'sick':
        return 'Sick Leave';
      case 'casual':
        return 'Casual Leave';
      case null:
        return 'Leave';
      default:
        return leaveType!;
    }
  }

  int get durationDays {
    final start = DateTime.parse(startDate);
    final end = DateTime.parse(endDate);
    return end.difference(start).inDays + 1;
  }
}

/// A pending/reviewed self-service phone-change request, from
/// `GET /staff/profile-edit-requests`. Only `status` matters to mobile —
/// enough to decide whether "Edit Info" should show as already requested.
class ProfileEditRequestItem {
  final String id;
  final String status;

  const ProfileEditRequestItem({required this.id, required this.status});

  factory ProfileEditRequestItem.fromJson(Map<String, dynamic> json) {
    return ProfileEditRequestItem(
      id: json['id'] as String,
      status: json['status'] as String,
    );
  }
}
