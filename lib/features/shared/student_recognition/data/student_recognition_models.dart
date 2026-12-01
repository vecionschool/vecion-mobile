class LeaderboardEntry {
  final String studentId;
  final String studentName;
  final String? photoUrl;
  final int attendancePercent;
  final int academicAverage;
  final String? behaviorRating; // excellent | good | fair | poor | null
  final int behaviorScore;
  final int compositeScore;
  final int rank;

  const LeaderboardEntry({
    required this.studentId,
    required this.studentName,
    required this.photoUrl,
    required this.attendancePercent,
    required this.academicAverage,
    required this.behaviorRating,
    required this.behaviorScore,
    required this.compositeScore,
    required this.rank,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      photoUrl: json['photoUrl'] as String?,
      attendancePercent: json['attendancePercent'] as int,
      academicAverage: json['academicAverage'] as int,
      behaviorRating: json['behaviorRating'] as String?,
      behaviorScore: json['behaviorScore'] as int,
      compositeScore: json['compositeScore'] as int,
      rank: json['rank'] as int,
    );
  }
}

class ClassLeaderboard {
  final String weekStartDate;
  final String weekEndDate;
  final List<LeaderboardEntry> leaderboard;

  const ClassLeaderboard({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.leaderboard,
  });

  factory ClassLeaderboard.fromJson(Map<String, dynamic> json) {
    return ClassLeaderboard(
      weekStartDate: json['weekStartDate'] as String,
      weekEndDate: json['weekEndDate'] as String,
      leaderboard: (json['leaderboard'] as List<dynamic>)
          .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class MonthlyLeaderboardEntry {
  final String studentId;
  final String studentName;
  final String? photoUrl;
  final String classId;
  final int attendancePercent;
  final int academicAverage;
  final int behaviorScore;
  final int compositeScore;
  final int rank;

  const MonthlyLeaderboardEntry({
    required this.studentId,
    required this.studentName,
    required this.photoUrl,
    required this.classId,
    required this.attendancePercent,
    required this.academicAverage,
    required this.behaviorScore,
    required this.compositeScore,
    required this.rank,
  });

  /// Monthly behavior is an averaged score, not a raw teacher-set enum —
  /// bucket it back into a label for display (matches the weekly enum bands).
  String get behaviorLabel {
    if (behaviorScore >= 90) return 'Excellent';
    if (behaviorScore >= 70) return 'Good';
    if (behaviorScore >= 50) return 'Fair';
    if (behaviorScore > 0) return 'Poor';
    return 'Unrated';
  }

  factory MonthlyLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return MonthlyLeaderboardEntry(
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      photoUrl: json['photoUrl'] as String?,
      classId: json['classId'] as String,
      attendancePercent: json['attendancePercent'] as int,
      academicAverage: json['academicAverage'] as int,
      behaviorScore: json['behaviorScore'] as int,
      compositeScore: json['compositeScore'] as int,
      rank: json['rank'] as int,
    );
  }
}

class ClassMonthlyLeaderboard {
  final String monthStart;
  final String monthEnd;
  final String monthLabel;
  final List<MonthlyLeaderboardEntry> leaderboard;

  const ClassMonthlyLeaderboard({
    required this.monthStart,
    required this.monthEnd,
    required this.monthLabel,
    required this.leaderboard,
  });

  factory ClassMonthlyLeaderboard.fromJson(Map<String, dynamic> json) {
    return ClassMonthlyLeaderboard(
      monthStart: json['monthStart'] as String,
      monthEnd: json['monthEnd'] as String,
      monthLabel: json['monthLabel'] as String,
      leaderboard: (json['leaderboard'] as List<dynamic>)
          .map(
            (e) => MonthlyLeaderboardEntry.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
