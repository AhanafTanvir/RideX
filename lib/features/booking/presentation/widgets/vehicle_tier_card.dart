import 'package:flutter/material.dart';
import 'package:ridex/core/theme/app_theme.dart';
import 'package:ridex/data/models/ride_models.dart';

class VehicleTierCard extends StatelessWidget {
  final VehicleTier tier;
  final FareEstimate? fare;
  final bool isSelected;
  final VoidCallback onTap;

  const VehicleTierCard({
    super.key,
    required this.tier,
    this.fare,
    this.isSelected = false,
    required this.onTap,
  });

  Color get _tierColor {
    switch (tier) {
      case VehicleTier.bike:
        return AppColors.bikeTier;
      case VehicleTier.cng:
        return AppColors.cngTier;
      case VehicleTier.carMini:
        return AppColors.carMiniTier;
      case VehicleTier.carPlus:
        return AppColors.carPlusTier;
    }
  }

  IconData get _tierIcon {
    switch (tier) {
      case VehicleTier.bike:
        return Icons.two_wheeler_rounded;
      case VehicleTier.cng:
        return Icons.electric_rickshaw_rounded;
      case VehicleTier.carMini:
        return Icons.directions_car_rounded;
      case VehicleTier.carPlus:
        return Icons.directions_car_filled_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 140,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected
              ? _tierColor.withValues(alpha: 0.08)
              : AppColors.surfaceVariant,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(
            color: isSelected ? _tierColor : AppColors.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(_tierIcon, color: _tierColor, size: 24),
                const Spacer(),
                if (isSelected)
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _tierColor,
                    ),
                    child: const Icon(Icons.check, color: Colors.white, size: 14),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              tier.displayName,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  fare?.formattedTotal ?? '—',
                  style: AppTypography.titleSmall.copyWith(
                    color: _tierColor,
                  ),
                ),
                const Spacer(),
                Text(
                  '${tier.capacity}',
                  style: AppTypography.labelSmall,
                ),
                const SizedBox(width: 2),
                const Icon(Icons.person, size: 12, color: AppColors.textTertiary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
