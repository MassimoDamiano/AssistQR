import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/current_location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/models/auth_user.dart';
import '../../auth/providers/auth_provider.dart';
import '../../attendance/screens/attendance_history_screen.dart';
import '../../attendance/screens/attendance_scanner_screen.dart';
import '../../enrollments/screens/available_subjects_screen.dart';
import '../../enrollments/screens/student_subjects_screen.dart';
import 'student_profile_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key, required this.user});

  final AuthUser user;

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  final _locationService = const CurrentLocationService();
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestLocation());
  }

  Future<void> _requestLocation() async {
    try {
      final position = await _locationService.getCurrentPosition();
      if (kDebugMode) {
        debugPrint(
          'Ubicación en StudentHome: '
          'lat=${position.latitude}, '
          'lng=${position.longitude}, '
          'precisión=${position.accuracy} m',
        );
      }
    } catch (_) {
      // El rechazo no bloquea el home. Se vuelve a pedir al registrar asistencia.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _selectedBody(context),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => _selectTab(context, index),
        destinations: const [
          NavigationDestination(
            key: Key('studentHomeNavigation'),
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            key: Key('studentHistoryNavigation'),
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Historial',
          ),
          NavigationDestination(
            key: Key('studentProfileNavigation'),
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
        final accessToken = _accessToken(context, showMessage: false);
        if (accessToken == null) {
          return const Center(child: Text('No hay una sesión activa.'));
        }
        return AttendanceHistoryScreen(accessToken: accessToken);
      case 2:
        return StudentProfileScreen(user: widget.user);
      default:
        return _buildDashboard(context);
    }
  }

  Widget _buildDashboard(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          _buildHeader(context),
          const SizedBox(height: 24),
          Text(
            'Acciones rápidas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('scanAttendanceCard'),
              onTap: () => _openScanner(context),
              child: const Padding(
                padding: EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0x26FFFFFF),
                      foregroundColor: Colors.white,
                      child: Icon(Icons.qr_code_scanner_rounded, size: 32),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Escanear QR',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Registrá tu asistencia',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Mis materias',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => _openMySubjects(context),
                child: const Text('Ver todas'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _DashboardTile(
            key: const Key('studentSubjectsCard'),
            icon: Icons.library_books_rounded,
            title: 'Materias inscriptas',
            subtitle: 'Consultá tus materias y docentes.',
            onTap: () => _openMySubjects(context),
          ),
          const SizedBox(height: 10),
          _DashboardTile(
            key: const Key('availableSubjectsCard'),
            icon: Icons.add_circle_outline_rounded,
            title: 'Explorar materias',
            subtitle: 'Buscá nuevas materias para inscribirte.',
            onTap: () => _openAvailableSubjects(context),
          ),
          const SizedBox(height: 24),
          Text('Mi asistencia', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _DashboardTile(
            icon: Icons.history_rounded,
            title: 'Historial de asistencias',
            subtitle: 'Consultá tus registros agrupados por materia.',
            onTap: () => _selectTab(context, 1),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          InkWell(
            key: const Key('studentHeaderProfileButton'),
            onTap: () => _selectTab(context, 2),
            customBorder: const CircleBorder(),
            child: CircleAvatar(
              radius: 25,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              child: Text(
                _initials,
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
                  'Hola, ${widget.user.firstName}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Estudiante',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const Icon(Icons.school_outlined, color: Colors.white),
        ],
      ),
    );
  }

  String get _initials {
    final first = widget.user.firstName.trim();
    final last = widget.user.lastName.trim();
    return '${first.isEmpty ? '' : first[0]}${last.isEmpty ? '' : last[0]}'
        .toUpperCase();
  }

  void _selectTab(BuildContext context, int index) {
    if (index == 1 && _accessToken(context) == null) return;
    setState(() => _selectedIndex = index);
  }

  void _openScanner(BuildContext context) {
    final accessToken = _accessToken(context);
    if (accessToken == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AttendanceScannerScreen(accessToken: accessToken),
      ),
    );
  }

  void _openMySubjects(BuildContext context) {
    final accessToken = _accessToken(context);
    if (accessToken == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentSubjectsScreen(accessToken: accessToken),
      ),
    );
  }

  void _openAvailableSubjects(BuildContext context) {
    final accessToken = _accessToken(context);
    if (accessToken == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AvailableSubjectsScreen(accessToken: accessToken),
      ),
    );
  }

  String? _accessToken(BuildContext context, {bool showMessage = true}) {
    final accessToken = context.read<AuthProvider>().loginResponse?.accessToken;
    if (accessToken == null && showMessage) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay una sesión activa.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return accessToken;
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 1,
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.primary,
          child: Icon(icon),
        ),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
