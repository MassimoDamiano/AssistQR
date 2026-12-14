import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_constants.dart';
import '../models/enrollment_subject.dart';

class EnrollmentService {
  EnrollmentService({http.Client? client}) : _client = client ?? http.Client();

  static const _timeout = Duration(seconds: 12);
  final http.Client _client;

  Future<List<EnrollmentSubject>> getAvailableSubjects(String accessToken) {
    return _getSubjects('available-subjects', accessToken);
  }

  Future<List<EnrollmentSubject>> getMySubjects(String accessToken) {
    return _getSubjects('mine', accessToken);
  }

  Future<void> enroll({
    required int subjectId,
    required String accessToken,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/enrollments/$subjectId');
    late http.Response response;

    try {
      response = await _client
          .post(uri, headers: _headers(accessToken))
          .timeout(_timeout, onTimeout: _throwConnectionError);
    } on http.ClientException {
      _throwConnectionError();
    }

    switch (response.statusCode) {
      case 201:
        return;
      case 401:
        throw Exception('La sesión venció. Volvé a iniciar sesión.');
      case 403:
        throw Exception('Tu cuenta no tiene permisos para inscribirse.');
      case 404:
        throw Exception('La materia no existe o ya no está disponible.');
      case 409:
        throw Exception('Ya estás inscripto en esta materia.');
      default:
        throw Exception(
          'El servidor no pudo completar la inscripción. Intentá nuevamente.',
        );
    }
  }

  Future<List<EnrollmentSubject>> _getSubjects(
    String path,
    String accessToken,
  ) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/enrollments/$path');
    late http.Response response;

    try {
      response = await _client
          .get(uri, headers: _headers(accessToken))
          .timeout(_timeout, onTimeout: _throwConnectionError);
    } on http.ClientException {
      _throwConnectionError();
    }

    if (response.statusCode == 200) {
      final body = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return body
          .map(
            (item) => EnrollmentSubject.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false);
    }

    if (response.statusCode == 401) {
      throw Exception('La sesión venció. Volvé a iniciar sesión.');
    }
    if (response.statusCode == 403) {
      throw Exception('Tu cuenta no tiene permisos para consultar materias.');
    }
    throw Exception('No se pudieron cargar las materias. Intentá nuevamente.');
  }

  Map<String, String> _headers(String accessToken) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $accessToken',
  };

  Never _throwConnectionError() {
    throw Exception(
      'No se pudo conectar con el servidor. Verificá tu conexión e intentá nuevamente.',
    );
  }
}
