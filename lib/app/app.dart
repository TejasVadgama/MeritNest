import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_scaffold_shell.dart';
import '../features/auth/auth_screen.dart';
import 'app_controller.dart';
import 'app_scope.dart';

/// Root MeritNest widget wiring theme, [AppScope], and the auth gate.
class MeritNestApp extends StatefulWidget {
  const MeritNestApp({
    super.key,
    this.controller,
  });

  final AppController? controller;

  @override
  State<MeritNestApp> createState() => _MeritNestAppState();
}

class _MeritNestAppState extends State<MeritNestApp> {
  late final AppController _controller = widget.controller ?? AppController();

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: _controller,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: _controller.themeMode,
            home: _controller.isAuthenticated
                ? const AppScaffoldShell()
                : const AuthScreen(),
          );
        },
      ),
    );
  }
}
