import 'package:assistqr/features/attendance/models/attendance_history_item.dart';
import 'package:assistqr/features/attendance/providers/attendance_provider.dart';
import 'package:assistqr/features/attendance/screens/attendance_history_screen.dart';
import 'package:assistqr/features/attendance/services/attendance_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('muestra filtros y asistencias reales como presentes', (
    tester,
  ) async {
    final now = DateTime.now();
    final provider = AttendanceProvider(
      attendanceService: _FakeAttendanceService([
        AttendanceHistoryItem(
          attendanceId: 1,
          classSessionId: 4,
          subjectId: 2,
          subjectName: 'Bases de datos',
          sessionDate: now.subtract(const Duration(days: 3)),
          startTime: '18:00:00',
          endTime: '19:00:00',
          registeredAt: now.subtract(const Duration(days: 3)),
          distanceMeters: 10,
        ),
      ]),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: AttendanceHistoryScreen(accessToken: 'jwt'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Mi historial'), findsOneWidget);
    expect(find.byKey(const Key('historySubjectFilter')), findsOneWidget);
    expect(find.byKey(const Key('historyPeriodFilter')), findsOneWidget);
    expect(find.text('Bases de datos'), findsOneWidget);
    expect(find.text('Presente'), findsOneWidget);
    expect(find.textContaining('no informa ausencias'), findsOneWidget);
  });
}

class _FakeAttendanceService extends AttendanceService {
  _FakeAttendanceService(this.history);

  final List<AttendanceHistoryItem> history;

  @override
  Future<List<AttendanceHistoryItem>> getMyHistory(String accessToken) async {
    return history;
  }
}
