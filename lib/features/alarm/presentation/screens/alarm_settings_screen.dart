import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/data/models/ride_models.dart';
import 'package:ridex/data/providers/ride_providers.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AlarmSettingsScreen extends ConsumerWidget {
  const AlarmSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarmConfig = ref.watch(alarmConfigProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Arrival Alarm'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Alarm toggle
            RidexCard(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: alarmConfig.enabled
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      color: alarmConfig.enabled
                          ? AppColors.primary
                          : AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Arrival Alarm',
                            style: AppTypography.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          'Get alerted when driver is nearby',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: alarmConfig.enabled,
                    onChanged: (value) {
                      ref.read(alarmConfigProvider.notifier).state =
                          alarmConfig.copyWith(enabled: value);
                    },
                    activeTrackColor: AppColors.primary,
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms),

            const SizedBox(height: AppSpacing.xxl),

            // Trigger type
            Text('Trigger When', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.md),

            Row(
              children: [
                Expanded(
                  child: RidexCard(
                    isSelected:
                        alarmConfig.triggerType == AlarmTriggerType.distance,
                    onTap: () {
                      ref.read(alarmConfigProvider.notifier).state =
                          alarmConfig.copyWith(
                              triggerType: AlarmTriggerType.distance);
                    },
                    child: Column(
                      children: [
                        Icon(
                          Icons.straighten_rounded,
                          color: alarmConfig.triggerType ==
                                  AlarmTriggerType.distance
                              ? AppColors.primary
                              : AppColors.textTertiary,
                          size: 28,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text('By Distance', style: AppTypography.labelMedium),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: RidexCard(
                    isSelected:
                        alarmConfig.triggerType == AlarmTriggerType.time,
                    onTap: () {
                      ref.read(alarmConfigProvider.notifier).state =
                          alarmConfig.copyWith(
                              triggerType: AlarmTriggerType.time);
                    },
                    child: Column(
                      children: [
                        Icon(
                          Icons.timer_rounded,
                          color: alarmConfig.triggerType ==
                                  AlarmTriggerType.time
                              ? AppColors.primary
                              : AppColors.textTertiary,
                          size: 28,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text('By Time', style: AppTypography.labelMedium),
                      ],
                    ),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 100.ms, duration: 300.ms),

            const SizedBox(height: AppSpacing.xxl),

            // Distance threshold
            if (alarmConfig.triggerType == AlarmTriggerType.distance) ...[
              Text('Distance Threshold', style: AppTypography.titleMedium),
              const SizedBox(height: AppSpacing.md),
              _DistanceSelector(
                selected: alarmConfig.distanceThresholdMeters,
                onChanged: (value) {
                  ref.read(alarmConfigProvider.notifier).state =
                      alarmConfig.copyWith(distanceThresholdMeters: value);
                },
              ).animate().fadeIn(delay: 200.ms, duration: 300.ms),
            ] else ...[
              Text('Time Threshold', style: AppTypography.titleMedium),
              const SizedBox(height: AppSpacing.md),
              _TimeSelector(
                selected: alarmConfig.timeThresholdMinutes,
                onChanged: (value) {
                  ref.read(alarmConfigProvider.notifier).state =
                      alarmConfig.copyWith(timeThresholdMinutes: value);
                },
              ).animate().fadeIn(delay: 200.ms, duration: 300.ms),
            ],

            const SizedBox(height: AppSpacing.xxl),

            // Alert options
            Text('Alert Type', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.md),

            RidexCard(
              child: Column(
                children: [
                  _ToggleRow(
                    icon: Icons.volume_up_rounded,
                    label: 'Play Sound',
                    subtitle: 'Loud alarm sound',
                    value: alarmConfig.playSound,
                    onChanged: (value) {
                      ref.read(alarmConfigProvider.notifier).state =
                          alarmConfig.copyWith(playSound: value);
                    },
                  ),
                  const Divider(),
                  _ToggleRow(
                    icon: Icons.vibration_rounded,
                    label: 'Vibrate',
                    subtitle: 'Device vibration pattern',
                    value: alarmConfig.vibrate,
                    onChanged: (value) {
                      ref.read(alarmConfigProvider.notifier).state =
                          alarmConfig.copyWith(vibrate: value);
                    },
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 300.ms, duration: 300.ms),

            const SizedBox(height: AppSpacing.xxxl),

            // Info text
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.08),
                borderRadius: AppRadius.cardRadius,
                border: Border.all(
                  color: AppColors.info.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outlined,
                      color: AppColors.info, size: 20),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'The alarm will trigger only once per ride when the driver crosses your set threshold. It won\'t repeat to avoid disturbance.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.info,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 400.ms, duration: 300.ms),
          ],
        ),
      ),
    );
  }
}

class _DistanceSelector extends StatelessWidget {
  final double selected;
  final ValueChanged<double> onChanged;

  const _DistanceSelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const options = [200.0, 300.0, 500.0, 1000.0];
    const labels = ['200m', '300m', '500m', '1 km'];

    return Row(
      children: List.generate(options.length, (i) {
        final isSelected = selected == options[i];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: i < options.length - 1 ? AppSpacing.sm : 0,
            ),
            child: GestureDetector(
              onTap: () => onChanged(options[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
                  borderRadius: AppRadius.buttonRadius,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.divider,
                  ),
                ),
                child: Center(
                  child: Text(
                    labels[i],
                    style: AppTypography.labelMedium.copyWith(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _TimeSelector extends StatelessWidget {
  final double selected;
  final ValueChanged<double> onChanged;

  const _TimeSelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const options = [1.0, 2.0, 3.0, 5.0];
    const labels = ['1 min', '2 min', '3 min', '5 min'];

    return Row(
      children: List.generate(options.length, (i) {
        final isSelected = selected == options[i];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: i < options.length - 1 ? AppSpacing.sm : 0,
            ),
            child: GestureDetector(
              onTap: () => onChanged(options[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
                  borderRadius: AppRadius.buttonRadius,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.divider,
                  ),
                ),
                child: Center(
                  child: Text(
                    labels[i],
                    style: AppTypography.labelMedium.copyWith(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.titleSmall),
                Text(subtitle, style: AppTypography.bodySmall),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
