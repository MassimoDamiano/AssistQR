import 'dart:convert';

import 'package:assistqr/features/attendance/models/register_attendance_request.dart';
import 'package:assistqr/features/attendance/services/attendance_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const request = RegisterAttendanceRequest(
    qrToken: 'qr-token',
    latitude: -31.42,
    longitude: -64.18,
  );

  AttendanceService serviceFor(int statusCode, {String? code}) {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({if (code != null) 'code': code}),
        statusCode,
        headers: {'content-type': 'application/problem+json'},
      ),
    );
    return AttendanceService(client: client);
  }

  test('maps a backend reason code to a specific Spanish message', () async {
    final service = serviceFor(410, code: 'QR_EXPIRED');

    await expectLater(
      service.registerAttendance(request, 'jwt'),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('El código QR venció'),
        ),
      ),
    );
  });

  test('does not guess a cause when the response has no known code', () async {
    final service = serviceFor(400);

    await expectLater(
      service.registerAttendance(request, 'jwt'),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('El servidor no pudo registrar la asistencia'),
        ),
      ),
    );
  });

  test('returns normally for a successful response', () async {
    final service = serviceFor(200, code: 'REGISTERED');

    await expectLater(service.registerAttendance(request, 'jwt'), completes);
  });

  test('loads only the authenticated student attendance history', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, endsWith('/attendance/mine'));
      expect(request.headers['authorization'], 'Bearer jwt');
      return http.Response(
        jsonEncode([
          {
            'attendanceId': 3,
            'classSessionId': 7,
            'subjectId': 2,
            'subjectName': 'Bases de datos',
            'sessionDate': '2026-11-08',
            'startTime': '18:00:00',
            'endTime': '19:20:00',
            'registeredAt': '2026-11-08T18:12:00',
            'distanceMeters': 14.25,
          },
        ]),
        200,
      );
    });
    final service = AttendanceService(client: client);

    final history = await service.getMyHistory('jwt');

    expect(history, hasLength(1));
    expect(history.single.subjectName, 'Bases de datos');
    expect(history.single.startTime, '18:00:00');
    expect(history.single.distanceMeters, 14.25);
  });

  test('carga los presentes de la clase con Bearer y sin teacherId', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/classes/17/attendances');
      expect(request.url.queryParameters, isEmpty);
      expect(request.headers['authorization'], 'Bearer jwt-docente');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode([
            {
              'attendanceId': 5,
              'studentId': 9,
              'firstName': 'Ana',
              'lastName': 'Pérez',
              'registeredAt': '2026-11-14T19:05:00Z',
              'distanceMeters': 11.5,
            },
          ]),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = AttendanceService(client: client);

    final attendances = await service.getClassAttendances(
      classSessionId: 17,
      accessToken: 'jwt-docente',
    );

    expect(attendances, hasLength(1));
    expect(attendances.single.fullName, 'Ana Pérez');
    expect(attendances.single.distanceMeters, 11.5);
  });

  test('acepta una lista vacía de presentes', () async {
    final service = AttendanceService(
      client: MockClient((_) async => http.Response('[]', 200)),
    );

    final attendances = await service.getClassAttendances(
      classSessionId: 17,
      accessToken: 'jwt-docente',
    );

    expect(attendances, isEmpty);
  });

  test('no revela si el 404 corresponde a existencia o pertenencia', () async {
    final service = AttendanceService(
      client: MockClient((_) async => http.Response('', 404)),
    );

    await expectLater(
      service.getClassAttendances(
        classSessionId: 17,
        accessToken: 'jwt-docente',
      ),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'mensaje',
          contains('no existe o no está asignada'),
        ),
      ),
    );
  });
}
