import 'package:assistqr/features/auth/models/auth_user.dart';
import 'package:assistqr/features/auth/providers/auth_provider.dart';
import 'package:assistqr/features/teacher/screens/teacher_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  const user = AuthUser(
    id: 3,
    firstName: 'Laura',
    lastName: 'Gómez',
    email: 'laura@institucion.edu',
    role: 'TEACHER',
  );

  Widget buildApp() {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(),
      child: const MaterialApp(home: TeacherHomeScreen(user: user)),
    );
  }

  testWidgets('muestra las acciones y la navegación docente', (tester) async {
    await tester.pumpWidget(buildApp());

    expect(find.text('Bienvenido, Laura'), findsOneWidget);
    expect(find.text('Crear clase'), findsOneWidget);
    expect(find.text('Mis materias'), findsOneWidget);
    expect(find.text('Consultar asistencias'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Clases'), findsOneWidget);
    expect(find.text('Asistencia'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
  });

  testWidgets('abre el perfil desde el encabezado', (tester) async {
    await tester.pumpWidget(buildApp());

    await tester.tap(find.byKey(const Key('teacherHeaderProfileButton')));
    await tester.pump();

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Laura Gómez'), findsWidgets);
    expect(find.text('laura@institucion.edu'), findsOneWidget);
  });
}
