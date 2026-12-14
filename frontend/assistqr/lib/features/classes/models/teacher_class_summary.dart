class TeacherClassSummary {
  const TeacherClassSummary({
    required this.classSessionId,
    required this.subjectId,
    required this.className,
    required this.subjectName,
    required this.sessionDate,
    required this.startTime,
    required this.endTime,
    required this.attendanceCount,
    required this.status,
  });

  final int classSessionId;
  final int subjectId;
  final String className;
  final String subjectName;
  final DateTime sessionDate;
  final String startTime;
  final String endTime;
  final int attendanceCount;
  final String status;

  bool get isClosed => status.toUpperCase() == 'CLOSED';
  bool get isScheduled => status.toUpperCase() == 'SCHEDULED';

  TeacherClassSummary copyWith({
    String? className,
    DateTime? sessionDate,
    String? startTime,
    String? endTime,
    String? status,
  }) {
    return TeacherClassSummary(
      classSessionId: classSessionId,
      subjectId: subjectId,
      className: className ?? this.className,
      subjectName: subjectName,
      sessionDate: sessionDate ?? this.sessionDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      attendanceCount: attendanceCount,
      status: status ?? this.status,
    );
  }

  factory TeacherClassSummary.fromJson(Map<String, dynamic> json) {
    final subjectName = json['subjectName'] as String?;
    final className = json['className'] as String?;

    return TeacherClassSummary(
      classSessionId: json['classSessionId'] as int,
      subjectId: json['subjectId'] as int,
      // Older API builds do not return className. Keep the list usable until
      // the database migration and updated backend are running everywhere.
      className: className?.trim().isNotEmpty == true
          ? className!
          : (subjectName?.trim().isNotEmpty == true
                ? subjectName!
                : 'Clase sin nombre'),
      subjectName: subjectName ?? 'Materia sin nombre',
      sessionDate: DateTime.parse(json['sessionDate'] as String),
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      attendanceCount: json['attendanceCount'] as int,
      status: json['status'] as String? ?? 'SCHEDULED',
    );
  }
}
