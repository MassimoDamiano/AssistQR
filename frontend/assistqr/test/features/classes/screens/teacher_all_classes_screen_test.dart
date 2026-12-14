import 'package:assistqr/features/classes/models/teacher_class_summary.dart';
import 'package:assistqr/features/classes/providers/class_provider.dart';
import 'package:assistqr/features/classes/screens/teacher_all_classes_screen.dart';
import 'package:assistqr/features/classes/services/class_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('la vista Clases lista clases de todas las materias', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(attendanceMode: false));
    await tester.pump();
    await tester.pump();

    expect(find.text('Clase 1'), findsOneWidget);
    expect(find.text('Clase 2'), findsOneWidget);
    expect(find.text('Programación'), findsOneWidget);
    expect(find.text('Base de datos'), findsOneWidget);
    expect(find.text('Ver detalle'), findsNWidgets(2));
  });

  testWidgets('la vista Asistencia permite elegir clase y ver presentes', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(attendanceMode: true));
    await tester.pump();
    await tester.pump();

    expect(find.text('Asistencias'), findsOneWidget);
    expect(find.text('Ver presentes'), findsNWidgets(2));
  });
}

Widget _testApp({required bool attendanceMode}) {
  return ChangeNotifierProvider<ClassProvider>(
    create: (_) => ClassProvider(
      classService: _FakeClassService([
        _classSummary(1, 'Programación'),
        _classSummary(2, 'Base de datos'),
      ]),
    ),
    child: MaterialApp(
      home: TeacherAllClassesScreen(
        accessToken: 'jwt',
        attendanceMode: attendanceMode,
      ),
    ),
  );
}

TeacherClassSummary _classSummary(int id, String subjectName) {
  return TeacherClassSummary(
    classSessionId: id,
    subjectId: id,
    className: 'Clase $id',
    subjectName: subjectName,
    sessionDate: DateTime(2026, 11, 14),
    startTime: '18:00:00',
    endTime: '19:00:00',
    attendanceCount: id,
    status: 'OPEN',
  );
}

class _FakeClassService extends ClassService {
  _FakeClassService(this.classes);

  final List<TeacherClassSummary> classes;

  @override
  Future<List<TeacherClassSummary>> getClasses(String accessToken) async {
    return classes;
  }
}
