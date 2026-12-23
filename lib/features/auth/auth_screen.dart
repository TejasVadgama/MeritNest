import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/backend_config.dart';
import '../../data/firebase/firebase_auth_repository.dart';
import '../../data/firebase/firebase_bootstrap.dart';

enum _AuthTab { signIn, register, reset }

/// Unified production authentication screen for all MeritNest roles.
///
/// Security guarantees:
/// - No local role picker or demo workspace bypass in production UI.
/// - Public registration always creates least-privileged `student` accounts.
/// - Principal/HOD, Teacher/Faculty, and Parent accounts require authorized
///   institutional provisioning.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _AuthTab _activeTab = _AuthTab.signIn;
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  bool _isRetryingConnection = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _retryConnection() async {
    setState(() {
      _isRetryingConnection = true;
      _errorMessage = null;
    });
    await FirebaseBootstrap.initializeIfConfigured();
    if (mounted) {
      setState(() => _isRetryingConnection = false);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });
    if (!_formKey.currentState!.validate()) return;

    final controller = AppScope.of(context);
    final authRepo = controller.authRepository;
    if (authRepo is! FirebaseAuthRepository ||
        !FirebaseBootstrap.isInitialized) {
      setState(
        () => _errorMessage =
            'Unable to reach authentication service. Check your connection and retry.',
      );
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final fullName = _displayNameController.text.trim();

    setState(() => _isLoading = true);
    try {
      switch (_activeTab) {
        case _AuthTab.signIn:
          final user = await authRepo.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          await controller.setAuthenticatedUser(user);
        case _AuthTab.register:
          // Public registration ALWAYS creates least-privileged Student accounts.
          final user = await authRepo.registerWithEmailAndPassword(
            displayName: fullName,
            email: email,
            password: password,
          );
          await controller.setAuthenticatedUser(user);
        case _AuthTab.reset:
          await authRepo.sendPasswordResetEmail(email);
          if (mounted) {
            setState(
              () => _successMessage =
                  'Password reset instructions have been sent to $email.',
            );
          }
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Authentication request failed. Please verify your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email address is required.';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(trimmed)) return 'Enter a valid email address.';
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required.';
    if (value.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) return 'Please confirm your password.';
    if (value != _passwordController.text) return 'Passwords do not match.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isConnected = FirebaseBootstrap.isInitialized;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: AppSpacing.xl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/branding/meritnest_logo.png',
                          width: 68,
                          height: 68,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.school_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        AppStrings.appName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.brightness == Brightness.dark
                              ? AppColors.darkTextPrimary
                              : AppColors.primary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.tagline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  if (!isConnected) ...[
                    Card(
                      color: AppColors.warningBg,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.cloud_off_rounded,
                                  size: 20,
                                  color: AppColors.warning,
                                ),
                                SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Connection Unavailable',
                                    style: TextStyle(
                                      color: AppColors.warning,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Could not initialize cloud authentication for ${BackendConfig.projectId}. '
                              'Verify internet access and retry. Local authentication bypass is disabled.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.warning,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            OutlinedButton.icon(
                              onPressed: _isRetryingConnection
                                  ? null
                                  : _retryConnection,
                              icon: _isRetryingConnection
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Retry Connection'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SegmentedButton<_AuthTab>(
                              segments: const [
                                ButtonSegment(
                                  value: _AuthTab.signIn,
                                  label: Text('Sign In'),
                                ),
                                ButtonSegment(
                                  value: _AuthTab.register,
                                  label: Text('Register'),
                                ),
                                ButtonSegment(
                                  value: _AuthTab.reset,
                                  label: Text('Reset'),
                                ),
                              ],
                              selected: {_activeTab},
                              onSelectionChanged: (next) {
                                _formKey.currentState?.reset();
                                setState(() {
                                  _activeTab = next.first;
                                  _errorMessage = null;
                                  _successMessage = null;
                                });
                              },
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            if (_activeTab == _AuthTab.register) ...[
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary
                                      .withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusMd,
                                  ),
                                ),
                                child: const Text(
                                  'Student registration only. Principal/HOD, Teacher/Faculty, '
                                  'and Parent accounts are provisioned by your institution.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                controller: _displayNameController,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Full Name *',
                                  prefixIcon: Icon(Icons.person_outline_rounded),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Full name is required.'
                                        : null,
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: _activeTab == _AuthTab.reset
                                  ? TextInputAction.done
                                  : TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Email Address *',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: _validateEmail,
                            ),
                            if (_activeTab != _AuthTab.reset) ...[
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: _activeTab == _AuthTab.register
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                onFieldSubmitted: _activeTab == _AuthTab.signIn
                                    ? (_) => _submit()
                                    : null,
                                decoration: InputDecoration(
                                  labelText: 'Password *',
                                  prefixIcon:
                                      const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                                validator: _validatePassword,
                              ),
                            ],
                            if (_activeTab == _AuthTab.register) ...[
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                controller: _confirmPasswordController,
                                obscureText: _obscureConfirm,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Confirm Password *',
                                  prefixIcon:
                                      const Icon(Icons.lock_reset_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _obscureConfirm
                                        ? 'Show password'
                                        : 'Hide password',
                                    icon: Icon(
                                      _obscureConfirm
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscureConfirm = !_obscureConfirm,
                                    ),
                                  ),
                                ),
                                validator: _validateConfirmPassword,
                              ),
                            ],
                            if (_activeTab == _AuthTab.signIn)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => setState(() {
                                    _activeTab = _AuthTab.reset;
                                    _errorMessage = null;
                                    _successMessage = null;
                                  }),
                                  child: const Text('Forgot password?'),
                                ),
                              )
                            else
                              const SizedBox(height: AppSpacing.md),
                            if (_errorMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusMd,
                                  ),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: theme.colorScheme.onErrorContainer,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            if (_successMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.successBg,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusMd,
                                  ),
                                ),
                                child: Text(
                                  _successMessage!,
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            FilledButton.icon(
                              onPressed: _isLoading ? null : _submit,
                              icon: _isLoading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      switch (_activeTab) {
                                        _AuthTab.signIn => Icons.login_rounded,
                                        _AuthTab.register =>
                                          Icons.person_add_rounded,
                                        _AuthTab.reset =>
                                          Icons.mail_outline_rounded,
                                      },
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
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Protected by institutional role-based access control.\n'
                    'Sessions persist securely on device with offline SQLite support.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
