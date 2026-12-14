import 'package:flutter/foundation.dart';

import '../../enrollments/models/enrollment_subject.dart';
import '../../enrollments/services/enrollment_service.dart';
import '../models/subject.dart';
import '../services/subject_service.dart';

class SubjectProvider extends ChangeNotifier {
  SubjectProvider({
    SubjectService? subjectService,
    EnrollmentService? enrollmentService,
  }) : _subjectService = subjectService ?? SubjectService(),
       _enrollmentService = enrollmentService ?? EnrollmentService();

  final SubjectService _subjectService;
  final EnrollmentService _enrollmentService;

  List<Subject> _subjects = const [];
  List<EnrollmentSubject> _availableSubjects = const [];
  List<EnrollmentSubject> _mySubjects = const [];
  bool _isLoading = false;
  bool _isLoadingAvailable = false;
  bool _isLoadingMine = false;
  final Set<int> _enrollingSubjectIds = <int>{};
  String? _errorMessage;
  String? _availableErrorMessage;
  String? _mySubjectsErrorMessage;
  String? _enrollmentErrorMessage;

  List<Subject> get subjects => List.unmodifiable(_subjects);
  List<EnrollmentSubject> get availableSubjects =>
      List.unmodifiable(_availableSubjects);
  List<EnrollmentSubject> get mySubjects => List.unmodifiable(_mySubjects);
  bool get isLoading => _isLoading;
  bool get isLoadingAvailable => _isLoadingAvailable;
  bool get isLoadingMine => _isLoadingMine;
  bool isEnrolling(int subjectId) => _enrollingSubjectIds.contains(subjectId);
  String? get errorMessage => _errorMessage;
  String? get availableErrorMessage => _availableErrorMessage;
  String? get mySubjectsErrorMessage => _mySubjectsErrorMessage;
  String? get enrollmentErrorMessage => _enrollmentErrorMessage;

  Future<void> loadSubjects(String accessToken) async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _subjects = await _subjectService.getSubjects(accessToken);
    } catch (error) {
      _subjects = const [];
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAvailableSubjects(String accessToken) async {
    if (_isLoadingAvailable) return;
    _isLoadingAvailable = true;
    _availableErrorMessage = null;
    notifyListeners();

    try {
      _availableSubjects = await _enrollmentService.getAvailableSubjects(
        accessToken,
      );
    } catch (error) {
      _availableSubjects = const [];
      _availableErrorMessage = _messageFrom(error);
    } finally {
      _isLoadingAvailable = false;
      notifyListeners();
    }
  }

  Future<void> loadMySubjects(String accessToken) async {
    if (_isLoadingMine) return;
    _isLoadingMine = true;
    _mySubjectsErrorMessage = null;
    notifyListeners();

    try {
      _mySubjects = await _enrollmentService.getMySubjects(accessToken);
    } catch (error) {
      _mySubjects = const [];
      _mySubjectsErrorMessage = _messageFrom(error);
    } finally {
      _isLoadingMine = false;
      notifyListeners();
    }
  }

  Future<bool> enroll({
    required int subjectId,
    required String accessToken,
  }) async {
    if (_enrollingSubjectIds.contains(subjectId)) return false;

    _enrollingSubjectIds.add(subjectId);
    _enrollmentErrorMessage = null;
    notifyListeners();

    try {
      await _enrollmentService.enroll(
        subjectId: subjectId,
        accessToken: accessToken,
      );
      await Future.wait([
        loadAvailableSubjects(accessToken),
        loadMySubjects(accessToken),
      ]);
      return true;
    } catch (error) {
      _enrollmentErrorMessage = _messageFrom(error);
      return false;
    } finally {
      _enrollingSubjectIds.remove(subjectId);
      notifyListeners();
    }
  }

  String _messageFrom(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
