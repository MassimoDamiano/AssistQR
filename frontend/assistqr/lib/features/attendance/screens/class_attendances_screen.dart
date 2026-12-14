import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../classes/models/teacher_class_summary.dart';
import '../models/teacher_class_attendance.dart';
import '../providers/attendance_provider.dart';

class ClassAttendancesScreen extends StatefulWidget {
  const ClassAttendancesScreen({
    super.key,
    required this.accessToken,
    required this.classSummary,
  });

  final String accessToken;
  final TeacherClassSummary classSummary;

  @override
  State<ClassAttendancesScreen> createState() => _ClassAttendancesScreenState();
}

class _ClassAttendancesScreenState extends State<ClassAttendancesScreen> {
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() {
    return context.read<AttendanceProvider>().loadClassAttendances(
      classSessionId: widget.classSummary.classSessionId,
      accessToken: widget.accessToken,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Presentes')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _buildContent(provider),
        ),
      ),
    );
  }

  Widget _buildContent(AttendanceProvider provider) {
    if (provider.isLoadingClassAttendances) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 220),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }

    final error = provider.classAttendancesErrorMessage;
    if (error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 70),
          const Icon(Icons.cloud_off_rounded, size: 54, color: AppColors.error),
          const SizedBox(height: 16),
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton(
            key: const Key('retryClassAttendancesButton'),
            onPressed: _load,
            child: const Text('Reintentar'),
          ),
        ],
      );
    }

    final attendances = provider.classAttendances;
    if (attendances.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 70),
          const Icon(Icons.groups_outlined, size: 58, color: AppColors.primary),
          const SizedBox(height: 16),
          Text(
            'Todavía no hay estudiantes presentes.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Cuando registren su asistencia aparecerán en esta lista.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      );
    }

    final filteredAttendances = attendances
        .where((attendance) {
          return attendance.fullName.toLowerCase().contains(
            _searchQuery.trim().toLowerCase(),
          );
        })
        .toList(growable: false);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        _ClassHeader(
          className: widget.classSummary.className,
          subjectName: widget.classSummary.subjectName,
          attendanceCount: attendances.length,
          onSearchChanged: (value) => setState(() => _searchQuery = value),
        ),
        const SizedBox(height: 16),
        if (filteredAttendances.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'No hay presentes que coincidan con la búsqueda.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ...filteredAttendances.expand(
            (attendance) => [
              _AttendanceCard(attendance: attendance),
              const SizedBox(height: 10),
            ],
          ),
      ],
    );
  }
}

class _ClassHeader extends StatelessWidget {
  const _ClassHeader({
    required this.className,
    required this.subjectName,
    required this.attendanceCount,
    required this.onSearchChanged,
  });

  final String className;
  final String subjectName;
  final int attendanceCount;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(className, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(subjectName, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 6),
        Text(
          '$attendanceCount ${attendanceCount == 1 ? 'presente' : 'presentes'}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('classAttendancesSearchField'),
          onChanged: onSearchChanged,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            labelText: 'Buscar por nombre',
            hintText: 'Nombre o apellido del estudiante',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
      ],
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.attendance});

  final TeacherClassAttendance attendance;

  @override
  Widget build(BuildContext context) {
    final registeredAt = attendance.registeredAt.toLocal();
    final date =
        '${registeredAt.day.toString().padLeft(2, '0')}/'
        '${registeredAt.month.toString().padLeft(2, '0')}/'
        '${registeredAt.year}';
    final time =
        '${registeredAt.hour.toString().padLeft(2, '0')}:'
        '${registeredAt.minute.toString().padLeft(2, '0')}';

    return Card(
      color: AppColors.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const CircleAvatar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.primary,
          child: Icon(Icons.person_rounded),
        ),
        title: Text(
          attendance.fullName,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Registró: $date a las $time\n'
            'Distancia: ${attendance.distanceMeters.toStringAsFixed(0)} m',
          ),
        ),
        isThreeLine: true,
      ),
    );
  }
}
