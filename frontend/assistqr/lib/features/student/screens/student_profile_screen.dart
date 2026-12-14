import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/models/auth_user.dart';
import '../../auth/logout_button.dart';

class StudentProfileScreen extends StatelessWidget {
  const StudentProfileScreen({super.key, required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final fullName = '${user.firstName} ${user.lastName}'.trim();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Mi perfil', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 24),
          Card(
            color: AppColors.surface,
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    child: Text(
                      _initials(user),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    fullName,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Estudiante',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _ProfileField(
            icon: Icons.person_outline_rounded,
            label: 'Nombre completo',
            value: fullName,
          ),
          _ProfileField(
            icon: Icons.email_outlined,
            label: 'Correo electrónico',
            value: user.email,
          ),
          _ProfileField(
            icon: Icons.badge_outlined,
            label: 'Rol',
            value: user.role.toUpperCase(),
          ),
          _ProfileField(
            icon: Icons.tag_rounded,
            label: 'Identificador',
            value: user.id.toString(),
          ),
          const SizedBox(height: 8),
          Text(
            'Los datos del perfil provienen de tu cuenta institucional.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          const LogoutButton(),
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

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.primary,
          child: Icon(icon),
        ),
        title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(value, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
    );
  }
}
