import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/security/access_policy.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/section_header.dart';
import '../shared/access_denied_view.dart';

class FeesScreen extends StatelessWidget {
  const FeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    if (user.isTeacher) {
      return const AccessDeniedView(moduleName: 'Fee Records');
    }

    final records = controller.feeRepository.listVisibleTo(user);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SectionHeader(
          title: 'Fee Records & Status',
          subtitle: AccessPolicy.canManageFees(user)
              ? 'Institution fee ledger management'
              : 'Permitted fee status for your account',
        ),
        const SizedBox(height: AppSpacing.md),
        if (records.isEmpty)
          const EmptyStateCard(
            icon: Icons.account_balance_wallet_rounded,
            title: 'No Fee Records',
            message: AppStrings.noDataNotice,
          ),
      ],
    );
  }
}
