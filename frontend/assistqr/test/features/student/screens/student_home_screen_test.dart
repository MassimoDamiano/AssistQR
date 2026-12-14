import 'package:assistqr/features/auth/models/auth_user.dart';
import 'package:assistqr/features/auth/providers/auth_provider.dart';
import 'package:assistqr/features/student/screens/student_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  const user = AuthUser(
    id: 8,
    firstName: 'Ana',
    lastName: 'Pérez',
    email: 'ana@institucion.edu',
    role: 'STUDENT',
  );

  Widget buildApp() {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(),
      child: const MaterialApp(home: StudentHomeScreen(user: user)),
    );
  }

  testWidgets('muestra el dashboard y la navegación inferior', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pump();

    expect(find.text('Hola, Ana'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.byKey(const Key('scanAttendanceCard')), findsOneWidget);
  });

  testWidgets('abre el perfil desde el avatar superior', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pump();

    await tester.tap(find.byKey(const Key('studentHeaderProfileButton')));
    await tester.pump();

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Ana Pérez'), findsWidgets);
    expect(find.text('ana@institucion.edu'), findsOneWidget);
    expect(find.text('STUDENT'), findsOneWidget);
  });

  testWidgets('permite volver al inicio desde la navegación inferior', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pump();
    await tester.tap(find.byKey(const Key('studentProfileNavigation')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('studentHomeNavigation')));
    await tester.pump();

    expect(find.byKey(const Key('scanAttendanceCard')), findsOneWidget);
  });
}
