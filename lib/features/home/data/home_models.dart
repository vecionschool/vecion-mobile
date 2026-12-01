import '../../../core/sessions/sessions_repository.dart';

/// One slot of the teacher's daily period grid — mirrors
/// `TeachersService.getTodaySchedule`'s per-period union shape.
class SchedulePeriod {
  final int periodNumber;
  final String startTime;
  final String endTime;
  final String type; // 'class' | 'break' | 'free'
  final String? label;
  final String? subjectId;
  final String? subjectName;
  final String? classId;
  final String? className;
  final String? room;

  const SchedulePeriod({
    required this.periodNumber,
    required this.startTime,
    required this.endTime,
    required this.type,
    this.label,
    this.subjectId,
    this.subjectName,
    this.classId,
    this.className,
    this.room,
  });

  bool get isClass => type == 'class';

  factory SchedulePeriod.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>?;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>?;
    return SchedulePeriod(
      periodNumber: json['periodNumber'] as int,
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      type: json['type'] as String,
      label: json['label'] as String?,
      subjectId: subject?['id'] as String?,
      subjectName: subject?['name'] as String?,
      classId: schoolClass?['id'] as String?,
      className: schoolClass?['name'] as String?,
      room: json['room'] as String?,
    );
  }

  /// Whether "now" falls within this period's start/end (HH:mm strings).
  bool isNow(DateTime now) {
    final nowMinutes = now.hour * 60 + now.minute;
    return nowMinutes >= _toMinutes(startTime) && nowMinutes < _toMinutes(endTime);
  }

  bool isPast(DateTime now) {
    final nowMinutes = now.hour * 60 + now.minute;
    return nowMinutes >= _toMinutes(endTime);
  }

  static int _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

/// Mirrors `TeachersService.getDashboardStats`'s response.
class DashboardStats {
  final int pendingGradesCount;
  final int pendingGradesAssignmentsCount;
  final int? attendanceRateThisWeek;
  final int totalStudents;
  final int totalClasses;

  const DashboardStats({
    required this.pendingGradesCount,
    required this.pendingGradesAssignmentsCount,
    required this.attendanceRateThisWeek,
    required this.totalStudents,
    required this.totalClasses,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      pendingGradesCount: json['pendingGradesCount'] as int,
      pendingGradesAssignmentsCount: json['pendingGradesAssignmentsCount'] as int,
      attendanceRateThisWeek: json['attendanceRateThisWeek'] as int?,
      totalStudents: json['totalStudents'] as int,
      totalClasses: json['totalClasses'] as int,
    );
  }
}

class Announcement {
  final String id;
  final String title;
  final String body;
  final String? createdAt;

  const Announcement({required this.id, required this.title, required this.body, this.createdAt});

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      createdAt: json['createdAt'] as String?,
    );
  }
}

/// Mirrors `TeachersService.getClockStatus`'s response.
class ClockStatus {
  final bool clockedIn;
  final String? clockInTime;
  final String? clockOutTime;

  const ClockStatus({required this.clockedIn, required this.clockInTime, required this.clockOutTime});

  bool get hasClockedOutToday => clockOutTime != null;

  factory ClockStatus.fromJson(Map<String, dynamic> json) {
    return ClockStatus(
      clockedIn: json['clockedIn'] as bool,
      clockInTime: json['clockInTime'] as String?,
      clockOutTime: json['clockOutTime'] as String?,
    );
  }
}

class HomeDashboard {
  final List<SchedulePeriod> todaySchedule;
  final DashboardStats stats;
  final List<Announcement> announcements;
  final ClockStatus clockStatus;
  final CurrentTerm currentTerm;
  final String? homeroomClassName;

  const HomeDashboard({
    required this.todaySchedule,
    required this.stats,
    required this.announcements,
    required this.clockStatus,
    required this.currentTerm,
    required this.homeroomClassName,
  });
}
