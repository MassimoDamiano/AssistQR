import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../attendance/screens/class_attendances_screen.dart';
import '../../subjects/screens/teacher_subjects_screen.dart';
import '../models/teacher_class_summary.dart';
import '../providers/class_provider.dart';
import 'class_detail_screen.dart';

class TeacherAllClassesScreen extends StatefulWidget {
  const TeacherAllClassesScreen({
    super.key,
    required this.accessToken,
    this.attendanceMode = false,
  });

  final String accessToken;
  final bool attendanceMode;

  @override
  State<TeacherAllClassesScreen> createState() =>
      _TeacherAllClassesScreenState();
}

class _TeacherAllClassesScreenState extends State<TeacherAllClassesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() {
    return context.read<ClassProvider>().loadClasses(widget.accessToken);
  }

  Future<void> _openClass(TeacherClassSummary classSummary) async {
    if (widget.attendanceMode) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ClassAttendancesScreen(
            accessToken: widget.accessToken,
            classSummary: classSummary,
          ),
        ),
      );
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ClassDetailScreen(
          accessToken: widget.accessToken,
          classSummary: classSummary,
        ),
      ),
    );
    if (mounted) await _load();
  }

  void _openSubjects() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TeacherSubjectsScreen(accessToken: widget.accessToken),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ClassProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.attendanceMode ? 'Asistencias' : 'Mis clases'),
        actions: [
          IconButton(
            key: const Key('openTeacherSubjectsButton'),
            tooltip: 'Administrar materias',
            onPressed: _openSubjects,
            icon: const Icon(Icons.menu_book_outlined),
          ),
        ],
      ),
      body: SafeArea(child: _buildContent(provider)),
    );
  }

  Widget _buildContent(ClassProvider provider) {
    if (provider.isLoading && provider.classes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null && provider.classes.isEmpty) {
      return _MessageState(
        icon: Icons.error_outline_rounded,
        message: provider.errorMessage!,
        actionLabel: 'Reintentar',
        onAction: _load,
      );
    }

    if (provider.classes.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 100),
            const Icon(
              Icons.event_busy_outlined,
              size: 68,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 18),
            Text(
              'Todavía no tenés clases',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Entrá a tus materias para crear la primera clase.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _openSubjects,
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Ir a materias'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: provider.classes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final classSummary = provider.classes[index];
          return _AllClassCard(
            classSummary: classSummary,
            attendanceMode: widget.attendanceMode,
            onTap: () => _openClass(classSummary),
          );
        },
      ),
    );
  }
}

class _AllClassCard extends StatelessWidget {
  const _AllClassCard({
    required this.classSummary,
    required this.attendanceMode,
    required this.onTap,
  });

  final TeacherClassSummary classSummary;
  final bool attendanceMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = classSummary.sessionDate;
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';

    return Card(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      classSummary.className,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  _StatusLabel(status: classSummary.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                classSummary.subjectName,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Text(
                '$dateLabel · ${_time(classSummary.startTime)} a ${_time(classSummary.endTime)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              Text(
                '${classSummary.attendanceCount} ${classSummary.attendanceCount == 1 ? 'presente' : 'presentes'}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: ValueKey(
                    '${attendanceMode ? 'classAttendances' : 'classDetail'}-${classSummary.classSessionId}',
                  ),
                  onPressed: onTap,
                  icon: Icon(
                    attendanceMode
                        ? Icons.groups_rounded
                        : Icons.arrow_forward_rounded,
                  ),
                  label: Text(attendanceMode ? 'Ver presentes' : 'Ver detalle'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _time(String value) {
    return value.length >= 5 ? value.substring(0, 5) : value;
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status.toUpperCase()) {
      'OPEN' => ('Abierta', AppColors.success),
      'CLOSED' => ('Cerrada', AppColors.textSecondary),
      'SCHEDULED' => ('Programada', AppColors.warning),
      _ => (status, AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(icon, size: 64, color: AppColors.error),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
