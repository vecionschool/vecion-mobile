const List<String> kWeekdayOrder = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];

String todayDayOfWeek() => kWeekdayOrder[(DateTime.now().weekday - 1).clamp(0, 5)];

/// One row from `GET /timetable/me` (student view) — a raw TimetableEntry,
/// unlike the teacher's richer SchedulePeriod (no periodNumber/type/label —
/// this is just the class's weekly period list). Teacher name isn't
/// included here; cross-reference by subjectId against
/// `mySubjectTeachersProvider` instead.
class StudentTimetableEntry {
  final String dayOfWeek;
  final String startTime;
  final String endTime;
  final String classId;
  final String subjectId;
  final String subjectName;
  final String className;
  final String? room;

  const StudentTimetableEntry({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.classId,
    required this.subjectId,
    required this.subjectName,
    required this.className,
    required this.room,
  });

  bool isNow(DateTime now) {
    final nowMinutes = now.hour * 60 + now.minute;
    return nowMinutes >= _toMinutes(startTime) && nowMinutes < _toMinutes(endTime);
  }

  bool isPast(DateTime now) => now.hour * 60 + now.minute >= _toMinutes(endTime);

  static int _toMinutes(String hhmmss) {
    final parts = hhmmss.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  factory StudentTimetableEntry.fromJson(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>;
    return StudentTimetableEntry(
      dayOfWeek: json['dayOfWeek'] as String,
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      classId: json['classId'] as String,
      subjectId: subject['id'] as String,
      subjectName: subject['name'] as String,
      className: schoolClass['name'] as String,
      room: json['room'] as String?,
    );
  }
}
