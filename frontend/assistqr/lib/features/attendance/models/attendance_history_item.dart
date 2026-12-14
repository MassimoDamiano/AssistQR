class AttendanceHistoryItem {
  const AttendanceHistoryItem({
    required this.attendanceId,
    required this.classSessionId,
    required this.subjectId,
    required this.subjectName,
    required this.sessionDate,
    required this.startTime,
    required this.endTime,
    required this.registeredAt,
    required this.distanceMeters,
  });

  final int attendanceId;
  final int classSessionId;
  final int subjectId;
  final String subjectName;
  final DateTime sessionDate;
  final String startTime;
  final String endTime;
  final DateTime registeredAt;
  final double distanceMeters;

  factory AttendanceHistoryItem.fromJson(Map<String, dynamic> json) {
    return AttendanceHistoryItem(
      attendanceId: json['attendanceId'] as int,
      classSessionId: json['classSessionId'] as int,
      subjectId: json['subjectId'] as int,
      subjectName: json['subjectName'] as String,
      sessionDate: DateTime.parse(json['sessionDate'] as String),
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      registeredAt: DateTime.parse(json['registeredAt'] as String),
      distanceMeters: (json['distanceMeters'] as num).toDouble(),
    );
  }
}
