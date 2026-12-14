import 'dart:async';

import 'package:assistqr/features/attendance/models/register_attendance_request.dart';
import 'package:assistqr/features/attendance/models/attendance_history_item.dart';
import 'package:assistqr/features/attendance/models/teacher_class_attendance.dart';
import 'package:assistqr/features/attendance/providers/attendance_provider.dart';
import 'package:assistqr/features/attendance/services/attendance_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registra la asistencia y expone el estado de éxito', () async {
    final service = _FakeAttendanceService();
    final provider = AttendanceProvider(attendanceService: service);

    final success = await provider.registerAttendance(
      qrToken: 'qr-token',
      latitude: -31.4201,
      longitude: -64.1888,
      accessToken: 'jwt-token',
    );

    expect(success, isTrue);
    expect(provider.wasSuccessful, isTrue);
    expect(provider.isSubmitting, isFalse);
    expect(provider.errorMessage, isNull);
    expect(service.request?.qrToken, 'qr-token');
    expect(service.request?.latitude, -31.4201);
    expect(service.accessToken, 'jwt-token');
  });

  test(
    'expone un mensaje limpio cuando el backend rechaza la asistencia',
    () async {
      final provider = AttendanceProvider(
        attendanceService: _FakeAttendanceService(
          error: 'El QR venció o la asistencia ya fue registrada.',
        ),
      );

      final success = await provider.registerAttendance(
        qrToken: 'qr-token',
        latitude: -31.4201,
        longitude: -64.1888,
        accessToken: 'jwt-token',
      );

      expect(success, isFalse);
      expect(provider.wasSuccessful, isFalse);
      expect(
        provider.errorMessage,
        'El QR venció o la asistencia ya fue registrada.',
      );
      expect(provider.isSubmitting, isFalse);
    },
  );

  test('evita envíos repetidos mientras hay una petición en curso', () async {
    final completer = Completer<void>();
    final service = _FakeAttendanceService(completer: completer);
    final provider = AttendanceProvider(attendanceService: service);

    final firstRequest = provider.registerAttendance(
      qrToken: 'qr-token',
      latitude: -31.4201,
      longitude: -64.1888,
      accessToken: 'jwt-token',
    );
    final repeatedRequest = await provider.registerAttendance(
      qrToken: 'qr-token',
      latitude: -31.4201,
      longitude: -64.1888,
      accessToken: 'jwt-token',
    );

    expect(repeatedRequest, isFalse);
    expect(service.calls, 1);
    completer.complete();
    expect(await firstRequest, isTrue);
  });

  test('carga y expone el historial de asistencias', () async {
    final item = AttendanceHistoryItem(
      attendanceId: 3,
      classSessionId: 7,
      subjectId: 2,
      subjectName: 'Bases de datos',
      sessionDate: DateTime(2026, 11, 8),
      startTime: '18:00:00',
      endTime: '19:20:00',
      registeredAt: DateTime(2026, 11, 8, 18, 12),
      distanceMeters: 14.25,
    );
    final service = _FakeAttendanceService(history: [item]);
    final provider = AttendanceProvider(attendanceService: service);

    await provider.loadMyHistory('jwt-token');

    expect(provider.myHistory, [item]);
    expect(service.historyAccessToken, 'jwt-token');
    expect(provider.isLoadingHistory, isFalse);
    expect(provider.historyErrorMessage, isNull);
  });

  test('expone el error al cargar el historial', () async {
    final provider = AttendanceProvider(
      attendanceService: _FakeAttendanceService(
        historyError: 'No hay conexión.',
      ),
    );

    await provider.loadMyHistory('jwt-token');

    expect(provider.myHistory, isEmpty);
    expect(provider.historyErrorMessage, 'No hay conexión.');
    expect(provider.isLoadingHistory, isFalse);
  });

  test('carga y expone los presentes de una clase', () async {
    final attendance = TeacherClassAttendance(
      attendanceId: 4,
      studentId: 9,
      firstName: 'Ana',
      lastName: 'Pérez',
      registeredAt: DateTime.utc(2026, 11, 14, 19, 5),
      distanceMeters: 12.5,
    );
    final service = _FakeAttendanceService(classAttendances: [attendance]);
    final provider = AttendanceProvider(attendanceService: service);

    await provider.loadClassAttendances(
      classSessionId: 17,
      accessToken: 'jwt-docente',
    );

    expect(provider.classAttendances, [attendance]);
    expect(provider.isLoadingClassAttendances, isFalse);
    expect(provider.classAttendancesErrorMessage, isNull);
    expect(service.classSessionId, 17);
    expect(service.classAttendanceAccessToken, 'jwt-docente');
  });

  test('expone lista vacía de presentes sin tratarla como error', () async {
    final provider = AttendanceProvider(
      attendanceService: _FakeAttendanceService(classAttendances: const []),
    );

    await provider.loadClassAttendances(
      classSessionId: 17,
      accessToken: 'jwt-docente',
    );

    expect(provider.classAttendances, isEmpty);
    expect(provider.classAttendancesErrorMessage, isNull);
  });

  test('expone un error limpio al cargar presentes', () async {
    final provider = AttendanceProvider(
      attendanceService: _FakeAttendanceService(
        classAttendancesError: 'La clase no existe o no está asignada.',
      ),
    );

    await provider.loadClassAttendances(
      classSessionId: 17,
      accessToken: 'jwt-docente',
    );

    expect(provider.classAttendances, isEmpty);
    expect(
      provider.classAttendancesErrorMessage,
      'La clase no existe o no está asignada.',
    );
    expect(provider.isLoadingClassAttendances, isFalse);
  });
}

class _FakeAttendanceService extends AttendanceService {
  _FakeAttendanceService({
    this.error,
    this.completer,
    this.history,
    this.historyError,
    this.classAttendances,
    this.classAttendancesError,
  });

  final String? error;
  final Completer<void>? completer;
  final List<AttendanceHistoryItem>? history;
  final String? historyError;
  final List<TeacherClassAttendance>? classAttendances;
  final String? classAttendancesError;
  String? historyAccessToken;
  String? classAttendanceAccessToken;
  int? classSessionId;
  RegisterAttendanceRequest? request;
  String? accessToken;
  int calls = 0;

  @override
  Future<List<TeacherClassAttendance>> getClassAttendances({
    required int classSessionId,
    required String accessToken,
  }) async {
    this.classSessionId = classSessionId;
    classAttendanceAccessToken = accessToken;
    if (classAttendancesError != null) {
      throw Exception(classAttendancesError);
    }
    return classAttendances ?? [];
  }

  @override
  Future<List<AttendanceHistoryItem>> getMyHistory(String accessToken) async {
    historyAccessToken = accessToken;
    if (historyError != null) throw Exception(historyError);
    return history ?? [];
  }

  @override
  Future<void> registerAttendance(
    RegisterAttendanceRequest request,
    String accessToken,
  ) async {
    calls++;
    this.request = request;
    this.accessToken = accessToken;
    if (error != null) {
      throw Exception(error);
    }
    await completer?.future;
  }
}
