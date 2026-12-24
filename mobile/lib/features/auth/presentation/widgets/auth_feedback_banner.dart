import 'package:civiclens/core/constants/app_constants.dart';
import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// Translates safe auth error/feedback keys into localized user-facing text.
String localizeAuthKey(BuildContext context, String key) {
  final l10n = context.l10n;
  return switch (key) {
    'invalid_credentials' => l10n.authErrorInvalidCredentials,
    'email_not_confirmed' => l10n.authErrorEmailNotConfirmed,
    'user_already_exists' => l10n.authErrorUserAlreadyExists,
    'weak_password' => l10n.authErrorWeakPassword,
    'rate_limited' => l10n.authErrorRateLimited,
    'network_unavailable' => l10n.authErrorNetwork,
    'supabase_not_configured' => l10n.authErrorNotConfigured,
    'email_verification_sent' => l10n.authEmailVerificationBanner,
    'password_reset_sent' => l10n.authPasswordResetSentBanner,
    'session_expired' => l10n.authSessionExpiredBanner,
    _ => l10n.authErrorGeneric,
  };
}

/// Accessible inline banner for authentication errors and status feedback.
class AuthFeedbackBanner extends StatelessWidget {
  const AuthFeedbackBanner({
    super.key,
    required this.message,
    this.isError = true,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground = isError ? colorScheme.error : colorScheme.primary;
    final background = foreground.withValues(alpha: 0.1);

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: foreground.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              color: foreground,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
