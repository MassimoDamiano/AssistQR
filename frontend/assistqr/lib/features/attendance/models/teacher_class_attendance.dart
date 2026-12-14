class TeacherClassAttendance {
  const TeacherClassAttendance({
    required this.attendanceId,
    required this.studentId,
    required this.firstName,
    required this.lastName,
    required this.registeredAt,
    required this.distanceMeters,
  });

  final int attendanceId;
  final int studentId;
  final String firstName;
  final String lastName;
  final DateTime registeredAt;
  final double distanceMeters;

  String get fullName => '$firstName $lastName'.trim();

  factory TeacherClassAttendance.fromJson(Map<String, dynamic> json) {
    return TeacherClassAttendance(
      attendanceId: json['attendanceId'] as int,
      studentId: json['studentId'] as int,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      registeredAt: DateTime.parse(json['registeredAt'] as String),
      distanceMeters: (json['distanceMeters'] as num).toDouble(),
    );
  }
}
