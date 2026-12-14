class RegisterAttendanceRequest {
  const RegisterAttendanceRequest({
    required this.qrToken,
    required this.latitude,
    required this.longitude,
  });

  final String qrToken;
  final double latitude;
  final double longitude;

  Map<String, dynamic> toJson() {
    return {'qrToken': qrToken, 'latitude': latitude, 'longitude': longitude};
  }
}
