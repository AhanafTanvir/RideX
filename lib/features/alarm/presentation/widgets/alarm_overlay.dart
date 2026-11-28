import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/data/providers/ride_providers.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Full-screen alarm overlay when driver is approaching
class AlarmOverlay extends ConsumerWidget {
  const AlarmOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ride = ref.watch(rideProvider);

    return Material(
      color: Colors.black.withValues(alpha: 0.85),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxxl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated alarm icon
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.alarmRed.withValues(alpha: 0.2),
                  ),
                  child: Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.alarmRed,
                      ),
                      child: const Icon(
                        Icons.notifications_active_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                )
                    .animate(
                      onPlay: (c) => c.repeat(reverse: true),
                    )
                    .scale(
                      begin: const Offset(0.9, 0.9),
                      end: const Offset(1.1, 1.1),
                      duration: 600.ms,
                    ),

                const SizedBox(height: AppSpacing.xxxl),

                // Alert title
                Text(
                  '🚨 Driver Approaching!',
                  style: AppTypography.displayMedium.copyWith(
                    color: Colors.white,
                    fontSize: 28,
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3, end: 0),

                const SizedBox(height: AppSpacing.lg),

                // Alert message
                Text(
                  'Your ${ride?.vehicleTier.displayName ?? "ride"} driver is almost at the pickup point!\n\nGet ready to board.',
                  style: AppTypography.bodyLarge.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 400.ms),

                const SizedBox(height: AppSpacing.lg),

                // Distance/ETA info
                if (ride?.driverDistanceToPickup != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: AppRadius.chipRadius,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      '${(ride!.driverDistanceToPickup! / 1000).toStringAsFixed(1)} km • ${ride.driverEtaToPickup?.toStringAsFixed(0) ?? "?"} min away',
                      style: AppTypography.titleMedium.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ).animate().fadeIn(delay: 500.ms),

                const SizedBox(height: AppSpacing.section),

                // Dismiss button
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ref.read(rideProvider.notifier).dismissAlarm();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 24),
                    label: Text(
                      "I'm at Pickup!",
                      style: AppTypography.buttonText.copyWith(fontSize: 18),
                    ),
                  ),
                ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.3, end: 0),

                const SizedBox(height: AppSpacing.lg),

                // Dismiss text button
                TextButton(
                  onPressed: () {
                    ref.read(rideProvider.notifier).dismissAlarm();
                  },
                  child: Text(
                    'Dismiss Alarm',
                    style: AppTypography.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.6),
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ).animate().fadeIn(delay: 700.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
