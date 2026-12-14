import 'dart:async';

import 'package:assistqr/features/enrollments/models/enrollment_subject.dart';
import 'package:assistqr/features/enrollments/services/enrollment_service.dart';
import 'package:assistqr/features/subjects/providers/subject_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('carga materias disponibles y Mis materias', () async {
    final service = _FakeEnrollmentService(
      available: [_subject(1)],
      mine: [_subject(2)],
    );
    final provider = SubjectProvider(enrollmentService: service);

    await provider.loadAvailableSubjects('token');
    await provider.loadMySubjects('token');

    expect(provider.availableSubjects.single.subjectId, 1);
    expect(provider.mySubjects.single.subjectId, 2);
    expect(provider.availableErrorMessage, isNull);
    expect(provider.mySubjectsErrorMessage, isNull);
  });

  test('representa correctamente listas vacías', () async {
    final provider = SubjectProvider(
      enrollmentService: _FakeEnrollmentService(),
    );

    await provider.loadAvailableSubjects('token');
    await provider.loadMySubjects('token');

    expect(provider.availableSubjects, isEmpty);
    expect(provider.mySubjects, isEmpty);
    expect(provider.isLoadingAvailable, isFalse);
    expect(provider.isLoadingMine, isFalse);
  });

  test('tras inscribirse actualiza disponibles y Mis materias', () async {
    final subject = _subject(7);
    final service = _FakeEnrollmentService(
      available: [subject],
      afterEnrollAvailable: const [],
      afterEnrollMine: [subject],
    );
    final provider = SubjectProvider(enrollmentService: service);
    await provider.loadAvailableSubjects('token');
    await provider.loadMySubjects('token');

    final success = await provider.enroll(subjectId: 7, accessToken: 'token');

    expect(success, isTrue);
    expect(provider.availableSubjects, isEmpty);
    expect(provider.mySubjects.single.subjectId, 7);
    expect(service.availableCalls, 2);
    expect(service.mineCalls, 2);
  });

  test('expone el mensaje del conflicto 409', () async {
    final provider = SubjectProvider(
      enrollmentService: _FakeEnrollmentService(
        enrollError: 'Ya estás inscripto en esta materia.',
      ),
    );

    final success = await provider.enroll(subjectId: 7, accessToken: 'token');

    expect(success, isFalse);
    expect(
      provider.enrollmentErrorMessage,
      'Ya estás inscripto en esta materia.',
    );
    expect(provider.isEnrolling(7), isFalse);
  });

  test('expone el error de red al cargar disponibles', () async {
    final provider = SubjectProvider(
      enrollmentService: _FakeEnrollmentService(
        availableError: 'No se pudo conectar con el servidor.',
      ),
    );

    await provider.loadAvailableSubjects('token');

    expect(provider.availableSubjects, isEmpty);
    expect(
      provider.availableErrorMessage,
      'No se pudo conectar con el servidor.',
    );
  });

  test('evita inscripciones repetidas mientras hay una en curso', () async {
    final completer = Completer<void>();
    final service = _FakeEnrollmentService(enrollCompleter: completer);
    final provider = SubjectProvider(enrollmentService: service);

    final first = provider.enroll(subjectId: 7, accessToken: 'token');
    final repeated = await provider.enroll(subjectId: 7, accessToken: 'token');

    expect(repeated, isFalse);
    expect(service.enrollCalls, 1);
    completer.complete();
    expect(await first, isTrue);
  });
}

EnrollmentSubject _subject(int id) {
  return EnrollmentSubject(
    subjectId: id,
    name: 'Materia $id',
    description: 'Descripción',
    teacherId: 3,
    teacherName: 'Docente',
  );
}

class _FakeEnrollmentService extends EnrollmentService {
  _FakeEnrollmentService({
    List<EnrollmentSubject> available = const [],
    List<EnrollmentSubject> mine = const [],
    this.afterEnrollAvailable,
    this.afterEnrollMine,
    this.enrollError,
    this.availableError,
    this.enrollCompleter,
  }) : _available = available,
       _mine = mine;

  List<EnrollmentSubject> _available;
  List<EnrollmentSubject> _mine;
  final List<EnrollmentSubject>? afterEnrollAvailable;
  final List<EnrollmentSubject>? afterEnrollMine;
  final String? enrollError;
  final String? availableError;
  final Completer<void>? enrollCompleter;
  int availableCalls = 0;
  int mineCalls = 0;
  int enrollCalls = 0;

  @override
  Future<List<EnrollmentSubject>> getAvailableSubjects(
    String accessToken,
  ) async {
    availableCalls++;
    if (availableError != null) throw Exception(availableError);
    return _available;
  }

  @override
  Future<List<EnrollmentSubject>> getMySubjects(String accessToken) async {
    mineCalls++;
    return _mine;
  }

  @override
  Future<void> enroll({
    required int subjectId,
    required String accessToken,
  }) async {
    enrollCalls++;
    if (enrollError != null) throw Exception(enrollError);
    await enrollCompleter?.future;
    _available = afterEnrollAvailable ?? _available;
    _mine = afterEnrollMine ?? _mine;
  }
}
