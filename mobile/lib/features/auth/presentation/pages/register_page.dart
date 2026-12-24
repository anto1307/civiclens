import 'package:civiclens/app/router/app_router.dart';
import 'package:civiclens/core/constants/app_constants.dart';
import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:civiclens/core/utils/validators.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_event.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_state.dart';
import 'package:civiclens/features/auth/presentation/widgets/auth_feedback_banner.dart';
import 'package:civiclens/features/auth/presentation/widgets/auth_form_field.dart';
import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.redirectTo});

  final String? redirectTo;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final preferredLanguage = context
        .read<LocaleCubit>()
        .state
        .locale
        .languageCode;
    context.read<AuthBloc>().add(
      AuthSignUpRequested(
        email: _emailController.text,
        password: _passwordController.text,
        displayName: _nameController.text,
        preferredLanguage: preferredLanguage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.authRegisterTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BlocConsumer<AuthBloc, AuthState>(
                listenWhen: (prev, curr) =>
                    prev.status != curr.status &&
                    curr.status == AuthStatus.awaitingEmailVerification,
                listener: (context, state) {
                  final from = widget.redirectTo;
                  context.go(
                    from != null
                        ? Uri(
                            path: AppRoutes.login,
                            queryParameters: {'from': from},
                          ).toString()
                        : AppRoutes.login,
                  );
                },
                builder: (context, state) {
                  return AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.authRegisterTitle,
                            style: theme.textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.authRegisterSubtitle,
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
                          ],
                          AuthFormField(
                            controller: _nameController,
                            label: l10n.authDisplayNameLabel,
                            prefixIcon: Icons.person_outline,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            enabled: !state.isSubmitting,
                            validator: (value) =>
                                Validators.isValidDisplayName(value)
                                ? null
                                : l10n.authValidationDisplayName,
                          ),
                          const SizedBox(height: AppSpacing.md),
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
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.newPassword],
                            enabled: !state.isSubmitting,
                            validator: (value) =>
                                Validators.isValidPassword(value)
                                ? null
                                : l10n.authValidationPassword,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AuthFormField(
                            controller: _confirmPasswordController,
                            label: l10n.authConfirmPasswordLabel,
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            enabled: !state.isSubmitting,
                            onFieldSubmitted: (_) => _submit(),
                            validator: (value) =>
                                value == _passwordController.text
                                ? null
                                : l10n.authValidationPasswordMismatch,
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
                                : Text(l10n.authRegisterButton),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                l10n.authHaveAccountPrompt,
                                style: theme.textTheme.bodyMedium,
                              ),
                              TextButton(
                                onPressed: state.isSubmitting
                                    ? null
                                    : () {
                                        if (context.canPop()) {
                                          context.pop();
                                        } else {
                                          final from = widget.redirectTo;
                                          context.go(
                                            from != null
                                                ? Uri(
                                                    path: AppRoutes.login,
                                                    queryParameters: {
                                                      'from': from,
                                                    },
                                                  ).toString()
                                                : AppRoutes.login,
                                          );
                                        }
                                      },
                                child: Text(l10n.authSignInButton),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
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
