import 'package:flutter/material.dart';

import '../../domain/enums/evaluation_enums.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Badge displaying the classification tier, explicitly distinguishing
/// incomplete and policy-unconfigured evaluations from Bronze.
class TierBadge extends StatelessWidget {
  const TierBadge({
    super.key,
    required this.tier,
  });

  final PerformanceTier tier;

  @override
  Widget build(BuildContext context) {
    final (fg, bg, icon) = switch (tier) {
      PerformanceTier.gold => (
          AppColors.gold,
          AppColors.goldBg,
          Icons.workspace_premium_rounded,
        ),
      PerformanceTier.silver => (
          AppColors.silver,
          AppColors.silverBg,
          Icons.military_tech_rounded,
        ),
      PerformanceTier.bronze => (
          AppColors.bronze,
          AppColors.bronzeBg,
          Icons.emoji_events_rounded,
        ),
      PerformanceTier.belowThreshold => (
          AppColors.danger,
          AppColors.dangerBg,
          Icons.trending_down_rounded,
        ),
      PerformanceTier.incomplete => (
          AppColors.incomplete,
          AppColors.incompleteBg,
          Icons.pending_actions_rounded,
        ),
      PerformanceTier.unconfigured => (
          AppColors.unconfigured,
          AppColors.unconfiguredBg,
          Icons.tune_rounded,
        ),
    };

    return _StatusPill(label: tier.label, icon: icon, fg: fg, bg: bg);
  }
}

/// Neutral badge communicating whether the institutional classification policy
/// is approved — distinct from student Gold/Silver/Bronze awards.
class PolicyStatusBadge extends StatelessWidget {
  const PolicyStatusBadge({
    super.key,
    required this.isApproved,
  });

  final bool isApproved;

  @override
  Widget build(BuildContext context) {
    if (isApproved) {
      return const _StatusPill(
        label: 'Policy Approved',
        icon: Icons.verified_rounded,
        fg: AppColors.success,
        bg: AppColors.successBg,
      );
    }
    return const _StatusPill(
      label: 'Policy Unconfigured',
      icon: Icons.tune_rounded,
      fg: AppColors.unconfigured,
      bg: AppColors.unconfiguredBg,
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.icon,
    required this.fg,
    required this.bg,
  });

  final String label;
  final IconData icon;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: fg.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
