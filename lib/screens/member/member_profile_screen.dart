import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/gym_model.dart';

class MemberProfileScreen extends StatelessWidget {
  const MemberProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final service = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: FutureBuilder<GymModel?>(
          future: user?.gymId != null ? service.getGym(user!.gymId!) : Future.value(null),
          builder: (context, snapshot) {
            return Text(
              snapshot.data?.name.toUpperCase() ?? 'GYMFLOW',
              style: AppTextStyles.titleMd,
            );
          },
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('MY ACCOUNT', style: AppTextStyles.headlineLg),
            const SizedBox(height: 32),

            // Avatar + name card
            Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  color: AppColors.primary,
                  child: Center(
                    child: Text(
                      user?.name.substring(0, 2).toUpperCase() ?? 'ME',
                      style: AppTextStyles.headlineMd.copyWith(color: AppColors.onPrimary, fontSize: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name.toUpperCase() ?? '',
                        style: AppTextStyles.titleLg.copyWith(fontSize: 22),
                      ),
                      Text(
                        user?.email ?? '',
                        style: AppTextStyles.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(border: Border.all(color: AppColors.primary)),
                        child: Text(
                          'GYM MEMBER',
                          style: AppTextStyles.labelSm.copyWith(fontSize: 9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),

            // Settings rows
            _SectionLabel('ACCOUNT ACTIONS'),
            const SizedBox(height: 12),
            ...[
              _SettingsRow(icon: Icons.person_outline, title: 'EDIT PROFILE', subtitle: 'Name, phone & preferences'),
              _SettingsRow(icon: Icons.notifications_active_outlined, title: 'NOTIFICATIONS', subtitle: 'Class alerts & reminders'),
            ],
            const SizedBox(height: 40),

            _SectionLabel('SUPPORT'),
            const SizedBox(height: 12),
            _SettingsRow(icon: Icons.help_outline, title: 'CONTACT GYM', subtitle: 'Reach out to your owner'),
            const SizedBox(height: 48),

            Center(
              child: OutlinedButton.icon(
                onPressed: () => context.read<AuthProvider>().signOut(),
                icon: const Icon(Icons.logout, size: 18),
                label: Text('LOGOUT', style: AppTextStyles.labelMd),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: const RoundedRectangleBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(label, style: AppTextStyles.caption.copyWith(letterSpacing: 3.0));
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SettingsRow({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(border: Border.all(color: AppColors.outlineVariant)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          color: AppColors.primary,
          child: Icon(icon, color: AppColors.onPrimary, size: 20),
        ),
        title: Text(title, style: AppTextStyles.labelLg.copyWith(letterSpacing: 1.0)),
        subtitle: Text(subtitle,
            style: AppTextStyles.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {},
      ),
    );
  }
}
