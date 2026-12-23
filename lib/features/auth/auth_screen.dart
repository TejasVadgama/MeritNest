import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/backend_status_banner.dart';
import '../../data/firebase/firebase_auth_repository.dart';
import '../../data/firebase/firebase_bootstrap.dart';
import '../../domain/enums/user_role.dart';

enum _AuthTab { signIn, register, reset }

/// Production authentication gate with Firebase Email/Password auth
/// (Sign In, Student-only Registration, Password Reset) and a clearly
/// separated Local Demo Workspace section for offline/faculty preview.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // Firebase Auth controllers
  _AuthTab _activeTab = _AuthTab.signIn;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _displayNameController = TextEditingController();
  bool _obscurePassword = true;
  bool _authLoading = false;
  String? _authError;
  String? _authSuccess;

  // Local preview / demo state
  UserRole _selectedRole = UserRole.adminHod;
  final _nameController = TextEditingController();
  bool _loadDemoRecords = false;
  bool _isEnteringLocal = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submitFirebaseAuth() async {
    setState(() {
      _authError = null;
      _authSuccess = null;
    });

    final controller = AppScope.of(context);
    final authRepo = controller.authRepository;
    if (authRepo is! FirebaseAuthRepository) {
      setState(() => _authError = 'Firebase Auth is not initialized.');
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final displayName = _displayNameController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _authError = 'Enter a valid email address.');
      return;
    }
    if (_activeTab != _AuthTab.reset && password.length < 6) {
      setState(() => _authError = 'Password must be at least 6 characters.');
      return;
    }
    if (_activeTab == _AuthTab.register && displayName.isEmpty) {
      setState(() => _authError = 'Enter your full name.');
      return;
    }

    setState(() => _authLoading = true);
    try {
      switch (_activeTab) {
        case _AuthTab.signIn:
          final user = await authRepo.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          await controller.setAuthenticatedUser(user);
        case _AuthTab.register:
          // Public registration ALWAYS creates least-privilege Student accounts.
          final user = await authRepo.registerWithEmailAndPassword(
            displayName: displayName,
            email: email,
            password: password,
          );
          await controller.setAuthenticatedUser(user);
        case _AuthTab.reset:
          await authRepo.sendPasswordResetEmail(email);
          if (mounted) {
            setState(
              () => _authSuccess =
                  'Password reset email sent to $email (check inbox/spam).',
            );
          }
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _authError = e.message);
    } catch (e) {
      if (mounted) setState(() => _authError = 'Authentication error: $e');
    } finally {
      if (mounted) setState(() => _authLoading = false);
    }
  }

  Future<void> _enterLocalWorkspace() async {
    setState(() => _isEnteringLocal = true);
    try {
      await AppScope.of(context).enterLocalWorkspace(
        role: _selectedRole,
        displayName: _nameController.text,
        loadDemoRecords: _loadDemoRecords,
      );
    } finally {
      if (mounted) setState(() => _isEnteringLocal = false);
    }
  }

  Widget _buildFirebaseAuthCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Account Sign In',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<_AuthTab>(
              segments: const [
                ButtonSegment(value: _AuthTab.signIn, label: Text('Sign In')),
                ButtonSegment(value: _AuthTab.register, label: Text('Register')),
                ButtonSegment(value: _AuthTab.reset, label: Text('Reset')),
              ],
              selected: {_activeTab},
              onSelectionChanged: (next) => setState(() {
                _activeTab = next.first;
                _authError = null;
                _authSuccess = null;
              }),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_activeTab == _AuthTab.register) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: const Text(
                  'Public registration creates Student accounts only. '
                  'Admin/HOD, Teacher, and Parent roles require institutional provisioning.',
                  style: TextStyle(fontSize: 12, color: AppColors.info),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _displayNameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Full Name *',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email Address *',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            if (_activeTab != _AuthTab.reset) ...[
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submitFirebaseAuth(),
                decoration: InputDecoration(
                  labelText: 'Password *',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
            ],
            if (_authError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _authError!,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (_authSuccess != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _authSuccess!,
                style: const TextStyle(
                  color: AppColors.success,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: _authLoading ? null : _submitFirebaseAuth,
              icon: _authLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _activeTab == _AuthTab.register
                          ? Icons.person_add_rounded
                          : _activeTab == _AuthTab.reset
                              ? Icons.mail_outline_rounded
                              : Icons.login_rounded,
                      size: 18,
                    ),
              label: Text(
                switch (_activeTab) {
                  _AuthTab.signIn => 'Sign In',
                  _AuthTab.register => 'Create Student Account',
                  _AuthTab.reset => 'Send Reset Link',
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocalWorkspaceCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Open Local Workspace',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Choose a role to inspect its scoped navigation and permissions. No institutional data is preloaded.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ...UserRole.values.map((role) {
              final selected = _selectedRole == role;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _selectedRole = role),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        width: selected ? 1.6 : 1,
                      ),
                      color: selected
                          ? theme.colorScheme.primary.withValues(alpha: 0.06)
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 20,
                          color: selected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                role.label,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                role.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _enterLocalWorkspace(),
              decoration: const InputDecoration(
                labelText: 'Session label (optional)',
                hintText: 'Leave blank for default role label',
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Load synthetic demo records',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Adds clearly labeled DEMO records locally (never uploaded to Firebase).',
              ),
              value: _loadDemoRecords,
              onChanged: (val) => setState(() => _loadDemoRecords = val),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isEnteringLocal ? null : _enterLocalWorkspace,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: Text(
                _isEnteringLocal
                    ? 'Opening...'
                    : 'Continue as ${_selectedRole.label}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firebaseReady = FirebaseBootstrap.isInitialized;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/branding/meritnest_logo.png',
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.school_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.appName,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              AppStrings.tagline,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const BackendStatusBanner(),
                  const SizedBox(height: 20),
                  if (firebaseReady) ...[
                    _buildFirebaseAuthCard(theme),
                    const SizedBox(height: AppSpacing.md),
                    Card(
                      child: ExpansionTile(
                        leading: const Icon(Icons.science_outlined),
                        title: const Text(
                          'Local Demo Workspace',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('Offline preview only (not Firebase)'),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                              left: AppSpacing.sm,
                              right: AppSpacing.sm,
                              bottom: AppSpacing.sm,
                            ),
                            child: _buildLocalWorkspaceCard(theme),
                          ),
                        ],
                      ),
                    ),
                  ] else
                    _buildLocalWorkspaceCard(theme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
