import 'package:assistqr/features/enrollments/models/enrollment_subject.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('crea una materia de inscripción usando las claves de la API', () {
    final subject = EnrollmentSubject.fromJson({
      'subjectId': 12,
      'name': 'Programación II',
      'description': 'Estructuras de datos',
      'teacherId': 4,
      'teacherName': 'Ada Lovelace',
    });

    expect(subject.subjectId, 12);
    expect(subject.name, 'Programación II');
    expect(subject.description, 'Estructuras de datos');
    expect(subject.teacherId, 4);
    expect(subject.teacherName, 'Ada Lovelace');
  });

  test('acepta descripción nula y docente vacío', () {
    final subject = EnrollmentSubject.fromJson({
      'subjectId': 13,
      'name': 'Base de Datos',
      'description': null,
      'teacherId': 5,
      'teacherName': '',
    });

    expect(subject.description, isNull);
    expect(subject.teacherName, isNull);
  });
}
