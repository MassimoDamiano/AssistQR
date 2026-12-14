import 'package:assistqr/features/classes/models/teacher_class_summary.dart';
import 'package:assistqr/features/classes/providers/class_provider.dart';
import 'package:assistqr/features/classes/screens/class_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('permite eliminar una clase programada con confirmación', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(status: 'SCHEDULED'));

    expect(find.byKey(const Key('deleteClassButton')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('deleteClassButton')));
    await tester.tap(find.byKey(const Key('deleteClassButton')));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar clase'), findsNWidgets(2));
    expect(find.byKey(const Key('confirmDeleteClassButton')), findsOneWidget);
    expect(
      find.textContaining('Esta acción no se puede deshacer.'),
      findsOneWidget,
    );
  });

  testWidgets('no permite eliminar una clase abierta', (tester) async {
    await tester.pumpWidget(_testApp(status: 'OPEN'));

    expect(find.byKey(const Key('deleteClassButton')), findsNothing);
    expect(
      find.text('Solo las clases programadas se pueden editar o eliminar.'),
      findsOneWidget,
    );
  });

  testWidgets('ofrece consultar presentes desde el detalle', (tester) async {
    await tester.pumpWidget(_testApp(status: 'OPEN'));

    expect(find.byKey(const Key('openClassAttendancesButton')), findsOneWidget);
    expect(find.text('Ver presentes'), findsOneWidget);
  });
}

Widget _testApp({required String status}) {
  return ChangeNotifierProvider(
    create: (_) => ClassProvider(),
    child: MaterialApp(
      home: ClassDetailScreen(
        accessToken: 'token',
        classSummary: TeacherClassSummary(
          classSessionId: 42,
          subjectId: 10,
          className: 'Introducción a Dart',
          subjectName: 'Programación',
          sessionDate: DateTime(2026, 10, 8),
          startTime: '19:00:00',
          endTime: '20:20:00',
          attendanceCount: 0,
          status: status,
        ),
      ),
    ),
  );
}
