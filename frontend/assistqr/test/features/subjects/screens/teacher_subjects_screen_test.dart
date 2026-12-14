import 'package:assistqr/features/classes/models/teacher_class_summary.dart';
import 'package:assistqr/features/classes/providers/class_provider.dart';
import 'package:assistqr/features/classes/services/class_service.dart';
import 'package:assistqr/features/subjects/models/subject.dart';
import 'package:assistqr/features/subjects/providers/subject_provider.dart';
import 'package:assistqr/features/subjects/screens/teacher_subjects_screen.dart';
import 'package:assistqr/features/subjects/services/subject_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('asistencia filtra las clases después de elegir una materia', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(attendanceMode: true));
    await tester.pumpAndSettle();

    expect(find.text('Asistencia por materia'), findsOneWidget);
    await tester.tap(find.text('Programación'));
    await tester.pumpAndSettle();

    expect(find.text('Clase de variables'), findsOneWidget);
    expect(find.text('Clase de SQL'), findsNothing);
    expect(find.text('Ver presentes'), findsOneWidget);
    expect(find.byKey(const Key('newClassButton')), findsNothing);
  });

  testWidgets('clases filtra por materia y conserva la creación', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(attendanceMode: false));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Base de datos'));
    await tester.pumpAndSettle();

    expect(find.text('Clase de SQL'), findsOneWidget);
    expect(find.text('Clase de variables'), findsNothing);
    expect(find.text('Ver detalle'), findsOneWidget);
    expect(find.byKey(const Key('newClassButton')), findsOneWidget);
  });
}

Widget _testApp({required bool attendanceMode}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => SubjectProvider(subjectService: _FakeSubjectService()),
      ),
      ChangeNotifierProvider(
        create: (_) => ClassProvider(classService: _FakeClassService()),
      ),
    ],
    child: MaterialApp(
      home: TeacherSubjectsScreen(
        accessToken: 'jwt',
        attendanceMode: attendanceMode,
      ),
    ),
  );
}

class _FakeSubjectService extends SubjectService {
  @override
  Future<List<Subject>> getSubjects(String accessToken) async {
    return const [
      Subject(
        id: 1,
        name: 'Programación',
        description: 'Fundamentos',
        teacherId: 3,
        isActive: true,
      ),
      Subject(
        id: 2,
        name: 'Base de datos',
        description: 'Modelo relacional',
        teacherId: 3,
        isActive: true,
      ),
    ];
  }
}

class _FakeClassService extends ClassService {
  @override
  Future<List<TeacherClassSummary>> getClasses(String accessToken) async {
    return [
      TeacherClassSummary(
        classSessionId: 10,
        subjectId: 1,
        className: 'Clase de variables',
        subjectName: 'Programación',
        sessionDate: DateTime(2026, 11, 14),
        startTime: '18:00:00',
        endTime: '19:00:00',
        attendanceCount: 2,
        status: 'OPEN',
      ),
      TeacherClassSummary(
        classSessionId: 20,
        subjectId: 2,
        className: 'Clase de SQL',
        subjectName: 'Base de datos',
        sessionDate: DateTime(2026, 11, 15),
        startTime: '19:00:00',
        endTime: '20:00:00',
        attendanceCount: 1,
        status: 'SCHEDULED',
      ),
    ];
  }
}
