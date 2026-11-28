import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/router/app_router.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/data/providers/ride_providers.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ride = ref.watch(rideProvider);

    if (ride == null) {
      return const Scaffold(
        body: Center(child: Text('No ride data')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xl),

              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.success.withValues(alpha: 0.1),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 48,
                ),
              ).animate().scale(
                    begin: const Offset(0.5, 0.5),
                    end: const Offset(1.0, 1.0),
                    duration: 500.ms,
                    curve: Curves.elasticOut,
                  ),

              const SizedBox(height: AppSpacing.xl),

              Text('Ride Completed!', style: AppTypography.headlineLarge)
                  .animate()
                  .fadeIn(delay: 200.ms),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Thanks for riding with Ridex',
                style: AppTypography.bodyMedium,
              ).animate().fadeIn(delay: 300.ms),

              const SizedBox(height: AppSpacing.xxxl),

              RidexCard(
                child: Column(
                  children: [
                    Text('Total Fare', style: AppTypography.bodyMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      ride.fare.formattedTotal,
                      style: AppTypography.fareDisplay,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    StatusBadge(
                      label: ride.vehicleTier.displayName,
                      color: AppColors.primary,
                      icon: Icons.directions_car_rounded,
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 400.ms, duration: 400.ms),

              const SizedBox(height: AppSpacing.xl),

              RidexCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Trip Details', style: AppTypography.titleMedium),
                    const SizedBox(height: AppSpacing.lg),

                    _DetailRow(
                      icon: Icons.circle,
                      iconColor: AppColors.pickupMarker,
                      label: 'Pickup',
                      value: ride.pickup.address,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _DetailRow(
                      icon: Icons.location_on_rounded,
                      iconColor: AppColors.dropoffMarker,
                      label: 'Drop-off',
                      value: ride.dropoff.address,
                    ),

                    const Divider(height: AppSpacing.xxl),

                    Row(
                      children: [
                        Expanded(
                          child: _InfoTile(
                            label: 'Distance',
                            value: ride.fare.formattedDistance,
                            icon: Icons.straighten_rounded,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: AppColors.divider,
                        ),
                        Expanded(
                          child: _InfoTile(
                            label: 'Duration',
                            value: ride.fare.formattedDuration,
                            icon: Icons.timer_rounded,
                          ),
                        ),
                      ],
                    ),

                    if (ride.requestedAt != null) ...[
                      const Divider(height: AppSpacing.xxl),
                      _DetailRow(
                        icon: Icons.access_time_rounded,
                        iconColor: AppColors.textSecondary,
                        label: 'Requested at',
                        value: DateFormat('h:mm a, MMM d')
                            .format(ride.requestedAt!),
                      ),
                    ],
                  ],
                ),
              ).animate().fadeIn(delay: 500.ms, duration: 400.ms),

              const SizedBox(height: AppSpacing.xl),

              RidexCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Fare Breakdown', style: AppTypography.titleMedium),
                    const SizedBox(height: AppSpacing.lg),

                    _FareRow(label: 'Base fare', amount: ride.fare.baseFare),
                    const SizedBox(height: AppSpacing.sm),
                    _FareRow(
                      label:
                          'Distance (${ride.fare.formattedDistance})',
                      amount: ride.fare.distanceFare,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _FareRow(
                      label:
                          'Time (${ride.fare.formattedDuration})',
                      amount: ride.fare.timeFare,
                    ),

                    if (ride.fare.surgeMultiplier != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _FareRow(
                        label:
                            'Surge (${ride.fare.surgeMultiplier!.toStringAsFixed(1)}x)',
                        amount: 0,
                        isHighlight: true,
                      ),
                    ],

                    const Divider(height: AppSpacing.xxl),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total', style: AppTypography.titleLarge),
                        Text(
                          ride.fare.formattedTotal,
                          style: AppTypography.titleLarge.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 600.ms, duration: 400.ms),

              const SizedBox(height: AppSpacing.xl),

              if (ride.driver != null)
                RidexCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your Driver', style: AppTypography.titleMedium),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.primarySurface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.person_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ride.driver!.name,
                                    style: AppTypography.titleSmall),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        color: AppColors.warning, size: 14),
                                    const SizedBox(width: 2),
                                    Text(
                                      ride.driver!.rating.toStringAsFixed(1),
                                      style: AppTypography.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: List.generate(5, (i) {
                              return Icon(
                                Icons.star_rounded,
                                color: i < 4
                                    ? AppColors.warning
                                    : AppColors.divider,
                                size: 24,
                              );
                            }),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 700.ms, duration: 400.ms),

              const SizedBox(height: AppSpacing.xxxl),

              RidexButton(
                label: 'Done',
                onPressed: () {
                  ref.read(rideProvider.notifier).reset();
                  context.go(AppRoutes.home);
                },
              ).animate().fadeIn(delay: 800.ms),

              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 16),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTypography.bodySmall),
              Text(value, style: AppTypography.titleSmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.textTertiary, size: 20),
        const SizedBox(height: 4),
        Text(value, style: AppTypography.titleSmall),
        Text(label, style: AppTypography.bodySmall),
      ],
    );
  }
}

class _FareRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool isHighlight;

  const _FareRow({
    required this.label,
    required this.amount,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodyMedium.copyWith(
            color: isHighlight ? AppColors.accent : null,
          ),
        ),
        Text(
          '৳${amount.toStringAsFixed(0)}',
          style: AppTypography.bodyMedium.copyWith(
            color: isHighlight ? AppColors.accent : AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
