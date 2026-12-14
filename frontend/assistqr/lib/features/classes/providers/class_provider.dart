import 'package:flutter/foundation.dart';

import '../models/class_session.dart';
import '../models/create_class_request.dart';
import '../models/qr_class.dart';
import '../models/teacher_class_summary.dart';
import '../models/update_class_request.dart';
import '../services/class_service.dart';

class ClassProvider extends ChangeNotifier {
  ClassProvider({ClassService? classService})
    : _classService = classService ?? ClassService();

  final ClassService _classService;

  List<TeacherClassSummary> _classes = const [];
  bool _isLoading = false;
  bool _isCreating = false;
  String? _errorMessage;
  String? _createErrorMessage;
  ClassSession? _createdClass;
  QrClass? _qrClass;
  bool _isGeneratingQr = false;
  String? _qrErrorMessage;
  bool _isUpdating = false;
  String? _updateErrorMessage;
  ClassSession? _updatedClass;
  bool _isDeleting = false;
  String? _deleteErrorMessage;
  bool _isClosing = false;
  String? _closeErrorMessage;

  List<TeacherClassSummary> get classes => List.unmodifiable(_classes);
  bool get isLoading => _isLoading;
  bool get isCreating => _isCreating;
  String? get errorMessage => _errorMessage;
  String? get createErrorMessage => _createErrorMessage;
  ClassSession? get createdClass => _createdClass;
  QrClass? get qrClass => _qrClass;
  bool get isGeneratingQr => _isGeneratingQr;
  String? get qrErrorMessage => _qrErrorMessage;
  bool get isUpdating => _isUpdating;
  String? get updateErrorMessage => _updateErrorMessage;
  ClassSession? get updatedClass => _updatedClass;
  bool get isDeleting => _isDeleting;
  String? get deleteErrorMessage => _deleteErrorMessage;
  bool get isClosing => _isClosing;
  String? get closeErrorMessage => _closeErrorMessage;

  List<TeacherClassSummary> classesForSubject(int subjectId) {
    return List.unmodifiable(
      _classes.where((classSummary) => classSummary.subjectId == subjectId),
    );
  }

  Future<void> loadClasses(String accessToken) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _classes = await _classService.getClasses(accessToken);
    } catch (error) {
      _classes = const [];
      _errorMessage = _cleanError(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createClass(
    CreateClassRequest request,
    String accessToken,
  ) async {
    _isCreating = true;
    _createErrorMessage = null;
    _createdClass = null;
    notifyListeners();

    try {
      _createdClass = await _classService.createClass(request, accessToken);
      return true;
    } catch (error) {
      _createErrorMessage = _cleanError(error);
      return false;
    } finally {
      _isCreating = false;
      notifyListeners();
    }
  }

  void clearCreateError() {
    _createErrorMessage = null;
  }

  Future<bool> generateQr({
    required int classSessionId,
    required String accessToken,
  }) async {
    _isGeneratingQr = true;
    _qrClass = null;
    _qrErrorMessage = null;
    notifyListeners();

    try {
      _qrClass = await _classService.generateQr(
        classSessionId: classSessionId,
        accessToken: accessToken,
      );
      _classes = _classes
          .map(
            (item) => item.classSessionId == classSessionId
                ? item.copyWith(status: 'OPEN')
                : item,
          )
          .toList(growable: false);
      return true;
    } catch (error) {
      _qrErrorMessage = _cleanError(error);
      return false;
    } finally {
      _isGeneratingQr = false;
      notifyListeners();
    }
  }

  void clearQr() {
    _qrClass = null;
    _qrErrorMessage = null;
  }

  Future<bool> updateClass({
    required int classSessionId,
    required UpdateClassRequest request,
    required String accessToken,
  }) async {
    _isUpdating = true;
    _updateErrorMessage = null;
    _updatedClass = null;
    notifyListeners();

    try {
      final updated = await _classService.updateClass(
        classSessionId: classSessionId,
        request: request,
        accessToken: accessToken,
      );
      _updatedClass = updated;
      _classes = _classes
          .map((classSummary) {
            if (classSummary.classSessionId != classSessionId) {
              return classSummary;
            }
            return classSummary.copyWith(
              className: updated.className,
              sessionDate: updated.sessionDate,
              startTime: updated.startTime,
              endTime: updated.endTime,
              status: updated.status,
            );
          })
          .toList(growable: false);

      if (_qrClass?.classSessionId == classSessionId) {
        _qrClass = null;
        _qrErrorMessage = null;
      }
      return true;
    } catch (error) {
      _updateErrorMessage = _cleanError(error);
      return false;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }

  void clearUpdateError() {
    _updateErrorMessage = null;
    _updatedClass = null;
  }

  Future<bool> deleteClass({
    required int classSessionId,
    required String accessToken,
  }) async {
    _isDeleting = true;
    _deleteErrorMessage = null;
    notifyListeners();

    try {
      await _classService.deleteClass(
        classSessionId: classSessionId,
        accessToken: accessToken,
      );
      _classes = _classes
          .where((item) => item.classSessionId != classSessionId)
          .toList(growable: false);
      if (_qrClass?.classSessionId == classSessionId) {
        _qrClass = null;
        _qrErrorMessage = null;
      }
      return true;
    } catch (error) {
      _deleteErrorMessage = _cleanError(error);
      return false;
    } finally {
      _isDeleting = false;
      notifyListeners();
    }
  }

  Future<bool> closeClass({
    required int classSessionId,
    required String accessToken,
  }) async {
    _isClosing = true;
    _closeErrorMessage = null;
    notifyListeners();

    try {
      await _classService.closeClass(
        classSessionId: classSessionId,
        accessToken: accessToken,
      );
      _classes = _classes
          .map(
            (item) => item.classSessionId == classSessionId
                ? item.copyWith(status: 'CLOSED')
                : item,
          )
          .toList(growable: false);
      if (_qrClass?.classSessionId == classSessionId) {
        _qrClass = null;
        _qrErrorMessage = null;
      }
      return true;
    } catch (error) {
      _closeErrorMessage = _cleanError(error);
      return false;
    } finally {
      _isClosing = false;
      notifyListeners();
    }
  }

  void clearCloseError() {
    _closeErrorMessage = null;
  }

  void clearDeleteError() {
    _deleteErrorMessage = null;
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
