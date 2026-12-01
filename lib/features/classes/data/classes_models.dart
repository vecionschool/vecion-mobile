/// One subject+class pairing this teacher teaches — mirrors
/// `TeachersService.getMyAssignments`'s response shape.
class TeacherAssignment {
  final String id;
  final String classId;
  final String className;
  final String subjectId;
  final String subjectName;

  const TeacherAssignment({
    required this.id,
    required this.classId,
    required this.className,
    required this.subjectId,
    required this.subjectName,
  });

  /// "JSS 1" -> "JSS", "SS 1" -> "SSS" (bucket key kept as "SSS" for the
  /// existing "Senior secondary" grouping call sites, even though the
  /// actual class-name prefix here is "SS" — real class names in this app
  /// are "JSS 1"/"JSS 2"/"SS 1"/"SS 2", not "SSS 1"/"SSS 2" as originally
  /// assumed, which meant SS 1/SS 2 previously fell through to "Other".
  String get level {
    final upper = className.toUpperCase();
    if (upper.startsWith('JSS')) return 'JSS';
    if (upper.startsWith('SS')) return 'SSS';
    return 'Other';
  }

  factory TeacherAssignment.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>;
    final schoolClass = json['class'] as Map<String, dynamic>;
    return TeacherAssignment(
      id: json['id'] as String,
      classId: json['classId'] as String,
      className: schoolClass['name'] as String,
      subjectId: json['subjectId'] as String,
      subjectName: subject['name'] as String,
    );
  }
}

/// A student row as returned by `GET /students?classId=`.
class RosterStudent {
  final String id;
  final String admissionNumber;
  final String firstName;
  final String lastName;

  const RosterStudent({
    required this.id,
    required this.admissionNumber,
    required this.firstName,
    required this.lastName,
  });

  String get fullName => '$firstName $lastName';

  factory RosterStudent.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return RosterStudent(
      id: json['id'] as String,
      admissionNumber: json['admissionNumber'] as String,
      firstName: user['firstName'] as String,
      lastName: user['lastName'] as String,
    );
  }
}

/// A single parent/guardian linked to a student — mirrors
/// `StudentsService.getLinkedParents`'s response shape.
class LinkedParent {
  final String name;
  final String? email;
  final String? phone;
  final String relationship;

  const LinkedParent({required this.name, this.email, this.phone, required this.relationship});

  factory LinkedParent.fromJson(Map<String, dynamic> json) {
    return LinkedParent(
      name: json['name'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      relationship: json['relationship'] as String,
    );
  }
}

/// Full student detail as returned by `GET /students/:id` — mirrors
/// `StudentsService.findOne`'s response shape (only the fields the
/// student-profile bottom sheet needs).
class StudentDetail {
  final String id;
  final String admissionNumber;
  final String fullName;
  final bool isActive;
  final String? dateOfBirth;
  final String? gender;
  final String? admissionDate;
  final String? bloodGroup;
  final String? nationality;
  final String? religion;
  final String? house;
  final List<String> clubs;
  final String? className;
  final String? classTeacherName;
  final List<LinkedParent> parents;

  const StudentDetail({
    required this.id,
    required this.admissionNumber,
    required this.fullName,
    required this.isActive,
    this.dateOfBirth,
    this.gender,
    this.admissionDate,
    this.bloodGroup,
    this.nationality,
    this.religion,
    this.house,
    required this.clubs,
    this.className,
    this.classTeacherName,
    required this.parents,
  });

  factory StudentDetail.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>?;
    final classTeacher = schoolClass?['classTeacher'] as Map<String, dynamic>?;
    return StudentDetail(
      id: json['id'] as String,
      admissionNumber: json['admissionNumber'] as String,
      fullName: '${user['firstName']} ${user['lastName']}',
      isActive: user['isActive'] as bool? ?? true,
      dateOfBirth: json['dateOfBirth'] as String?,
      gender: json['gender'] as String?,
      admissionDate: json['admissionDate'] as String?,
      bloodGroup: json['bloodGroup'] as String?,
      nationality: json['nationality'] as String?,
      religion: json['religion'] as String?,
      house: json['house'] as String?,
      clubs: (json['clubs'] as List<dynamic>? ?? []).cast<String>(),
      className: schoolClass?['name'] as String?,
      classTeacherName: classTeacher != null ? '${classTeacher['firstName']} ${classTeacher['lastName']}' : null,
      parents: (json['parents'] as List<dynamic>? ?? [])
          .map((e) => LinkedParent.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
