import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../models/attendance_history_item.dart';
import '../providers/attendance_provider.dart';

enum _HistoryPeriod { all, last7Days, last30Days }

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key, required this.accessToken});

  final String accessToken;

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  int _selectedSubjectId = 0;
  _HistoryPeriod _selectedPeriod = _HistoryPeriod.last30Days;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() =>
      context.read<AttendanceProvider>().loadMyHistory(widget.accessToken);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Historial de asistencias')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _buildContent(provider),
        ),
      ),
    );
  }

  Widget _buildContent(AttendanceProvider provider) {
    if (provider.isLoadingHistory && provider.myHistory.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 220),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }

    final error = provider.historyErrorMessage;
    if (error != null && provider.myHistory.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          const Icon(Icons.cloud_off_rounded, size: 54, color: AppColors.error),
          const SizedBox(height: 16),
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: _load, child: const Text('Reintentar')),
        ],
      );
    }

    if (provider.myHistory.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          const Icon(Icons.history_rounded, size: 58, color: AppColors.primary),
          const SizedBox(height: 16),
          Text(
            'Todavía no tenés asistencias registradas.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Cuando registres una asistencia, va a aparecer acá.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    final subjects = <int, String>{};
    for (final item in provider.myHistory) {
      subjects[item.subjectId] = item.subjectName;
    }
    final subjectEntries = subjects.entries.toList()
      ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    final filtered = _filterHistory(provider.myHistory);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            'Mi historial',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Filtrar por materia',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          key: const Key('historySubjectFilter'),
          initialValue: _selectedSubjectId,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.book_outlined),
          ),
          items: [
            const DropdownMenuItem(value: 0, child: Text('Todas')),
            ...subjectEntries.map(
              (entry) => DropdownMenuItem(
                value: entry.key,
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: (value) => setState(() => _selectedSubjectId = value ?? 0),
        ),
        const SizedBox(height: 14),
        Text(
          'Filtrar por fecha',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<_HistoryPeriod>(
          key: const Key('historyPeriodFilter'),
          initialValue: _selectedPeriod,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.calendar_today_outlined),
          ),
          items: const [
            DropdownMenuItem(
              value: _HistoryPeriod.last7Days,
              child: Text('Últimos 7 días'),
            ),
            DropdownMenuItem(
              value: _HistoryPeriod.last30Days,
              child: Text('Últimos 30 días'),
            ),
            DropdownMenuItem(
              value: _HistoryPeriod.all,
              child: Text('Todas las fechas'),
            ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _selectedPeriod = value);
          },
        ),
        const SizedBox(height: 20),
        const _HistoryTableHeader(),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Text(
              'No hay registros para los filtros seleccionados.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ...filtered.map((item) => _HistoryTableRow(item: item)),
        const SizedBox(height: 14),
        Text(
          'El historial muestra asistencias registradas. El backend actual no informa ausencias.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  List<AttendanceHistoryItem> _filterHistory(
    List<AttendanceHistoryItem> history,
  ) {
    final now = DateTime.now();
    final cutoff = switch (_selectedPeriod) {
      _HistoryPeriod.last7Days => now.subtract(const Duration(days: 7)),
      _HistoryPeriod.last30Days => now.subtract(const Duration(days: 30)),
      _HistoryPeriod.all => null,
    };

    final filtered = history.where((item) {
      final matchesSubject =
          _selectedSubjectId == 0 || item.subjectId == _selectedSubjectId;
      final matchesDate =
          cutoff == null ||
          !item.sessionDate.isBefore(
            DateTime(cutoff.year, cutoff.month, cutoff.day),
          );
      return matchesSubject && matchesDate;
    }).toList();
    filtered.sort((a, b) => b.sessionDate.compareTo(a.sessionDate));
    return filtered;
  }
}

class _HistoryTableHeader extends StatelessWidget {
  const _HistoryTableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: const Row(
        children: [
          Expanded(flex: 2, child: _HeaderText('Fecha')),
          Expanded(flex: 3, child: _HeaderText('Materia')),
          Expanded(flex: 2, child: _HeaderText('Estado')),
        ],
      ),
    );
  }
}

class _HeaderText extends StatelessWidget {
  const _HeaderText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _HistoryTableRow extends StatelessWidget {
  const _HistoryTableRow({required this.item});

  final AttendanceHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final date = item.sessionDate;
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          left: BorderSide(color: AppColors.border),
          right: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(dateLabel)),
          Expanded(
            flex: 3,
            child: Text(item.subjectName, overflow: TextOverflow.ellipsis),
          ),
          const Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _PresentLabel(),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresentLabel extends StatelessWidget {
  const _PresentLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'Presente',
        style: TextStyle(
          color: AppColors.success,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
