import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ridex/core/config/app_config.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/router/app_router.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/providers/ride_providers.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(appRoleProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Profile & Settings'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            // Profile card
            RidexCard(
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Demo User', style: AppTypography.headlineMedium),
                  Text('+880 1234 567890', style: AppTypography.bodyMedium),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.warning, size: 18),
                      const SizedBox(width: 4),
                      Text('4.9', style: AppTypography.titleSmall),
                      const SizedBox(width: 8),
                      Text('• 42 rides', style: AppTypography.bodySmall),
                    ],
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms),

            const SizedBox(height: AppSpacing.xxl),

            // Current mode
            RidexCard(
              child: Row(
                children: [
                  Icon(
                    role == AppRole.rider
                        ? Icons.person_rounded
                        : Icons.local_taxi_rounded,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Current Mode', style: AppTypography.titleSmall),
                        Text(
                          role == AppRole.rider
                              ? 'Rider Mode'
                              : 'Driver Mode',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(
                    label: role == AppRole.rider ? 'Rider' : 'Driver',
                    color: AppColors.primary,
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 100.ms, duration: 300.ms),

            const SizedBox(height: AppSpacing.xl),

            // Settings
            Text(
              'Settings',
              style: AppTypography.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),

            RidexCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingsTile(
                    icon: Icons.notifications_active_outlined,
                    label: 'Arrival Alarm',
                    subtitle: 'Configure alarm triggers',
                    onTap: () => context.push(AppRoutes.alarmSettings),
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.language_rounded,
                    label: 'Language',
                    subtitle: 'English',
                    onTap: () {},
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.dark_mode_outlined,
                    label: 'Theme',
                    subtitle: 'Light',
                    onTap: () {},
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.info_outline_rounded,
                    label: 'About Ridex',
                    subtitle: 'v1.0.0',
                    onTap: () {},
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 200.ms, duration: 300.ms),

            const SizedBox(height: AppSpacing.xl),

            // App mode indicator
            if (AppConfig.isMockMode)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.08),
                  borderRadius: AppRadius.cardRadius,
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.science_outlined,
                        color: AppColors.accent, size: 24),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Simulation Mode Active',
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColors.accent,
                            ),
                          ),
                          Text(
                            'Using mock data. Set APP_MODE=live in .env for real APIs.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 300.ms, duration: 300.ms),

            const SizedBox(height: AppSpacing.xxxl),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(label, style: AppTypography.titleSmall),
      subtitle: Text(subtitle, style: AppTypography.bodySmall),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textTertiary,
      ),
      onTap: onTap,
    );
  }
}
