import 'package:flutter/foundation.dart';

import '../models/attendance_history_item.dart';
import '../models/register_attendance_request.dart';
import '../models/teacher_class_attendance.dart';
import '../services/attendance_service.dart';

class AttendanceProvider extends ChangeNotifier {
  AttendanceProvider({AttendanceService? attendanceService})
    : _attendanceService = attendanceService ?? AttendanceService();

  final AttendanceService _attendanceService;

  bool _isSubmitting = false;
  bool _wasSuccessful = false;
  String? _errorMessage;
  List<AttendanceHistoryItem> _myHistory = const [];
  bool _isLoadingHistory = false;
  String? _historyErrorMessage;
  List<TeacherClassAttendance> _classAttendances = const [];
  bool _isLoadingClassAttendances = false;
  String? _classAttendancesErrorMessage;

  bool get isSubmitting => _isSubmitting;
  bool get wasSuccessful => _wasSuccessful;
  String? get errorMessage => _errorMessage;
  List<AttendanceHistoryItem> get myHistory => List.unmodifiable(_myHistory);
  bool get isLoadingHistory => _isLoadingHistory;
  String? get historyErrorMessage => _historyErrorMessage;
  List<TeacherClassAttendance> get classAttendances =>
      List.unmodifiable(_classAttendances);
  bool get isLoadingClassAttendances => _isLoadingClassAttendances;
  String? get classAttendancesErrorMessage => _classAttendancesErrorMessage;

  Future<void> loadClassAttendances({
    required int classSessionId,
    required String accessToken,
  }) async {
    if (_isLoadingClassAttendances) return;

    _isLoadingClassAttendances = true;
    _classAttendances = const [];
    _classAttendancesErrorMessage = null;
    notifyListeners();

    try {
      _classAttendances = await _attendanceService.getClassAttendances(
        classSessionId: classSessionId,
        accessToken: accessToken,
      );
    } catch (error) {
      _classAttendancesErrorMessage = _cleanError(error);
    } finally {
      _isLoadingClassAttendances = false;
      notifyListeners();
    }
  }

  Future<void> loadMyHistory(String accessToken) async {
    if (_isLoadingHistory) return;

    _isLoadingHistory = true;
    _historyErrorMessage = null;
    notifyListeners();

    try {
      _myHistory = await _attendanceService.getMyHistory(accessToken);
    } catch (error) {
      _historyErrorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  Future<bool> registerAttendance({
    required String qrToken,
    required double latitude,
    required double longitude,
    required String accessToken,
  }) async {
    if (_isSubmitting) {
      return false;
    }

    _isSubmitting = true;
    _wasSuccessful = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final request = RegisterAttendanceRequest(
        qrToken: qrToken,
        latitude: latitude,
        longitude: longitude,
      );
      await _attendanceService.registerAttendance(request, accessToken);
      _wasSuccessful = true;
      return true;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void reset() {
    _isSubmitting = false;
    _wasSuccessful = false;
    _errorMessage = null;
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
