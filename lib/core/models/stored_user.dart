class StoredUser {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final bool isHod;
  final bool mustChangePassword;

  const StoredUser({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.isHod,
    required this.mustChangePassword,
  });

  String get fullName => '$firstName $lastName';

  StoredUser copyWith({bool? mustChangePassword}) {
    return StoredUser(
      id: id,
      email: email,
      firstName: firstName,
      lastName: lastName,
      role: role,
      isHod: isHod,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }

  factory StoredUser.fromJson(Map<String, dynamic> json) {
    return StoredUser(
      id: json['id'] as String,
      email: json['email'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      role: json['role'] as String,
      isHod: json['isHod'] as bool? ?? false,
      mustChangePassword: json['mustChangePassword'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'role': role,
      'isHod': isHod,
      'mustChangePassword': mustChangePassword,
    };
  }
}
