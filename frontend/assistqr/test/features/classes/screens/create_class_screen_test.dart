import 'package:assistqr/features/classes/providers/class_provider.dart';
import 'package:assistqr/features/classes/screens/create_class_screen.dart';
import 'package:assistqr/features/subjects/models/subject.dart';
import 'package:assistqr/features/subjects/providers/subject_provider.dart';
import 'package:assistqr/features/subjects/services/subject_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeSubjectService extends SubjectService {
  @override
  Future<List<Subject>> getSubjects(String accessToken) async {
    return const [
      Subject(
        id: 7,
        name: 'Programación II',
        description: 'Materia activa',
        teacherId: 3,
        isActive: true,
      ),
      Subject(
        id: 9,
        name: 'Materia inactiva',
        description: null,
        teacherId: 3,
        isActive: false,
      ),
    ];
  }
}

void main() {
  testWidgets('permite elegir una materia al crear desde el inicio', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ClassProvider()),
          ChangeNotifierProvider(
            create: (_) =>
                SubjectProvider(subjectService: _FakeSubjectService()),
          ),
        ],
        child: const MaterialApp(
          home: CreateClassScreen(accessToken: 'token-docente'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Crear una clase'), findsOneWidget);
    expect(find.byKey(const Key('createClassSubjectField')), findsOneWidget);
    expect(find.byKey(const Key('classNameField')), findsOneWidget);

    await tester.tap(find.byKey(const Key('createClassSubjectField')));
    await tester.pumpAndSettle();

    expect(find.text('Programación II'), findsOneWidget);
    expect(find.text('Materia inactiva'), findsNothing);
  });

  testWidgets('exige un nombre para crear la clase', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ClassProvider()),
          ChangeNotifierProvider(
            create: (_) =>
                SubjectProvider(subjectService: _FakeSubjectService()),
          ),
        ],
        child: const MaterialApp(
          home: CreateClassScreen(accessToken: 'token-docente'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('createClassSubjectField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Programación II').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('createClassButton')));
    await tester.tap(find.byKey(const Key('createClassButton')));
    await tester.pump();

    expect(find.text('Ingresá un nombre para la clase.'), findsOneWidget);
  });
}
