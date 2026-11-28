import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/core/router/app_router.dart';
import 'package:ridex/core/widgets/common_widgets.dart';
import 'package:ridex/data/providers/ride_providers.dart';

/// Location card with pickup and destination inputs
class LocationCard extends ConsumerWidget {
  const LocationCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pickup = ref.watch(pickupLocationProvider);

    return RidexCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        children: [
          // Pickup row
          LocationInputRow(
            icon: Icons.circle,
            iconColor: AppColors.pickupMarker,
            hint: 'Current location',
            value: pickup?.address,
            onTap: null, // Current location is auto-detected
          ),

          // Dotted divider
          Padding(
            padding: const EdgeInsets.only(left: 34),
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Center(
                    child: Column(
                      children: List.generate(3, (i) {
                        return Container(
                          width: 2,
                          height: 4,
                          margin: const EdgeInsets.symmetric(vertical: 1),
                          color: AppColors.textTertiary.withValues(alpha: 0.4),
                        );
                      }),
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
          ),

          // Destination row
          LocationInputRow(
            icon: Icons.location_on_rounded,
            iconColor: AppColors.dropoffMarker,
            hint: 'Where to?',
            onTap: () => context.push(AppRoutes.searchDestination),
          ),
        ],
      ),
    );
  }
}
