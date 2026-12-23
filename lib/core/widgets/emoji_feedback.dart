import 'package:flutter/material.dart';

import '../../domain/enums/evaluation_enums.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Displays an emoji feedback indicator paired with its readable text label.
class EmojiFeedbackBadge extends StatelessWidget {
  const EmojiFeedbackBadge({
    super.key,
    required this.rating,
    this.compact = false,
  });

  final EmojiRating rating;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = switch (rating) {
      EmojiRating.excellent => AppColors.successBg,
      EmojiRating.strong => const Color(0xFFCCFBF1),
      EmojiRating.developing => const Color(0xFFE0F2FE),
      EmojiRating.needsFocus => AppColors.warningBg,
      EmojiRating.requiresSupport => AppColors.dangerBg,
    };
    final fg = switch (rating) {
      EmojiRating.excellent => AppColors.success,
      EmojiRating.strong => AppColors.secondary,
      EmojiRating.developing => AppColors.info,
      EmojiRating.needsFocus => AppColors.warning,
      EmojiRating.requiresSupport => AppColors.danger,
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(rating.emoji, style: TextStyle(fontSize: compact ? 13 : 15)),
          const SizedBox(width: 5),
          Text(
            rating.label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive emoji-based feedback selector with descriptive text labels.
class EmojiFeedbackPicker extends StatelessWidget {
  const EmojiFeedbackPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final EmojiRating? selected;
  final ValueChanged<EmojiRating> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: EmojiRating.values.map((rating) {
        final isSelected = selected == rating;
        return ChoiceChip(
          selected: isSelected,
          onSelected: (_) => onChanged(rating),
          label: Text('${rating.emoji} ${rating.label}'),
          selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
        );
      }).toList(),
    );
  }
}
