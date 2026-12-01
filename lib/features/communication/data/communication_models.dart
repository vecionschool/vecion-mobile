/// One row in the Messages tab's conversation list — mirrors
/// `CommunicationService.listConversations`'s per-contact shape.
class Conversation {
  final String userId;
  final String firstName;
  final String lastName;
  final String? role;
  final String? designation;
  final String lastMessageBody;
  final DateTime lastMessageAt;
  final int unreadCount;

  const Conversation({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.designation,
    required this.lastMessageBody,
    required this.lastMessageAt,
    required this.unreadCount,
  });

  String get fullName => '$firstName $lastName';

  /// e.g. "Proprietor" or a staff designation like "Principal" if set.
  String get roleLabel => designation ?? _roleDisplay(role);

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      userId: json['userId'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      role: json['role'] as String?,
      designation: json['designation'] as String?,
      lastMessageBody: json['lastMessageBody'] as String,
      lastMessageAt: DateTime.parse(json['lastMessageAt'] as String),
      unreadCount: json['unreadCount'] as int,
    );
  }
}

/// A messageable contact — mirrors `CommunicationService.listContacts`.
class Contact {
  final String userId;
  final String firstName;
  final String lastName;
  final String role;
  final String? designation;

  const Contact({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.designation,
  });

  String get fullName => '$firstName $lastName';
  String get roleLabel => designation ?? _roleDisplay(role);

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      userId: json['userId'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      role: json['role'] as String,
      designation: json['designation'] as String?,
    );
  }
}

/// One message within a thread — mirrors the raw `Message` entity shape.
class ThreadMessage {
  final String id;
  final String senderId;
  final String recipientId;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const ThreadMessage({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory ThreadMessage.fromJson(Map<String, dynamic> json) {
    return ThreadMessage(
      id: json['id'] as String,
      senderId: json['senderId'] as String,
      recipientId: json['recipientId'] as String,
      body: json['body'] as String,
      isRead: json['isRead'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

/// One row in the Announcements tab — mirrors the enriched
/// `CommunicationService.listAnnouncements` response.
class AnnouncementSummary {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String posterFirstName;
  final String posterLastName;
  final String? posterDesignation;
  final String scope; // 'school_wide' | 'class_specific'
  final String? className;
  final String priority; // 'normal' | 'urgent'

  const AnnouncementSummary({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.posterFirstName,
    required this.posterLastName,
    required this.posterDesignation,
    required this.scope,
    required this.className,
    this.priority = 'normal',
  });

  String get posterName => '$posterFirstName $posterLastName';
  String get posterLabel => posterDesignation ?? 'Proprietor';
  bool get isSchoolWide => scope == 'school_wide';
  bool get isUrgent => priority == 'urgent';

  factory AnnouncementSummary.fromJson(Map<String, dynamic> json) {
    final poster = json['poster'] as Map<String, dynamic>;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>?;
    return AnnouncementSummary(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      posterFirstName: poster['firstName'] as String,
      posterLastName: poster['lastName'] as String,
      posterDesignation: json['posterDesignation'] as String?,
      scope: json['scope'] as String? ?? 'school_wide',
      className: schoolClass?['name'] as String?,
      priority: json['priority'] as String? ?? 'normal',
    );
  }
}

/// Full detail — mirrors `CommunicationService.getAnnouncement`.
class AnnouncementDetail extends AnnouncementSummary {
  final List<String> attachmentUrls;
  final List<String>? targetRoles;

  const AnnouncementDetail({
    required super.id,
    required super.title,
    required super.body,
    required super.createdAt,
    required super.posterFirstName,
    required super.posterLastName,
    required super.posterDesignation,
    required super.scope,
    required super.className,
    super.priority,
    required this.attachmentUrls,
    required this.targetRoles,
  });

  factory AnnouncementDetail.fromJson(Map<String, dynamic> json) {
    final poster = json['poster'] as Map<String, dynamic>;
    final schoolClass = json['schoolClass'] as Map<String, dynamic>?;
    return AnnouncementDetail(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      posterFirstName: poster['firstName'] as String,
      posterLastName: poster['lastName'] as String,
      posterDesignation: json['posterDesignation'] as String?,
      scope: json['scope'] as String? ?? 'school_wide',
      className: schoolClass?['name'] as String?,
      priority: json['priority'] as String? ?? 'normal',
      attachmentUrls: (json['attachmentUrls'] as List<dynamic>? ?? [])
          .cast<String>(),
      targetRoles: (json['targetRoles'] as List<dynamic>?)?.cast<String>(),
    );
  }
}

String _roleDisplay(String? role) {
  switch (role) {
    case 'proprietor':
      return 'Proprietor';
    case 'staff':
      return 'Staff';
    case 'teacher':
      return 'Teacher';
    case 'parent':
      return 'Parent';
    case 'student':
      return 'Student';
    default:
      return 'Admin';
  }
}
