import 'package:assistqr/features/attendance/models/teacher_class_attendance.dart';
import 'package:assistqr/features/attendance/providers/attendance_provider.dart';
import 'package:assistqr/features/attendance/screens/class_attendances_screen.dart';
import 'package:assistqr/features/attendance/services/attendance_service.dart';
import 'package:assistqr/features/classes/models/teacher_class_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('filtra presentes por nombre o apellido', (tester) async {
    final provider = AttendanceProvider(
      attendanceService: _FakeAttendanceService([
        _attendance(1, 'Ana', 'Pérez'),
        _attendance(2, 'Bruno', 'Díaz'),
      ]),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: ClassAttendancesScreen(
            accessToken: 'jwt',
            classSummary: _classSummary(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Bruno Díaz'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('classAttendancesSearchField')),
      'pérez',
    );
    await tester.pump();

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Bruno Díaz'), findsNothing);
  });
}

TeacherClassAttendance _attendance(int id, String firstName, String lastName) {
  return TeacherClassAttendance(
    attendanceId: id,
    studentId: id,
    firstName: firstName,
    lastName: lastName,
    registeredAt: DateTime.utc(2026, 11, 14, 18, id),
    distanceMeters: 10,
  );
}

TeacherClassSummary _classSummary() {
  return TeacherClassSummary(
    classSessionId: 4,
    subjectId: 2,
    className: 'Variables y tipos',
    subjectName: 'Programación',
    sessionDate: DateTime(2026, 11, 14),
    startTime: '18:00:00',
    endTime: '19:00:00',
    attendanceCount: 2,
    status: 'OPEN',
  );
}

class _FakeAttendanceService extends AttendanceService {
  _FakeAttendanceService(this.attendances);

  final List<TeacherClassAttendance> attendances;

  @override
  Future<List<TeacherClassAttendance>> getClassAttendances({
    required int classSessionId,
    required String accessToken,
  }) async {
    return attendances;
  }
}
