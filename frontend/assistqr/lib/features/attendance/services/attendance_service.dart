import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_constants.dart';
import '../models/attendance_history_item.dart';
import '../models/register_attendance_request.dart';
import '../models/teacher_class_attendance.dart';

class AttendanceService {
  AttendanceService({http.Client? client}) : _client = client ?? http.Client();

  static const _timeout = Duration(seconds: 12);
  final http.Client _client;

  Future<List<TeacherClassAttendance>> getClassAttendances({
    required int classSessionId,
    required String accessToken,
  }) async {
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/classes/$classSessionId/attendances',
    );
    late http.Response response;

    try {
      response = await _client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
          )
          .timeout(_timeout, onTimeout: _throwConnectionError);
    } on http.ClientException {
      _throwConnectionError();
    }

    if (response.statusCode == 200) {
      final decoded =
          jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return decoded
          .map(
            (item) =>
                TeacherClassAttendance.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false);
    }

    switch (response.statusCode) {
      case 400:
        throw Exception('El identificador de la clase no es válido.');
      case 401:
        throw Exception('La sesión venció. Volvé a iniciar sesión.');
      case 403:
        throw Exception('No tenés permisos para consultar los presentes.');
      case 404:
        throw Exception('La clase no existe o no está asignada a tu cuenta.');
      default:
        throw Exception(
          'No se pudieron cargar los presentes. Intentá nuevamente.',
        );
    }
  }

  Future<List<AttendanceHistoryItem>> getMyHistory(String accessToken) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/attendance/mine');
    late http.Response response;

    try {
      response = await _client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
          )
          .timeout(_timeout, onTimeout: _throwConnectionError);
    } on http.ClientException {
      _throwConnectionError();
    }

    if (response.statusCode == 401) {
      throw Exception('La sesión venció. Volvé a iniciar sesión.');
    }
    if (response.statusCode == 403) {
      throw Exception('No tenés permiso para ver este historial.');
    }
    if (response.statusCode != 200) {
      throw Exception('No se pudo cargar el historial. Intentá nuevamente.');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List<dynamic>) {
      throw Exception('El servidor devolvió un historial inválido.');
    }
    return decoded
        .map(
          (item) =>
              AttendanceHistoryItem.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  Future<void> registerAttendance(
    RegisterAttendanceRequest request,
    String accessToken,
  ) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/attendance');
    late http.Response response;

    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode(request.toJson()),
          )
          .timeout(_timeout, onTimeout: _throwConnectionError);
    } on http.ClientException {
      _throwConnectionError();
    }

    switch (response.statusCode) {
      case 200:
        return;
      case 401:
        throw Exception('La sesión venció. Volvé a iniciar sesión.');
      default:
        final code = _readErrorCode(response.body);
        throw Exception(_messageFor(code, response.statusCode));
    }
  }

  String? _readErrorCode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded['code'] is String) {
        return decoded['code'] as String;
      }
    } on FormatException {
      // A proxy or older API may return a non-ProblemDetails body.
    }
    return null;
  }

  String _messageFor(String? code, int statusCode) => switch (code) {
    'QR_INVALID' => 'El código QR no es válido. Escaneá el QR de nuevo.',
    'QR_EXPIRED' => 'El código QR venció. Pedí que generen uno nuevo.',
    'QR_INACTIVE' => 'El código QR está inactivo. Pedí uno vigente.',
    'CLASS_CLOSED' => 'La clase ya fue cerrada y no acepta asistencias.',
    'CLASS_NOT_OPEN' => 'La clase todavía no está abierta.',
    'SUBJECT_INACTIVE' => 'La materia está inactiva y no acepta asistencias.',
    'STUDENT_INACTIVE' => 'La cuenta de estudiante está inactiva.',
    'NOT_ENROLLED' => 'No estás inscripto en esta materia.',
    'OUTSIDE_CLASS_TIME' =>
      'La asistencia solo se puede registrar en la fecha y el horario de la clase.',
    'OUTSIDE_RADIUS' => 'Estás fuera del radio permitido para esta clase.',
    'ALREADY_REGISTERED' => 'Tu asistencia para esta clase ya está registrada.',
    _ when statusCode == 403 =>
      'Tu cuenta no tiene permisos para registrar asistencias.',
    _ => 'El servidor no pudo registrar la asistencia. Intentá nuevamente.',
  };

  Never _throwConnectionError() {
    throw Exception(
      'No se pudo conectar con el servidor. Verificá tu conexión e intentá nuevamente.',
    );
  }
}
