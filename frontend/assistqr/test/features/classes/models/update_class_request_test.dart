import 'package:assistqr/features/classes/models/update_class_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('serializa los campos editables con el formato esperado por la API', () {
    final request = UpdateClassRequest(
      className: 'Widgets y estado',
      sessionDate: DateTime(2026, 10, 7),
      startTime: (hour: 19, minute: 0),
      endTime: (hour: 20, minute: 20),
      latitude: -31.4201,
      longitude: -64.1888,
      allowedRadiusMeters: 75,
    );

    expect(request.toJson(), {
      'className': 'Widgets y estado',
      'sessionDate': '2026-10-07',
      'startTime': '19:00:00',
      'endTime': '20:20:00',
      'latitude': -31.4201,
      'longitude': -64.1888,
      'allowedRadiusMeters': 75,
    });
  });
}
