import 'package:assistqr/features/attendance/models/teacher_class_attendance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('crea un presente desde las claves exactas de la API', () {
    final attendance = TeacherClassAttendance.fromJson({
      'attendanceId': 15,
      'studentId': 8,
      'firstName': 'Ana',
      'lastName': 'Pérez',
      'registeredAt': '2026-11-14T19:05:30Z',
      'distanceMeters': 12.75,
    });

    expect(attendance.attendanceId, 15);
    expect(attendance.studentId, 8);
    expect(attendance.fullName, 'Ana Pérez');
    expect(attendance.registeredAt, DateTime.utc(2026, 11, 14, 19, 5, 30));
    expect(attendance.distanceMeters, 12.75);
  });

  test('acepta una distancia entera enviada como número JSON', () {
    final attendance = TeacherClassAttendance.fromJson({
      'attendanceId': 16,
      'studentId': 9,
      'firstName': 'Juan',
      'lastName': 'Paz',
      'registeredAt': '2026-11-14T19:06:00',
      'distanceMeters': 8,
    });

    expect(attendance.distanceMeters, 8.0);
  });
}
