import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/models/auth_user.dart';
import '../../auth/providers/auth_provider.dart';
import '../../classes/screens/create_class_screen.dart';
import '../../subjects/screens/teacher_subjects_screen.dart';
import 'teacher_profile_screen.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key, required this.user});

  final AuthUser user;

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _selectedBody(context),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => _selectTab(context, index),
        destinations: const [
          NavigationDestination(
            key: Key('teacherHomeNavigation'),
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            key: Key('teacherClassesNavigation'),
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Clases',
          ),
          NavigationDestination(
            key: Key('teacherAttendanceNavigation'),
            icon: Icon(Icons.assessment_outlined),
            selectedIcon: Icon(Icons.assessment_rounded),
            label: 'Asistencia',
          ),
          NavigationDestination(
            key: Key('teacherProfileNavigation'),
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  Widget _selectedBody(BuildContext context) {
    switch (_selectedIndex) {
      case 1:
        final token = _accessToken(context, showMessage: false);
        return token == null
            ? const Center(child: Text('No hay una sesión activa.'))
            : TeacherSubjectsScreen(accessToken: token);
      case 2:
        final token = _accessToken(context, showMessage: false);
        return token == null
            ? const Center(child: Text('No hay una sesión activa.'))
            : TeacherSubjectsScreen(accessToken: token, attendanceMode: true);
      case 3:
        return TeacherProfileScreen(user: widget.user);
      default:
        return _TeacherDashboard(
          user: widget.user,
          onOpenProfile: () => _selectTab(context, 3),
          onCreateClass: _openCreateClass,
          onOpenSubjects: () => _openSubjects(context),
          onOpenAttendanceHistory: () => _selectTab(context, 2),
        );
    }
  }

  void _selectTab(BuildContext context, int index) {
    if ((index == 1 || index == 2) && _accessToken(context) == null) return;
    setState(() => _selectedIndex = index);
  }

  void _openSubjects(BuildContext context) {
    final token = _accessToken(context);
    if (token == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TeacherSubjectsScreen(accessToken: token),
      ),
    );
  }

  Future<void> _openCreateClass() async {
    final token = _accessToken(context);
    if (token == null) return;

    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateClassScreen(accessToken: token),
      ),
    );
    if (!mounted || created != true) return;

    setState(() => _selectedIndex = 1);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Clase creada. Abrí su detalle cuando quieras generar el QR.',
        ),
        backgroundColor: AppColors.success,
      ),
    );
  }

  String? _accessToken(BuildContext context, {bool showMessage = true}) {
    final token = context.read<AuthProvider>().loginResponse?.accessToken;
    if (token == null && showMessage) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay una sesión activa.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return token;
  }
}

class _TeacherDashboard extends StatelessWidget {
  const _TeacherDashboard({
    required this.user,
    required this.onOpenProfile,
    required this.onCreateClass,
    required this.onOpenSubjects,
    required this.onOpenAttendanceHistory,
  });

  final AuthUser user;
  final VoidCallback onOpenProfile;
  final VoidCallback onCreateClass;
  final VoidCallback onOpenSubjects;
  final VoidCallback onOpenAttendanceHistory;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                InkWell(
                  key: const Key('teacherHeaderProfileButton'),
                  onTap: onOpenProfile,
                  customBorder: const CircleBorder(),
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    child: Text(
                      _initials(user),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bienvenido, ${user.firstName}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Docente',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.school_outlined, color: Colors.white),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _TeacherActionCard(
            key: const Key('teacherCreateClassCard'),
            icon: Icons.add_circle_outline_rounded,
            color: AppColors.primary,
            title: 'Crear clase',
            description: 'Programá una clase y luego generá su código QR.',
            onTap: onCreateClass,
          ),
          const SizedBox(height: 14),
          _TeacherActionCard(
            key: const Key('teacherSubjectsCard'),
            icon: Icons.menu_book_rounded,
            color: AppColors.success,
            title: 'Mis materias',
            description: 'Consultá las materias que tenés asignadas.',
            onTap: onOpenSubjects,
          ),
          const SizedBox(height: 14),
          _TeacherActionCard(
            key: const Key('teacherAttendanceHistoryCard'),
            icon: Icons.bar_chart_rounded,
            color: const Color(0xFF7E57C2),
            title: 'Consultar asistencias',
            description: 'Elegí una clase para revisar sus registros.',
            onTap: onOpenAttendanceHistory,
          ),
        ],
      ),
    );
  }

  String _initials(AuthUser user) {
    final first = user.firstName.trim();
    final last = user.lastName.trim();
    return '${first.isEmpty ? '' : first[0]}${last.isEmpty ? '' : last[0]}'
        .toUpperCase();
  }
}

class _TeacherActionCard extends StatelessWidget {
  const _TeacherActionCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: color.withValues(alpha: 0.14),
                foregroundColor: color,
                child: Icon(icon, size: 29),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 5),
                    Text(description),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
