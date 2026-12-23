import 'package:civiclens/core/constants/app_constants.dart';
import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:civiclens/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            l10n.settingsLanguageSection,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          BlocBuilder<LocaleCubit, LocaleState>(
            builder: (context, state) {
              final currentCode = state.locale.languageCode;
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _SelectionTile(
                      title: l10n.languageEnglish,
                      selected: currentCode == AppConstants.defaultLocaleCode,
                      onTap: () => context.read<LocaleCubit>().setLocale(
                        const Locale(AppConstants.defaultLocaleCode),
                      ),
                    ),
                    const Divider(),
                    _SelectionTile(
                      title: l10n.languageTamil,
                      selected: currentCode == AppConstants.tamilLocaleCode,
                      onTap: () => context.read<LocaleCubit>().setLocale(
                        const Locale(AppConstants.tamilLocaleCode),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.settingsThemeSection, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, state) {
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _SelectionTile(
                      title: l10n.themeSystem,
                      selected: state.themeMode == ThemeMode.system,
                      onTap: () => context.read<ThemeCubit>().setThemeMode(
                        ThemeMode.system,
                      ),
                    ),
                    const Divider(),
                    _SelectionTile(
                      title: l10n.themeLight,
                      selected: state.themeMode == ThemeMode.light,
                      onTap: () => context.read<ThemeCubit>().setThemeMode(
                        ThemeMode.light,
                      ),
                    ),
                    const Divider(),
                    _SelectionTile(
                      title: l10n.themeDark,
                      selected: state.themeMode == ThemeMode.dark,
                      onTap: () => context.read<ThemeCubit>().setThemeMode(
                        ThemeMode.dark,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SelectionTile extends StatelessWidget {
  const _SelectionTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: ListTile(
        selected: selected,
        title: Text(title),
        trailing: Icon(
          selected ? Icons.check_circle_rounded : Icons.circle_outlined,
          color: selected ? colorScheme.primary : colorScheme.outline,
        ),
        onTap: onTap,
      ),
    );
  }
}
