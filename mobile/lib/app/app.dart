import 'package:civiclens/app/di/injection.dart';
import 'package:civiclens/app/router/app_router.dart';
import 'package:civiclens/core/theme/app_theme.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_event.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_state.dart';
import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:civiclens/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:civiclens/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget wiring global BLoCs, localization, Material 3 theming, and GoRouter.
class CivicLensApp extends StatefulWidget {
  const CivicLensApp({super.key, this.router});

  final GoRouter? router;

  @override
  State<CivicLensApp> createState() => _CivicLensAppState();
}

class _CivicLensAppState extends State<CivicLensApp> {
  late final GoRouter _router;
  late final bool _ownsRouter;

  @override
  void initState() {
    super.initState();
    final authBloc = sl<AuthBloc>();
    if (authBloc.state.status == AuthStatus.initial) {
      authBloc.add(const AuthStarted());
    }
    _ownsRouter = widget.router == null;
    _router = widget.router ?? createAppRouter(authBloc: authBloc);
  }

  @override
  void dispose() {
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
        BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
        BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
      ],
      child: BlocBuilder<LocaleCubit, LocaleState>(
        builder: (context, localeState) {
          return BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, themeState) {
              return MaterialApp.router(
                onGenerateTitle: (context) =>
                    AppLocalizations.of(context).appTitle,
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeState.themeMode,
                locale: localeState.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                routerConfig: _router,
              );
            },
          );
        },
      ),
    );
  }
}
