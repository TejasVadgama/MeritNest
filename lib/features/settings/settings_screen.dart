import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/widgets/backend_status_banner.dart';
import '../../core/widgets/section_header.dart';
import '../../data/backend_config.dart';
import '../evaluations/classification_policy_screen.dart';

/// Application settings, backend status, classification policy status, and sign-out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.currentUser!;
    final config = controller.evaluationRepository.config;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionHeader(
          title: 'Settings & System Status',
          subtitle: 'Backend connection, appearance & policy controls',
        ),
        const SizedBox(height: 12),
        const BackendStatusBanner(),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.lock_person_rounded),
                title: Text('Authentication'),
                subtitle: Text(BackendConfig.authProviderStatus),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.storage_rounded),
                title: Text('Database'),
                subtitle: Text(BackendConfig.databaseStatus),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.notifications_active_rounded),
                title: Text('Push Notifications'),
                subtitle: Text(BackendConfig.messagingStatus),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_rounded),
                title: const Text('Dark Theme'),
                value: controller.themeMode == ThemeMode.dark,
                onChanged: (_) => controller.toggleThemeMode(),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.tune_rounded),
                title: const Text('Classification Policy'),
                subtitle: Text(
                  config.isReadyForClassification
                      ? 'v${config.policyVersion} • Approved institutional thresholds active'
                      : 'Unconfigured — awaiting Admin/HOD approval',
                ),
                trailing: Text(
                  AccessPolicy.canConfigureClassificationPolicy(user)
                      ? 'Manage'
                      : 'Read Only',
                ),
                onTap: AccessPolicy.canConfigureClassificationPolicy(user)
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ClassificationPolicyScreen(),
                          ),
                        );
                      }
                    : null,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout_rounded),
                title: const Text('Exit Local Session'),
                subtitle: Text('Signed in as ${user.role.label}'),
                onTap: () => controller.signOut(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
