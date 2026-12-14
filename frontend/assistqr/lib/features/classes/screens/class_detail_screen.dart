import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../attendance/screens/class_attendances_screen.dart';
import '../models/class_session.dart';
import '../models/teacher_class_summary.dart';
import '../providers/class_provider.dart';
import 'class_qr_screen.dart';
import 'edit_class_screen.dart';

class ClassDetailScreen extends StatefulWidget {
  const ClassDetailScreen({
    super.key,
    required this.accessToken,
    required this.classSummary,
  });

  final String accessToken;
  final TeacherClassSummary classSummary;

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  late TeacherClassSummary _classSummary;

  @override
  void initState() {
    super.initState();
    _classSummary = widget.classSummary;
  }

  Future<void> _editClass() async {
    if (!_classSummary.isScheduled) {
      return;
    }

    final updated = await Navigator.of(context).push<ClassSession>(
      MaterialPageRoute<ClassSession>(
        builder: (_) => EditClassScreen(
          accessToken: widget.accessToken,
          classSummary: _classSummary,
        ),
      ),
    );
    if (!mounted || updated == null) {
      return;
    }

    setState(() {
      _classSummary = _classSummary.copyWith(
        className: updated.className,
        sessionDate: updated.sessionDate,
        startTime: updated.startTime,
        endTime: updated.endTime,
        status: updated.status,
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Clase actualizada. El QR anterior quedó invalidado.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _openQr() async {
    final closed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ClassQrScreen(
          accessToken: widget.accessToken,
          classSummary: _classSummary,
        ),
      ),
    );
    if (!mounted || closed != true) {
      return;
    }

    setState(() {
      _classSummary = _classSummary.copyWith(status: 'CLOSED');
    });
  }

  Future<void> _deleteClass() async {
    if (!_classSummary.isScheduled) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar clase'),
        content: const Text(
          'Esta acción no se puede deshacer. ¿Querés eliminar la clase programada?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirmDeleteClassButton'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) {
      return;
    }

    final provider = context.read<ClassProvider>();
    final success = await provider.deleteClass(
      classSessionId: _classSummary.classSessionId,
      accessToken: widget.accessToken,
    );
    if (!mounted) {
      return;
    }
    if (success) {
      Navigator.of(context).pop(true);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          provider.deleteErrorMessage ?? 'No se pudo eliminar la clase.',
        ),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Future<void> _openAttendances() {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ClassAttendancesScreen(
          accessToken: widget.accessToken,
          classSummary: _classSummary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ClassProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de la clase'),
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
                    _classSummary.className,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _classSummary.subjectName,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _StatusLabel(status: _classSummary.status),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    color: AppColors.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          _DetailRow(
                            icon: Icons.calendar_today_outlined,
                            label: 'Fecha',
                            value: _formatDate(_classSummary.sessionDate),
                          ),
                          const Divider(height: 28),
                          _DetailRow(
                            icon: Icons.schedule_outlined,
                            label: 'Horario',
                            value:
                                '${_formatTime(_classSummary.startTime)} a ${_formatTime(_classSummary.endTime)}',
                          ),
                          const Divider(height: 28),
                          _DetailRow(
                            icon: Icons.groups_outlined,
                            label: 'Asistencias',
                            value: _classSummary.attendanceCount.toString(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    key: const Key('openClassAttendancesButton'),
                    onPressed: provider.isDeleting ? null : _openAttendances,
                    icon: const Icon(Icons.groups_rounded),
                    label: const Text('Ver presentes'),
                  ),
                  const SizedBox(height: 12),
                  if (_classSummary.isScheduled)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('editClassButton'),
                          onPressed: provider.isDeleting ? null : _editClass,
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Editar clase'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          key: const Key('deleteClassButton'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                          ),
                          onPressed: provider.isDeleting ? null : _deleteClass,
                          icon: provider.isDeleting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.error,
                                  ),
                                )
                              : const Icon(Icons.delete_outline_rounded),
                          label: Text(
                            provider.isDeleting
                                ? 'Eliminando...'
                                : 'Eliminar clase',
                          ),
                        ),
                      ],
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'Solo las clases programadas se pueden editar o eliminar.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    key: const Key('openClassQrButton'),
                    onPressed: _classSummary.isClosed || provider.isDeleting
                        ? null
                        : _openQr,
                    icon: const Icon(Icons.qr_code_rounded),
                    label: Text(
                      _classSummary.isClosed ? 'Clase cerrada' : 'Generar QR',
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

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatTime(String value) {
    return value.length >= 5 ? value.substring(0, 5) : value;
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 2),
              Text(value, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.toUpperCase();
    final (label, color) = switch (normalizedStatus) {
      'OPEN' => ('Abierta', AppColors.success),
      'CLOSED' => ('Cerrada', AppColors.textSecondary),
      'SCHEDULED' => ('Programada', AppColors.warning),
      _ => (status, AppColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
