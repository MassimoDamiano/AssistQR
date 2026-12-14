import 'package:assistqr/features/attendance/models/register_attendance_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('serializa QR y ubicación sin enviar el studentId', () {
    const request = RegisterAttendanceRequest(
      qrToken: 'token-leido-del-qr',
      latitude: -31.4201,
      longitude: -64.1888,
    );

    expect(request.toJson(), {
      'qrToken': 'token-leido-del-qr',
      'latitude': -31.4201,
      'longitude': -64.1888,
    });
    expect(request.toJson(), isNot(contains('studentId')));
  });
}
