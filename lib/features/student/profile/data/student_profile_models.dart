class LinkedParent {
  final String name;
  final String relationship;
  final String? email;
  final String? phone;

  const LinkedParent({required this.name, required this.relationship, required this.email, required this.phone});

  factory LinkedParent.fromJson(Map<String, dynamic> json) {
    return LinkedParent(
      name: json['name'] as String,
      relationship: json['relationship'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
    );
  }
}

/// `GET /students/me`'s response.
class MyStudentProfile {
  final String id;
  final String? classId;
  final String admissionNumber;
  final String? dateOfBirth;
  final String? gender;
  final String? bloodGroup;
  final String? nationality;
  final String? house;
  final List<String> clubs;
  final String academicSession;
  final String status;
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String? className;
  final List<LinkedParent> parents;
  final String? homeAddress;
  final String? stateOfOrigin;
  final String? lga;
  final String? genotype;
  final String? medicalConditions;
  final String? allergies;
  final String? specialNeeds;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? emergencyContactRelationship;

  const MyStudentProfile({
    required this.id,
    required this.classId,
    required this.admissionNumber,
    required this.dateOfBirth,
    required this.gender,
    required this.bloodGroup,
    required this.nationality,
    required this.house,
    required this.clubs,
    required this.academicSession,
    required this.status,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.className,
    required this.parents,
    required this.homeAddress,
    required this.stateOfOrigin,
    required this.lga,
    required this.genotype,
    required this.medicalConditions,
    required this.allergies,
    required this.specialNeeds,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.emergencyContactRelationship,
  });

  String get fullName => '$firstName $lastName';

  factory MyStudentProfile.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>?;
    final parents = (json['parents'] as List<dynamic>? ?? [])
        .map((e) => LinkedParent.fromJson(e as Map<String, dynamic>))
        .toList();
    return MyStudentProfile(
      id: json['id'] as String,
      classId: json['classId'] as String?,
      admissionNumber: json['admissionNumber'] as String,
      dateOfBirth: json['dateOfBirth'] as String?,
      gender: json['gender'] as String?,
      bloodGroup: json['bloodGroup'] as String?,
      nationality: json['nationality'] as String?,
      house: json['house'] as String?,
      clubs: (json['clubs'] as List<dynamic>? ?? []).cast<String>(),
      academicSession: json['academicSession'] as String,
      status: json['status'] as String,
      firstName: user['firstName'] as String,
      lastName: user['lastName'] as String,
      email: user['email'] as String,
      phone: user['phone'] as String?,
      className: schoolClass?['name'] as String?,
      parents: parents,
      homeAddress: json['homeAddress'] as String?,
      stateOfOrigin: json['stateOfOrigin'] as String?,
      lga: json['lga'] as String?,
      genotype: json['genotype'] as String?,
      medicalConditions: json['medicalConditions'] as String?,
      allergies: json['allergies'] as String?,
      specialNeeds: json['specialNeeds'] as String?,
      emergencyContactName: json['emergencyContactName'] as String?,
      emergencyContactPhone: json['emergencyContactPhone'] as String?,
      emergencyContactRelationship: json['emergencyContactRelationship'] as String?,
    );
  }
}

class AttendanceRecord {
  final String date;
  final String status; // 'present' | 'absent' | ...
  final String? subjectId;
  final String? subjectName;

  const AttendanceRecord({
    required this.date,
    required this.status,
    this.subjectId,
    this.subjectName,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      date: json['date'] as String,
      status: json['status'] as String,
      subjectId: json['subjectId'] as String?,
      subjectName: json['subjectName'] as String?,
    );
  }
}
