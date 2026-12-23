import 'package:flutter/material.dart';

import '../../data/backend_config.dart';
import '../../data/firebase/firebase_bootstrap.dart';
import '../constants/app_strings.dart';
import '../theme/app_colors.dart';

/// Displays honest real-time Firebase initialization status.
class BackendStatusBanner extends StatelessWidget {
  const BackendStatusBanner({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final connected = FirebaseBootstrap.isInitialized;

    final bgColor = connected
        ? (isDark
            ? AppColors.success.withValues(alpha: 0.16)
            : AppColors.successBg)
        : (isDark
            ? AppColors.warning.withValues(alpha: 0.16)
            : const Color(0xFFFFFBEB));
    final borderColor = connected
        ? AppColors.success.withValues(alpha: 0.4)
        : (isDark
            ? AppColors.achievement.withValues(alpha: 0.45)
            : const Color(0xFFFCD34D));
    final fgColor = connected
        ? AppColors.success
        : (isDark ? const Color(0xFFFDE68A) : AppColors.warning);

    final title = connected
        ? 'Firebase Connected (${BackendConfig.projectId})'
        : AppStrings.backendPendingTitle;
    final message = connected
        ? 'Firebase Auth, Cloud Firestore (${BackendConfig.firestoreRegion}), '
            'and FCM are active with local SQLite offline persistence.'
        : (FirebaseBootstrap.lastError != null
            ? 'Fallback to local SQLite mode. Init error: ${FirebaseBootstrap.lastError}'
            : AppStrings.backendPendingMessage);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            connected ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
            size: 18,
            color: fgColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
