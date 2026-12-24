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

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthPasswordResetRequested(email: _emailController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.authForgotPasswordTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  return Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.authForgotPasswordTitle,
                          style: theme.textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.authForgotPasswordSubtitle,
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (state.errorKey != null) ...[
                          AuthFeedbackBanner(
                            message: localizeAuthKey(context, state.errorKey!),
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
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.email],
                          enabled: !state.isSubmitting,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) => Validators.isValidEmail(value)
                              ? null
                              : l10n.authValidationEmail,
                        ),
                        const SizedBox(height: AppSpacing.lg),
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
                              : Text(l10n.authSendResetLinkButton),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: state.isSubmitting
                              ? null
                              : () {
                                  context.read<AuthBloc>().add(
                                    const AuthFeedbackCleared(),
                                  );
                                  if (context.canPop()) {
                                    context.pop();
                                  } else {
                                    context.go(AppRoutes.login);
                                  }
                                },
                          child: Text(l10n.authBackToLogin),
                        ),
                      ],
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
