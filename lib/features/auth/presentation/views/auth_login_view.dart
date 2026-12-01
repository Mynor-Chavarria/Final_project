import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/presentation/controllers/global_loader_controller.dart';
import '../../../../core/assets.dart';
import '../../../../core/router/app_routes.dart';
import '../providers/auth_providers.dart';
import '../state/auth_state.dart';
import '../widgets/forgot_password_dialog.dart';

class AuthLoginView extends ConsumerStatefulWidget {
  const AuthLoginView({super.key});

  @override
  ConsumerState<AuthLoginView> createState() => _AuthLoginViewState();
}

class _AuthLoginViewState extends ConsumerState<AuthLoginView> {
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      GlobalLoaderController.instance.setLoading(
        next.isLoading,
        message:
            next.isLoading ? AppLocalizations.of(context)!.loggingIn : null,
      );

      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.errorMessage!)));
        ref.read(authNotifierProvider.notifier).clearError();
      }

      if (next.isSuccess && previous?.isSuccess != true) {
        context.goNamed(AppRoutes.homeName);
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = ref.watch(authNotifierProvider);

    return Scaffold(
      backgroundColor: colorScheme.surfaceBright,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            SizedBox(
              height: 150,
              width: double.infinity,
              child: Image.asset(Assets.logo, fit: BoxFit.contain),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    textAlign: TextAlign.center,
                    l10n.login,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _usernameController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(
                      hintText: l10n.emailAddress,
                      filled: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    obscureText: state.obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      hintText: l10n.password,
                      filled: true,
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          state.obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed:
                            ref
                                .read(authNotifierProvider.notifier)
                                .togglePasswordVisibility,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed:
                          () => showDialog<void>(
                            context: context,
                            builder:
                                (_) => ForgotPasswordDialog(
                                  initialEmail: _usernameController.text,
                                ),
                          ),
                      child: Text(l10n.forgotPassword),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed:
                        state.isLoading
                            ? null
                            : () {
                              ref
                                  .read(authNotifierProvider.notifier)
                                  .login(
                                    username: _usernameController.text,
                                    password: _passwordController.text,
                                    l10n: l10n,
                                  );
                            },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: const StadiumBorder(),
                    ),
                    // texto en mayuscula
                    child: Text(l10n.login.toUpperCase()),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${l10n.notUser} '),
                      TextButton(
                        onPressed: () {
                          context.goNamed(AppRoutes.registerName);
                        },
                        child: Text(
                          l10n.registerNow,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
