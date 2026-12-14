import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../../core/location/current_location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../models/class_session.dart';
import '../models/teacher_class_summary.dart';
import '../models/update_class_request.dart';
import '../providers/class_provider.dart';

class EditClassScreen extends StatefulWidget {
  const EditClassScreen({
    super.key,
    required this.accessToken,
    required this.classSummary,
  });

  final String accessToken;
  final TeacherClassSummary classSummary;

  @override
  State<EditClassScreen> createState() => _EditClassScreenState();
}

class _EditClassScreenState extends State<EditClassScreen> {
  final _classNameController = TextEditingController();
  final _radiusController = TextEditingController();
  final _locationService = const CurrentLocationService();

  late DateTime _sessionDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  Position? _position;
  String? _formError;
  String? _locationError;
  bool _isGettingLocation = false;

  @override
  void initState() {
    super.initState();
    _sessionDate = widget.classSummary.sessionDate;
    _classNameController.text = widget.classSummary.className;
    _startTime = _parseTime(widget.classSummary.startTime);
    _endTime = _parseTime(widget.classSummary.endTime);
    context.read<ClassProvider>().clearUpdateError();
  }

  @override
  void dispose() {
    _classNameController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _sessionDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (selected != null) {
      setState(() {
        _sessionDate = selected;
        _formError = null;
      });
    }
  }

  Future<void> _selectTime({required bool isStart}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );

    if (selected != null) {
      setState(() {
        if (isStart) {
          _startTime = selected;
        } else {
          _endTime = selected;
        }
        _formError = null;
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isGettingLocation = true;
      _locationError = null;
    });

    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) {
        return;
      }
      setState(() {
        _position = position;
        _formError = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _locationError = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final className = _classNameController.text.trim();

    if (!widget.classSummary.isScheduled) {
      setState(() {
        _formError = 'Solo se pueden editar clases programadas.';
      });
      return;
    }
    if (className.isEmpty) {
      setState(() => _formError = 'Ingresá un nombre para la clase.');
      return;
    }
    if (className.length > 150) {
      setState(() {
        _formError = 'El nombre de la clase no puede superar 150 caracteres.';
      });
      return;
    }
    if (_toMinutes(_endTime) <= _toMinutes(_startTime)) {
      setState(() {
        _formError = 'La hora de fin debe ser posterior a la de inicio.';
      });
      return;
    }
    final position = _position;
    if (position == null) {
      setState(() {
        _formError = 'Obtené y confirmá la ubicación actualizada.';
      });
      return;
    }
    if (position.latitude < -90 || position.latitude > 90) {
      setState(() => _formError = 'La latitud debe estar entre -90 y 90.');
      return;
    }
    if (position.longitude < -180 || position.longitude > 180) {
      setState(() {
        _formError = 'La longitud debe estar entre -180 y 180.';
      });
      return;
    }

    final radius = int.tryParse(_radiusController.text.trim());
    if (radius == null || radius <= 0 || radius > 2147483647) {
      setState(() {
        _formError = 'Ingresá un radio válido mayor que cero.';
      });
      return;
    }

    setState(() => _formError = null);
    final request = UpdateClassRequest(
      className: className,
      sessionDate: _sessionDate,
      startTime: (hour: _startTime.hour, minute: _startTime.minute),
      endTime: (hour: _endTime.hour, minute: _endTime.minute),
      latitude: position.latitude,
      longitude: position.longitude,
      allowedRadiusMeters: radius,
    );

    final provider = context.read<ClassProvider>();
    final success = await provider.updateClass(
      classSessionId: widget.classSummary.classSessionId,
      request: request,
      accessToken: widget.accessToken,
    );
    if (!mounted) {
      return;
    }

    if (success && provider.updatedClass != null) {
      Navigator.of(context).pop<ClassSession>(provider.updatedClass);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          provider.updateErrorMessage ?? 'No se pudo actualizar la clase.',
        ),
        backgroundColor: AppColors.error,
      ),
    );
  }

  int _toMinutes(TimeOfDay value) => value.hour * 60 + value.minute;

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 0,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ClassProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar clase'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.classSummary.className,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.classSummary.subjectName,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('editClassNameField'),
                    controller: _classNameController,
                    enabled: !provider.isUpdating,
                    maxLength: 150,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la clase',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    onChanged: (_) {
                      if (_formError != null) {
                        setState(() => _formError = null);
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Al guardar se invalidará cualquier QR generado anteriormente.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  _PickerField(
                    key: const Key('editClassDateField'),
                    icon: Icons.calendar_today_outlined,
                    label: 'Fecha',
                    value: _formatDate(_sessionDate),
                    onTap: provider.isUpdating ? null : _selectDate,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _PickerField(
                          key: const Key('editClassStartTimeField'),
                          icon: Icons.schedule_outlined,
                          label: 'Inicio',
                          value: _startTime.format(context),
                          onTap: provider.isUpdating
                              ? null
                              : () => _selectTime(isStart: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PickerField(
                          key: const Key('editClassEndTimeField'),
                          icon: Icons.schedule_outlined,
                          label: 'Fin',
                          value: _endTime.format(context),
                          onTap: provider.isUpdating
                              ? null
                              : () => _selectTime(isStart: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _EditLocationCard(
                    position: _position,
                    isLoading: _isGettingLocation,
                    errorMessage: _locationError,
                    onGetLocation: provider.isUpdating
                        ? null
                        : _getCurrentLocation,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('editAllowedRadiusField'),
                    controller: _radiusController,
                    enabled: !provider.isUpdating,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nuevo radio permitido (metros)',
                      prefixIcon: Icon(Icons.radar_outlined),
                      helperText: 'Debe ser un número entero mayor que cero.',
                    ),
                  ),
                  if (_formError != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _formError!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ],
                  const SizedBox(height: 28),
                  ElevatedButton.icon(
                    key: const Key('saveClassChangesButton'),
                    onPressed: provider.isUpdating ? null : _submit,
                    icon: provider.isUpdating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      provider.isUpdating ? 'Guardando...' : 'Guardar cambios',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime value) {
    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/${value.year}';
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        child: Text(value),
      ),
    );
  }
}

class _EditLocationCard extends StatelessWidget {
  const _EditLocationCard({
    required this.position,
    required this.isLoading,
    required this.errorMessage,
    required this.onGetLocation,
  });

  final Position? position;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onGetLocation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Nueva ubicación de la clase',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (position != null)
                const Icon(Icons.check_circle, color: AppColors.success),
            ],
          ),
          const SizedBox(height: 12),
          if (position != null) ...[
            Text('Latitud: ${position!.latitude.toStringAsFixed(6)}'),
            const SizedBox(height: 4),
            Text('Longitud: ${position!.longitude.toStringAsFixed(6)}'),
          ] else
            Text(
              'El listado no incluye la ubicación anterior. Confirmá la ubicación actual antes de guardar.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          if (errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(errorMessage!, style: const TextStyle(color: AppColors.error)),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            key: const Key('getEditClassLocationButton'),
            onPressed: isLoading ? null : onGetLocation,
            icon: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
            label: Text(
              isLoading
                  ? 'Obteniendo ubicación...'
                  : position == null
                  ? 'Usar ubicación actual'
                  : 'Actualizar ubicación',
            ),
          ),
        ],
      ),
    );
  }
}
