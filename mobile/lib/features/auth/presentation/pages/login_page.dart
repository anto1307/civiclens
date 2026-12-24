import 'package:civiclens/app/router/app_router.dart';
import 'package:civiclens/core/constants/app_constants.dart';
import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:civiclens/core/utils/validators.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_event.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_state.dart';
import 'package:civiclens/features/auth/presentation/widgets/auth_feedback_banner.dart';
import 'package:civiclens/features/auth/presentation/widgets/auth_form_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.redirectTo});

  final String? redirectTo;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthSignInRequested(
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.authLoginTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  return AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(
                            Icons.location_city_rounded,
                            size: 48,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            l10n.appTitle,
                            style: theme.textTheme.displaySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.authLoginSubtitle,
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          if (state.errorKey != null) ...[
                            AuthFeedbackBanner(
                              message: localizeAuthKey(
                                context,
                                state.errorKey!,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ] else if (state.feedbackKey != null) ...[
                            AuthFeedbackBanner(
                              message: localizeAuthKey(
                                context,
                                state.feedbackKey!,
                              ),
                              isError: false,
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          AuthFormField(
                            controller: _emailController,
                            label: l10n.authEmailLabel,
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            enabled: !state.isSubmitting,
                            validator: (value) => Validators.isValidEmail(value)
                                ? null
                                : l10n.authValidationEmail,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AuthFormField(
                            controller: _passwordController,
                            label: l10n.authPasswordLabel,
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            enabled: !state.isSubmitting,
                            onFieldSubmitted: (_) => _submit(),
                            validator: (value) =>
                                Validators.isValidPassword(value)
                                ? null
                                : l10n.authValidationPassword,
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: state.isSubmitting
                                  ? null
                                  : () {
                                      context.read<AuthBloc>().add(
                                        const AuthFeedbackCleared(),
                                      );
                                      context.push(AppRoutes.forgotPassword);
                                    },
                              child: Text(l10n.authForgotPasswordLink),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          FilledButton(
                            onPressed: state.isSubmitting ? null : _submit,
                            child: state.isSubmitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.authSignInButton),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                l10n.authNoAccountPrompt,
                                style: theme.textTheme.bodyMedium,
                              ),
                              TextButton(
                                onPressed: state.isSubmitting
                                    ? null
                                    : () {
                                        context.read<AuthBloc>().add(
                                          const AuthFeedbackCleared(),
                                        );
                                        final from = widget.redirectTo;
                                        context.push(
                                          from != null
                                              ? Uri(
                                                  path: AppRoutes.register,
                                                  queryParameters: {
                                                    'from': from,
                                                  },
                                                ).toString()
                                              : AppRoutes.register,
                                        );
                                      },
                                child: Text(l10n.authRegisterButton),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: state.isSubmitting
                                ? null
                                : () => context.go(AppRoutes.feed),
                            child: Text(l10n.authContinueAsGuest),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            l10n.authIndependentDisclaimer,
                            style: theme.textTheme.labelMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
