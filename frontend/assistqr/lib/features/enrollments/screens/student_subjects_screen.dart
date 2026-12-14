import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../subjects/providers/subject_provider.dart';
import '../widgets/enrollment_subject_card.dart';
import 'available_subjects_screen.dart';

class StudentSubjectsScreen extends StatefulWidget {
  const StudentSubjectsScreen({super.key, required this.accessToken});

  final String accessToken;

  @override
  State<StudentSubjectsScreen> createState() => _StudentSubjectsScreenState();
}

class _StudentSubjectsScreenState extends State<StudentSubjectsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() {
    return context.read<SubjectProvider>().loadMySubjects(widget.accessToken);
  }

  Future<void> _explore() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AvailableSubjectsScreen(accessToken: widget.accessToken),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SubjectProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Mis materias')),
      body: SafeArea(
        child: RefreshIndicator(onRefresh: _load, child: _content(provider)),
      ),
    );
  }

  Widget _content(SubjectProvider provider) {
    if (provider.isLoadingMine && provider.mySubjects.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = provider.mySubjectsErrorMessage;
    if (error != null && provider.mySubjects.isEmpty) {
      return ListView(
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

    if (provider.mySubjects.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 70),
          const Icon(
            Icons.library_books_outlined,
            size: 58,
            color: AppColors.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Todavía no estás inscripto en ninguna materia.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            key: const Key('exploreAvailableSubjectsButton'),
            onPressed: _explore,
            icon: const Icon(Icons.search_rounded),
            label: const Text('Explorar materias'),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: provider.mySubjects.length,
      itemBuilder: (_, index) =>
          EnrollmentSubjectCard(subject: provider.mySubjects[index]),
    );
  }
}
