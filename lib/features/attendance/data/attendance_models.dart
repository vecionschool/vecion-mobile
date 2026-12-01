enum AttendanceStatus { present, absent, late, unmarked }

AttendanceStatus statusFromString(String? raw) {
  switch (raw) {
    case 'present':
      return AttendanceStatus.present;
    case 'absent':
      return AttendanceStatus.absent;
    case 'late':
      return AttendanceStatus.late;
    default:
      return AttendanceStatus.unmarked;
  }
}

String statusToApiString(AttendanceStatus status) {
  switch (status) {
    case AttendanceStatus.present:
      return 'present';
    case AttendanceStatus.absent:
      return 'absent';
    case AttendanceStatus.late:
      return 'late';
    case AttendanceStatus.unmarked:
      return 'present';
  }
}

/// Mirrors `AttendanceService.getClassAttendance`'s per-student row.
class AttendanceRow {
  final String studentId;
  final String admissionNumber;
  final String name;
  final AttendanceStatus status;

  const AttendanceRow({
    required this.studentId,
    required this.admissionNumber,
    required this.name,
    required this.status,
  });

  AttendanceRow copyWith({AttendanceStatus? status}) {
    return AttendanceRow(
      studentId: studentId,
      admissionNumber: admissionNumber,
      name: name,
      status: status ?? this.status,
    );
  }

  factory AttendanceRow.fromJson(Map<String, dynamic> json) {
    return AttendanceRow(
      studentId: json['studentId'] as String,
      admissionNumber: json['admissionNumber'] as String,
      name: json['name'] as String,
      status: statusFromString(json['status'] as String?),
    );
  }
}
