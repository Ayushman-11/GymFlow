import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/gym_model.dart';

class OwnerProfileScreen extends StatelessWidget {
  const OwnerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final service = FirestoreService();
    final gymId = user?.gymId ?? '';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: FutureBuilder<GymModel?>(
          future: gymId.isNotEmpty ? service.getGym(gymId) : Future.value(null),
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
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile hero
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(border: Border.all(color: AppColors.onSurface)),
                        child: Row(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              color: AppColors.surfaceContainerHigh,
                              child: Center(
                                child: Icon(Icons.fitness_center, size: 36, color: AppColors.onSurface),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'GYM NAME',
                                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceVariant),
                                  ),
                                  FutureBuilder<GymModel?>(
                                    future: gymId.isNotEmpty ? service.getGym(gymId) : Future.value(null),
                                    builder: (context, snapshot) {
                                      return Text(
                                        snapshot.data?.name.toUpperCase() ?? 'MY GYM',
                                        style: AppTextStyles.titleLg,
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    color: AppColors.primary,
                                    child: Text(
                                      'PREMIUM OWNER',
                                      style: AppTextStyles.labelSm.copyWith(
                                        color: AppColors.onPrimary,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        color: AppColors.primary,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'OWNER',
                              style: AppTextStyles.caption.copyWith(
                                                color: AppColors.onPrimary.withValues(alpha: 0.6),
                                letterSpacing: 2.0,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              user?.name.split(' ').first ?? 'OWNER',
                              style: AppTextStyles.titleLg.copyWith(
                                color: AppColors.onPrimary,
                                fontSize: 18,
                              ),
                            ),
                            Text(
                              user?.email ?? '',
                              style: AppTextStyles.bodyMd.copyWith(
                                                color: AppColors.onPrimary.withValues(alpha: 0.6),
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Account actions
                  _SectionLabel('ACCOUNT ACTIONS'),
                  const SizedBox(height: 12),
                  ...[
                    _SettingsRow(icon: Icons.person_outline, title: 'EDIT PROFILE', subtitle: 'Personal info & gym identity', onTap: () {}),
                    _SettingsRow(icon: Icons.settings_outlined, title: 'GYM SETTINGS', subtitle: 'Manage pricing & plans', onTap: () => context.push('/owner/gym-settings')),
                    _SettingsRow(icon: Icons.notifications_active_outlined, title: 'NOTIFICATIONS', subtitle: 'Alerts, member apps & marketing', onTap: () {}),
                  ],
                  const SizedBox(height: 32),

                  // Preferences
                  _SectionLabel('APP PREFERENCES'),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: AppColors.surfaceContainerLow,
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          color: AppColors.primary,
                          child: const Icon(Icons.dark_mode_outlined, color: AppColors.onPrimary),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('DARK MODE', style: AppTextStyles.labelMd),
                              Text('Switch theme visuals',
                                  style: AppTextStyles.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 12)),
                            ],
                          ),
                        ),
                        Switch(
                          value: false,
                          onChanged: (_) {},
                          activeThumbColor: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Support card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    color: AppColors.primary,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MEMBER SUPPORT',
                            style: AppTextStyles.caption.copyWith(
                                              color: AppColors.onPrimary.withValues(alpha: 0.6),
                              letterSpacing: 2.0,
                            )),
                        const SizedBox(height: 8),
                        Text(
                          'Need help with GymFlow?',
                          style: AppTextStyles.titleLg.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Our premium concierge service is available 24/7 for Elite Gym Owners.',
                          style: AppTextStyles.bodyMd.copyWith(
                            color: AppColors.onPrimary.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.support_agent_outlined, size: 18, color: AppColors.onSurface),
                          label: Text('CONTACT SUPPORT', style: AppTextStyles.labelSm),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.onPrimary,
                            side: BorderSide.none,
                            shape: const RoundedRectangleBorder(),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Logout
                  OutlinedButton.icon(
                    onPressed: () => context.read<AuthProvider>().signOut(),
                    icon: const Icon(Icons.logout, size: 18),
                    label: Text('LOGOUT FROM GYMFLOW', style: AppTextStyles.labelMd),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: const RoundedRectangleBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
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
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(letterSpacing: 3.0),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  const _SettingsRow({required this.icon, required this.title, required this.subtitle, this.onTap})
;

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
        subtitle: Text(subtitle, style: AppTextStyles.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
