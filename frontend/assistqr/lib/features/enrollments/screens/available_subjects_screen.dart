import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../subjects/providers/subject_provider.dart';
import '../widgets/enrollment_subject_card.dart';

class AvailableSubjectsScreen extends StatefulWidget {
  const AvailableSubjectsScreen({super.key, required this.accessToken});

  final String accessToken;

  @override
  State<AvailableSubjectsScreen> createState() =>
      _AvailableSubjectsScreenState();
}

class _AvailableSubjectsScreenState extends State<AvailableSubjectsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() {
    return context.read<SubjectProvider>().loadAvailableSubjects(
      widget.accessToken,
    );
  }

  Future<void> _enroll(int subjectId) async {
    final provider = context.read<SubjectProvider>();
    final success = await provider.enroll(
      subjectId: subjectId,
      accessToken: widget.accessToken,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Inscripción realizada correctamente.'
              : provider.enrollmentErrorMessage ??
                    'No se pudo completar la inscripción.',
        ),
        backgroundColor: success ? AppColors.success : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SubjectProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Explorar materias')),
      body: SafeArea(
        child: RefreshIndicator(onRefresh: _load, child: _content(provider)),
      ),
    );
  }

  Widget _content(SubjectProvider provider) {
    if (provider.isLoadingAvailable && provider.availableSubjects.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = provider.availableErrorMessage;
    if (error != null && provider.availableSubjects.isEmpty) {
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

    if (provider.availableSubjects.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 80),
          Icon(
            Icons.check_circle_outline_rounded,
            size: 58,
            color: AppColors.success,
          ),
          SizedBox(height: 16),
          Text(
            'No hay materias disponibles para inscribirte.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: provider.availableSubjects.length,
      itemBuilder: (context, index) {
        final subject = provider.availableSubjects[index];
        final enrolling = provider.isEnrolling(subject.subjectId);
        return EnrollmentSubjectCard(
          subject: subject,
          action: ElevatedButton(
            key: Key('enrollSubject-${subject.subjectId}'),
            onPressed: enrolling ? null : () => _enroll(subject.subjectId),
            child: enrolling
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Inscribirme'),
          ),
        );
      },
    );
  }
}
