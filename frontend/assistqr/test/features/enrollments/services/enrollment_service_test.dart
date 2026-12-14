import 'dart:convert';

import 'package:assistqr/features/enrollments/services/enrollment_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('carga materias disponibles y envía el Bearer', () async {
    late http.Request captured;
    final client = _FakeClient((request) async {
      captured = request;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode([
            {
              'subjectId': 7,
              'name': 'Programación',
              'description': 'Introducción',
              'teacherId': 3,
              'teacherName': 'Grace Hopper',
            },
          ]),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final result = await EnrollmentService(
      client: client,
    ).getAvailableSubjects('jwt-token');

    expect(result.single.subjectId, 7);
    expect(captured.method, 'GET');
    expect(captured.url.path, '/api/v1/enrollments/available-subjects');
    expect(captured.headers['Authorization'], 'Bearer jwt-token');
  });

  test('inscribe sin enviar studentId ni body', () async {
    late http.Request captured;
    final service = EnrollmentService(
      client: _FakeClient((request) async {
        captured = request;
        return http.Response('', 201);
      }),
    );

    await service.enroll(subjectId: 9, accessToken: 'jwt-token');

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/v1/enrollments/9');
    expect(captured.bodyBytes, isEmpty);
    expect(captured.headers['Authorization'], 'Bearer jwt-token');
  });

  test('traduce el conflicto 409 a un mensaje entendible', () async {
    final service = EnrollmentService(
      client: _FakeClient((_) async => http.Response('', 409)),
    );

    expect(
      () => service.enroll(subjectId: 9, accessToken: 'jwt-token'),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'mensaje',
          contains('Ya estás inscripto'),
        ),
      ),
    );
  });

  test('traduce un error de red a un mensaje estable', () async {
    final service = EnrollmentService(
      client: _FakeClient((_) async => throw http.ClientException('offline')),
    );

    expect(
      () => service.getMySubjects('jwt-token'),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'mensaje',
          contains('No se pudo conectar con el servidor'),
        ),
      ),
    );
  });
}

class _FakeClient extends http.BaseClient {
  _FakeClient(this.handler);

  final Future<http.Response> Function(http.Request request) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = await request.finalize().toBytes();
    final copied = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..bodyBytes = body;
    final response = await handler(copied);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  }
}
