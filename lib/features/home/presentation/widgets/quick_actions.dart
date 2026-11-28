import 'package:flutter/material.dart';
import 'package:ridex/core/theme/app_theme.dart';

/// Quick action tiles on home screen
class QuickActions extends StatelessWidget {
  const QuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    const actions = [
      _QuickAction('Ride', Icons.directions_car_rounded, AppColors.primary),
      _QuickAction('Bike', Icons.two_wheeler_rounded, AppColors.bikeTier),
      _QuickAction('CNG', Icons.electric_rickshaw_rounded, AppColors.cngTier),
      _QuickAction('Parcel', Icons.inventory_2_outlined, AppColors.accent),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick actions', style: AppTypography.titleSmall),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: actions.map((action) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _QuickActionTile(action: action),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _QuickAction {
  final String label;
  final IconData icon;
  final Color color;

  const _QuickAction(this.label, this.icon, this.color);
}

class _QuickActionTile extends StatelessWidget {
  final _QuickAction action;

  const _QuickActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: action.color.withValues(alpha: 0.08),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: action.color.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(action.icon, color: action.color, size: 28),
          const SizedBox(height: AppSpacing.xs),
          Text(
            action.label,
            style: AppTypography.labelMedium.copyWith(
              color: action.color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
