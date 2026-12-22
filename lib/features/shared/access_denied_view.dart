import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';

/// Shared RBAC-guarded view rendered when a user lacks permission.
class AccessDeniedView extends StatelessWidget {
  const AccessDeniedView({
    super.key,
    required this.moduleName,
  });

  final String moduleName;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        EmptyStateCard(
          icon: Icons.lock_outline_rounded,
          title: 'Access Restricted',
          message:
              'Your active role is not authorized to access the $moduleName module.',
        ),
      ],
    );
  }
}
