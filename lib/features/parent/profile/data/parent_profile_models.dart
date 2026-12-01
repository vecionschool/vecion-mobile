/// `GET /parents/me`'s response.
class ParentProfile {
  final String id;
  final String email;
  final String? phone;
  final String firstName;
  final String lastName;
  final String? gender;
  final String? occupation;
  final String? homeAddress;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? emergencyContactRelationship;
  final String? notificationPreference;

  const ParentProfile({
    required this.id,
    required this.email,
    required this.phone,
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.occupation,
    required this.homeAddress,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.emergencyContactRelationship,
    required this.notificationPreference,
  });

  String get fullName => '$firstName $lastName';

  factory ParentProfile.fromJson(Map<String, dynamic> json) {
    return ParentProfile(
      id: json['id'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      gender: json['gender'] as String?,
      occupation: json['occupation'] as String?,
      homeAddress: json['homeAddress'] as String?,
      emergencyContactName: json['emergencyContactName'] as String?,
      emergencyContactPhone: json['emergencyContactPhone'] as String?,
      emergencyContactRelationship: json['emergencyContactRelationship'] as String?,
      notificationPreference: json['notificationPreference'] as String?,
    );
  }
}
