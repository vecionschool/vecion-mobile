/// Mirrors `ClassroomSession` (backend/src/database/entities/tenant/classroom-session.entity.ts).
class ClassroomSessionInfo {
  final String id;
  final String title;
  final String subjectId;
  final String classId;
  final String hostUserId;
  final String? meetingUrl;
  final String scheduledStart;
  final String status; // 'scheduled' | 'live' | 'ended'

  const ClassroomSessionInfo({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.classId,
    required this.hostUserId,
    required this.meetingUrl,
    required this.scheduledStart,
    required this.status,
  });

  bool get isLive => status == 'live';
  bool get isEnded => status == 'ended';

  factory ClassroomSessionInfo.fromJson(Map<String, dynamic> json) {
    return ClassroomSessionInfo(
      id: json['id'] as String,
      title: json['title'] as String,
      subjectId: json['subjectId'] as String,
      classId: json['classId'] as String,
      hostUserId: json['hostUserId'] as String,
      meetingUrl: json['meetingUrl'] as String?,
      scheduledStart: json['scheduledStart'] as String,
      status: json['status'] as String,
    );
  }
}
