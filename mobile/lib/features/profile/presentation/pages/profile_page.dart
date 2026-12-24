import 'package:civiclens/app/router/app_router.dart';
import 'package:civiclens/core/constants/app_constants.dart';
import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:civiclens/core/widgets/app_placeholder_view.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_event.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: [
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = state.user;
          if (!state.isAuthenticated || user == null) {
            return AppPlaceholderView(
              icon: Icons.person_outline,
              title: l10n.profilePlaceholderTitle,
              description: l10n.profilePlaceholderDescription,
              action: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: () => context.push(AppRoutes.login),
                    icon: const Icon(Icons.login),
                    label: Text(l10n.authSignInButton),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () => context.push(AppRoutes.settings),
                    icon: const Icon(Icons.settings_outlined),
                    label: Text(l10n.openSettings),
                  ),
                ],
              ),
            );
          }

          final heading = user.displayName.isNotEmpty
              ? user.displayName
              : user.email;

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: theme.colorScheme.primary.withValues(
                        alpha: 0.12,
                      ),
                      child: Icon(
                        Icons.person,
                        size: 36,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(heading, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(user.email, style: theme.textTheme.bodyMedium),
                    if (!user.emailConfirmed) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Chip(
                        avatar: const Icon(Icons.mark_email_unread_outlined),
                        label: Text(l10n.authEmailUnverifiedLabel),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.settings),
                      icon: const Icon(Icons.settings_outlined),
                      label: Text(l10n.openSettings),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton.icon(
                      onPressed: state.isSubmitting
                          ? null
                          : () => context.read<AuthBloc>().add(
                              const AuthSignOutRequested(),
                            ),
                      icon: const Icon(Icons.logout),
                      label: Text(l10n.authSignOutButton),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
