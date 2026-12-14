import 'package:assistqr/features/classes/models/teacher_class_summary.dart';
import 'package:assistqr/features/classes/models/update_class_request.dart';
import 'package:assistqr/features/classes/models/class_session.dart';
import 'package:assistqr/features/classes/models/create_class_request.dart';
import 'package:assistqr/features/classes/models/qr_class.dart';
import 'package:assistqr/features/classes/providers/class_provider.dart';
import 'package:assistqr/features/classes/services/class_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('filtra las clases cargadas por materia', () async {
    final service = _FakeClassService([
      _classSummary(classSessionId: 1, subjectId: 10),
      _classSummary(classSessionId: 2, subjectId: 20),
      _classSummary(classSessionId: 3, subjectId: 10),
    ]);
    final provider = ClassProvider(classService: service);

    await provider.loadClasses('token');

    final subjectClasses = provider.classesForSubject(10);
    expect(subjectClasses.map((item) => item.classSessionId), [1, 3]);
    expect(provider.errorMessage, isNull);
    expect(provider.isLoading, isFalse);
  });

  test('expone el error del servicio y limpia el listado', () async {
    final provider = ClassProvider(
      classService: _FakeClassService.error('Error del servidor'),
    );

    await provider.loadClasses('token');

    expect(provider.classes, isEmpty);
    expect(provider.errorMessage, 'Error del servidor');
    expect(provider.isLoading, isFalse);
  });

  test('crea una clase y expone la respuesta', () async {
    final createdClass = _createdClass();
    final provider = ClassProvider(
      classService: _FakeClassService(const [], createdClass: createdClass),
    );

    final success = await provider.createClass(_request(), 'token');

    expect(success, isTrue);
    expect(provider.createdClass, same(createdClass));
    expect(provider.createErrorMessage, isNull);
    expect(provider.isCreating, isFalse);
  });

  test('expone el error al crear una clase', () async {
    final provider = ClassProvider(
      classService: _FakeClassService.error('No se pudo crear'),
    );

    final success = await provider.createClass(_request(), 'token');

    expect(success, isFalse);
    expect(provider.createdClass, isNull);
    expect(provider.createErrorMessage, 'No se pudo crear');
    expect(provider.isCreating, isFalse);
  });

  test('genera y expone el QR devuelto por el backend', () async {
    final qr = QrClass(
      classSessionId: 42,
      qrToken: 'token-temporal',
      expiresAtUtc: DateTime.utc(2026, 10, 6, 21, 30),
    );
    final provider = ClassProvider(
      classService: _FakeClassService(const [], qrClass: qr),
    );

    final success = await provider.generateQr(
      classSessionId: 42,
      accessToken: 'token',
    );

    expect(success, isTrue);
    expect(provider.qrClass, same(qr));
    expect(provider.qrErrorMessage, isNull);
    expect(provider.isGeneratingQr, isFalse);
  });

  test('al generar el primer QR cambia la clase a abierta', () async {
    final qr = QrClass(
      classSessionId: 42,
      qrToken: 'token-temporal',
      expiresAtUtc: DateTime.utc(2026, 10, 6, 21, 30),
    );
    final provider = ClassProvider(
      classService: _FakeClassService([
        _classSummary(classSessionId: 42, subjectId: 10),
      ], qrClass: qr),
    );

    await provider.loadClasses('token');
    final success = await provider.generateQr(
      classSessionId: 42,
      accessToken: 'token',
    );

    expect(success, isTrue);
    expect(provider.classes.single.status, 'OPEN');
  });

  test('conserva el error HTTP 500 recibido al generar el QR', () async {
    final provider = ClassProvider(
      classService: _FakeClassService.qrError('HTTP 500 del backend'),
    );

    final success = await provider.generateQr(
      classSessionId: 42,
      accessToken: 'token',
    );

    expect(success, isFalse);
    expect(provider.qrClass, isNull);
    expect(provider.qrErrorMessage, 'HTTP 500 del backend');
    expect(provider.isGeneratingQr, isFalse);
  });

  test('actualiza la clase cargada e invalida su QR anterior', () async {
    final updatedClass = ClassSession(
      id: 42,
      subjectId: 10,
      className: 'Clase actualizada',
      sessionDate: DateTime(2026, 10, 9),
      startTime: '19:00:00',
      endTime: '20:20:00',
      latitude: -31.4201,
      longitude: -64.1888,
      allowedRadiusMeters: 75,
      status: 'SCHEDULED',
    );
    final qr = QrClass(
      classSessionId: 42,
      qrToken: 'qr-anterior',
      expiresAtUtc: DateTime.utc(2026, 10, 6, 21, 30),
    );
    final provider = ClassProvider(
      classService: _FakeClassService(
        [_classSummary(classSessionId: 42, subjectId: 10)],
        qrClass: qr,
        updatedClass: updatedClass,
      ),
    );

    await provider.loadClasses('token');
    await provider.generateQr(classSessionId: 42, accessToken: 'token');
    final success = await provider.updateClass(
      classSessionId: 42,
      request: _updateRequest(),
      accessToken: 'token',
    );

    expect(success, isTrue);
    expect(provider.updatedClass, same(updatedClass));
    expect(provider.classes.single.sessionDate, DateTime(2026, 10, 9));
    expect(provider.classes.single.className, 'Clase actualizada');
    expect(provider.classes.single.startTime, '19:00:00');
    expect(provider.qrClass, isNull);
    expect(provider.updateErrorMessage, isNull);
    expect(provider.isUpdating, isFalse);
  });

  test('expone el error al editar una clase', () async {
    final provider = ClassProvider(
      classService: _FakeClassService.updateError(
        'La clase ya no está programada',
      ),
    );

    final success = await provider.updateClass(
      classSessionId: 42,
      request: _updateRequest(),
      accessToken: 'token',
    );

    expect(success, isFalse);
    expect(provider.updatedClass, isNull);
    expect(provider.updateErrorMessage, 'La clase ya no está programada');
    expect(provider.isUpdating, isFalse);
  });

  test('elimina la clase cargada e invalida su QR', () async {
    final qr = QrClass(
      classSessionId: 42,
      qrToken: 'qr-anterior',
      expiresAtUtc: DateTime.utc(2026, 10, 7, 21, 30),
    );
    final service = _FakeClassService([
      _classSummary(classSessionId: 42, subjectId: 10),
    ], qrClass: qr);
    final provider = ClassProvider(classService: service);

    await provider.loadClasses('token');
    await provider.generateQr(classSessionId: 42, accessToken: 'token');
    final success = await provider.deleteClass(
      classSessionId: 42,
      accessToken: 'token',
    );

    expect(success, isTrue);
    expect(service.deletedClassSessionId, 42);
    expect(provider.classes, isEmpty);
    expect(provider.qrClass, isNull);
    expect(provider.deleteErrorMessage, isNull);
    expect(provider.isDeleting, isFalse);
  });

  test('cierra la clase abierta e invalida el QR en el estado local', () async {
    final qr = QrClass(
      classSessionId: 42,
      qrToken: 'qr-temporal',
      expiresAtUtc: DateTime.utc(2026, 10, 7, 21, 30),
    );
    final service = _FakeClassService([
      _classSummary(classSessionId: 42, subjectId: 10),
    ], qrClass: qr);
    final provider = ClassProvider(classService: service);

    await provider.loadClasses('token');
    await provider.generateQr(classSessionId: 42, accessToken: 'token');
    final success = await provider.closeClass(
      classSessionId: 42,
      accessToken: 'token',
    );

    expect(success, isTrue);
    expect(service.closedClassSessionId, 42);
    expect(provider.classes.single.status, 'CLOSED');
    expect(provider.qrClass, isNull);
    expect(provider.closeErrorMessage, isNull);
    expect(provider.isClosing, isFalse);
  });

  test('expone el error al eliminar una clase', () async {
    final provider = ClassProvider(
      classService: _FakeClassService.deleteError(
        'La clase ya no está programada',
      ),
    );

    final success = await provider.deleteClass(
      classSessionId: 42,
      accessToken: 'token',
    );

    expect(success, isFalse);
    expect(provider.deleteErrorMessage, 'La clase ya no está programada');
    expect(provider.isDeleting, isFalse);
  });
}

CreateClassRequest _request() {
  return CreateClassRequest(
    subjectId: 10,
    className: 'Introducción',
    sessionDate: DateTime(2026, 10, 8),
    startTime: (hour: 18, minute: 0),
    endTime: (hour: 20, minute: 0),
    latitude: -31.4201,
    longitude: -64.1888,
    allowedRadiusMeters: 50,
  );
}

UpdateClassRequest _updateRequest() {
  return UpdateClassRequest(
    className: 'Clase actualizada',
    sessionDate: DateTime(2026, 10, 9),
    startTime: (hour: 19, minute: 0),
    endTime: (hour: 20, minute: 20),
    latitude: -31.4201,
    longitude: -64.1888,
    allowedRadiusMeters: 75,
  );
}

ClassSession _createdClass() {
  return ClassSession(
    id: 42,
    subjectId: 10,
    className: 'Introducción',
    sessionDate: DateTime(2026, 10, 8),
    startTime: '18:00:00',
    endTime: '20:00:00',
    latitude: -31.4201,
    longitude: -64.1888,
    allowedRadiusMeters: 50,
    status: '',
  );
}

TeacherClassSummary _classSummary({
  required int classSessionId,
  required int subjectId,
}) {
  return TeacherClassSummary(
    classSessionId: classSessionId,
    subjectId: subjectId,
    className: 'Clase $classSessionId',
    subjectName: 'Materia $subjectId',
    sessionDate: DateTime(2026, 10, 6),
    startTime: '18:00:00',
    endTime: '20:00:00',
    attendanceCount: 0,
    status: 'SCHEDULED',
  );
}

class _FakeClassService extends ClassService {
  _FakeClassService(
    this._classes, {
    this.createdClass,
    this.qrClass,
    this.updatedClass,
  }) : _error = null,
       _qrError = null,
       _updateError = null,
       _deleteError = null;

  _FakeClassService.error(this._error)
    : _classes = const [],
      createdClass = null,
      qrClass = null,
      updatedClass = null,
      _qrError = null,
      _updateError = null,
      _deleteError = null;

  _FakeClassService.qrError(this._qrError)
    : _classes = const [],
      createdClass = null,
      qrClass = null,
      updatedClass = null,
      _error = null,
      _updateError = null,
      _deleteError = null;

  _FakeClassService.updateError(this._updateError)
    : _classes = const [],
      createdClass = null,
      qrClass = null,
      updatedClass = null,
      _error = null,
      _qrError = null,
      _deleteError = null;

  _FakeClassService.deleteError(this._deleteError)
    : _classes = const [],
      createdClass = null,
      qrClass = null,
      updatedClass = null,
      _error = null,
      _qrError = null,
      _updateError = null;

  final List<TeacherClassSummary> _classes;
  final String? _error;
  final ClassSession? createdClass;
  final QrClass? qrClass;
  final String? _qrError;
  final ClassSession? updatedClass;
  final String? _updateError;
  final String? _deleteError;
  int? deletedClassSessionId;
  int? closedClassSessionId;

  @override
  Future<List<TeacherClassSummary>> getClasses(String accessToken) async {
    if (_error != null) {
      throw Exception(_error);
    }
    return _classes;
  }

  @override
  Future<ClassSession> createClass(
    CreateClassRequest request,
    String accessToken,
  ) async {
    if (_error != null) {
      throw Exception(_error);
    }
    return createdClass!;
  }

  @override
  Future<QrClass> generateQr({
    required int classSessionId,
    required String accessToken,
  }) async {
    if (_qrError != null) {
      throw Exception(_qrError);
    }
    return qrClass!;
  }

  @override
  Future<ClassSession> updateClass({
    required int classSessionId,
    required UpdateClassRequest request,
    required String accessToken,
  }) async {
    if (_updateError != null) {
      throw Exception(_updateError);
    }
    return updatedClass!;
  }

  @override
  Future<void> closeClass({
    required int classSessionId,
    required String accessToken,
  }) async {
    closedClassSessionId = classSessionId;
  }

  @override
  Future<void> deleteClass({
    required int classSessionId,
    required String accessToken,
  }) async {
    if (_deleteError != null) {
      throw Exception(_deleteError);
    }
    deletedClassSessionId = classSessionId;
  }
}
