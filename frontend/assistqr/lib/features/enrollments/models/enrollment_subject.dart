class EnrollmentSubject {
  const EnrollmentSubject({
    required this.subjectId,
    required this.name,
    required this.description,
    required this.teacherId,
    required this.teacherName,
  });

  final int subjectId;
  final String name;
  final String? description;
  final int teacherId;
  final String? teacherName;

  factory EnrollmentSubject.fromJson(Map<String, dynamic> json) {
    final teacherName = json['teacherName'] as String?;

    return EnrollmentSubject(
      subjectId: json['subjectId'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
      teacherId: json['teacherId'] as int,
      teacherName: teacherName == null || teacherName.trim().isEmpty
          ? null
          : teacherName,
    );
  }
}
