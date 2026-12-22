import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../features/announcements/announcements_screen.dart';
import '../../features/attendance/attendance_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/evaluations/evaluations_screen.dart';
import '../../features/fees/fees_screen.dart';
import '../../features/homework/homework_screen.dart';
import '../../features/performance_history/performance_history_screen.dart';
import '../../features/results/results_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/students/students_screen.dart';
import '../constants/app_strings.dart';

class _NavDestination {
  const _NavDestination({
    required this.keyId,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String keyId;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Role-aware adaptive navigation shell (bottom nav on mobile, rail on tablet).
class AppScaffoldShell extends StatefulWidget {
  const AppScaffoldShell({super.key});

  @override
  State<AppScaffoldShell> createState() => _AppScaffoldShellState();
}

class _AppScaffoldShellState extends State<AppScaffoldShell> {
  String _activeKey = 'dashboard';

  List<_NavDestination> _destinationsForRole(BuildContext context) {
    final user = AppScope.of(context).currentUser!;

    if (user.isAdmin) {
      return const [
        _NavDestination(
          keyId: 'dashboard',
          label: 'Home',
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard_rounded,
        ),
        _NavDestination(
          keyId: 'students',
          label: 'Students',
          icon: Icons.groups_outlined,
          selectedIcon: Icons.groups_rounded,
        ),
        _NavDestination(
          keyId: 'evaluations',
          label: 'Evaluate',
          icon: Icons.emoji_emotions_outlined,
          selectedIcon: Icons.emoji_emotions_rounded,
        ),
        _NavDestination(
          keyId: 'more',
          label: 'Modules',
          icon: Icons.grid_view_outlined,
          selectedIcon: Icons.grid_view_rounded,
        ),
        _NavDestination(
          keyId: 'settings',
          label: 'Settings',
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings_rounded,
        ),
      ];
    }

    if (user.isTeacher) {
      return const [
        _NavDestination(
          keyId: 'dashboard',
          label: 'Home',
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard_rounded,
        ),
        _NavDestination(
          keyId: 'students',
          label: 'Students',
          icon: Icons.groups_outlined,
          selectedIcon: Icons.groups_rounded,
        ),
        _NavDestination(
          keyId: 'attendance',
          label: 'Attend',
          icon: Icons.fact_check_outlined,
          selectedIcon: Icons.fact_check_rounded,
        ),
        _NavDestination(
          keyId: 'evaluations',
          label: 'Evaluate',
          icon: Icons.emoji_emotions_outlined,
          selectedIcon: Icons.emoji_emotions_rounded,
        ),
        _NavDestination(
          keyId: 'more',
          label: 'More',
          icon: Icons.grid_view_outlined,
          selectedIcon: Icons.grid_view_rounded,
        ),
      ];
    }

    if (user.isStudent) {
      return const [
        _NavDestination(
          keyId: 'dashboard',
          label: 'Home',
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard_rounded,
        ),
        _NavDestination(
          keyId: 'homework',
          label: 'Work',
          icon: Icons.assignment_outlined,
          selectedIcon: Icons.assignment_rounded,
        ),
        _NavDestination(
          keyId: 'history',
          label: 'Progress',
          icon: Icons.timeline_outlined,
          selectedIcon: Icons.timeline_rounded,
        ),
        _NavDestination(
          keyId: 'results',
          label: 'Results',
          icon: Icons.grading_outlined,
          selectedIcon: Icons.grading_rounded,
        ),
        _NavDestination(
          keyId: 'more',
          label: 'More',
          icon: Icons.grid_view_outlined,
          selectedIcon: Icons.grid_view_rounded,
        ),
      ];
    }

    // Parent role
    return const [
      _NavDestination(
        keyId: 'dashboard',
        label: 'Home',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      _NavDestination(
        keyId: 'history',
        label: 'Progress',
        icon: Icons.timeline_outlined,
        selectedIcon: Icons.timeline_rounded,
      ),
      _NavDestination(
        keyId: 'attendance',
        label: 'Attend',
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check_rounded,
      ),
      _NavDestination(
        keyId: 'fees',
        label: 'Fees',
        icon: Icons.account_balance_wallet_outlined,
        selectedIcon: Icons.account_balance_wallet_rounded,
      ),
      _NavDestination(
        keyId: 'more',
        label: 'More',
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
      ),
    ];
  }

  Widget _buildMoreHub(BuildContext context) {
    final user = AppScope.of(context).currentUser!;
    final modules = <(String, String, IconData)>[
      ('attendance', 'Attendance', Icons.fact_check_rounded),
      ('homework', 'Homework', Icons.assignment_rounded),
      if (!user.isTeacher)
        ('fees', 'Fee Records & Status', Icons.account_balance_wallet_rounded),
      ('results', 'Academic Results', Icons.grading_rounded),
      ('evaluations', 'Faculty Evaluations', Icons.emoji_emotions_rounded),
      ('history', 'Performance History', Icons.timeline_rounded),
      ('announcements', 'Announcements', Icons.campaign_rounded),
      ('settings', 'Settings & Status', Icons.settings_rounded),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Campus Modules',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < modules.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  leading: Icon(modules[i].$3),
                  title: Text(modules[i].$2),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => setState(() => _activeKey = modules[i].$1),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    return switch (_activeKey) {
      'dashboard' => DashboardScreen(
          onNavigateToModule: (key) => setState(() => _activeKey = key),
        ),
      'students' => const StudentsScreen(),
      'attendance' => const AttendanceScreen(),
      'homework' => const HomeworkScreen(),
      'fees' => const FeesScreen(),
      'results' => const ResultsScreen(),
      'evaluations' => const EvaluationsScreen(),
      'history' => const PerformanceHistoryScreen(),
      'announcements' => const AnnouncementsScreen(),
      'settings' => const SettingsScreen(),
      'more' => _buildMoreHub(context),
      _ => DashboardScreen(
          onNavigateToModule: (key) => setState(() => _activeKey = key),
        ),
    };
  }

  String _titleForKey(String key) => switch (key) {
        'dashboard' => AppStrings.appName,
        'students' => 'Students',
        'attendance' => 'Attendance',
        'homework' => 'Homework',
        'fees' => 'Fees',
        'results' => 'Results',
        'evaluations' => 'Evaluations',
        'history' => 'Performance History',
        'announcements' => 'Announcements',
        'settings' => 'Settings',
        'more' => 'Modules',
        _ => AppStrings.appName,
      };

  @override
  Widget build(BuildContext context) {
    final destinations = _destinationsForRole(context);
    final selectedIndex =
        destinations.indexWhere((d) => d.keyId == _activeKey);
    final navIndex = selectedIndex >= 0 ? selectedIndex : 0;
    final user = AppScope.of(context).currentUser!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 720;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _titleForKey(_activeKey),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(
                  child: Chip(
                    label: Text(
                      user.role.label,
                      style: const TextStyle(fontSize: 12),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
            ],
          ),
          body: Row(
            children: [
              if (useRail) ...[
                NavigationRail(
                  selectedIndex: navIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (index) {
                    setState(() => _activeKey = destinations[index].keyId);
                  },
                  destinations: destinations
                      .map(
                        (d) => NavigationRailDestination(
                          icon: Icon(d.icon),
                          selectedIcon: Icon(d.selectedIcon),
                          label: Text(d.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(child: _buildBody(context)),
            ],
          ),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: navIndex,
                  onDestinationSelected: (index) {
                    setState(() => _activeKey = destinations[index].keyId);
                  },
                  destinations: destinations
                      .map(
                        (d) => NavigationDestination(
                          icon: Icon(d.icon),
                          selectedIcon: Icon(d.selectedIcon),
                          label: d.label,
                        ),
                      )
                      .toList(),
                ),
        );
      },
    );
  }
}
