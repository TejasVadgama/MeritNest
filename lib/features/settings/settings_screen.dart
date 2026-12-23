import 'package:flutter/material.dart';

import '../../app/app_cloud_extensions.dart';
import '../../app/app_scope.dart';
import '../../core/security/access_policy.dart';
import '../../core/widgets/backend_status_banner.dart';
import '../../core/widgets/section_header.dart';
import '../../data/backend_config.dart';
import '../../data/firebase/firebase_bootstrap.dart';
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
              ListTile(
                leading: const Icon(Icons.storage_rounded),
                title: const Text('Local Database (SQLite)'),
                subtitle: Text(
                  controller.hasSqlitePersistence
                      ? 'Persistent SQLite storage active on device'
                      : 'In-memory session mode',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.sync_rounded),
                title: const Text('Cloud Synchronization'),
                subtitle: Text(
                  '${controller.syncState.label} • ${controller.pendingSyncCount} pending'
                  '${controller.syncLastError != null ? '\n${controller.syncLastError}' : ''}',
                ),
                trailing: controller.hasSyncEngine
                    ? TextButton(
                        onPressed: () async {
                          final res = await controller.syncNow();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Sync complete: ${res.uploaded} uploaded, '
                                  '${res.failed} failed, '
                                  '${res.skippedConflicts} conflict(s) kept cloud.',
                                ),
                              ),
                            );
                          }
                        },
                        child: const Text('Sync Now'),
                      )
                    : null,
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.cloud_queue_rounded),
                title: Text('Cloud Database'),
                subtitle: Text(BackendConfig.databaseStatus),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notifications_active_rounded),
                title: const Text('Push Notifications'),
                subtitle: const Text(BackendConfig.messagingStatus),
                trailing: FirebaseBootstrap.isInitialized
                    ? TextButton(
                        onPressed: () async {
                          final ok =
                              await controller.enablePushNotifications();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'FCM push notifications registered.'
                                      : 'Push permission denied or unavailable.',
                                ),
                              ),
                            );
                          }
                        },
                        child: const Text('Enable'),
                      )
                    : null,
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
              if (user.isAdmin) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_outlined),
                  title: const Text('Reset Local Database'),
                  subtitle: const Text(
                    'Requires confirmation. Removes all local records.',
                  ),
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Reset Local Database?'),
                        content: const Text(
                          'This will permanently delete all locally stored '
                          'students, attendance, homework, results, fees, '
                          'evaluations, policies, and announcements.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true && context.mounted) {
                      await controller.resetLocalDatabase();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Local database cleared.'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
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
