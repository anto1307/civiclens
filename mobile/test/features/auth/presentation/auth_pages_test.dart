import 'dart:async';

import 'package:civiclens/app/app.dart';
import 'package:civiclens/app/di/injection.dart';
import 'package:civiclens/app/router/app_router.dart';
import 'package:civiclens/core/errors/failure.dart';
import 'package:civiclens/core/errors/result.dart';
import 'package:civiclens/features/auth/domain/entities/auth_user.dart';
import 'package:civiclens/features/auth/domain/repositories/auth_repository.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:civiclens/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;
  late StreamController<AuthUser?> authStreamController;

  const testUser = AuthUser(
    id: 'user-1',
    email: 'citizen@civiclens.in',
    displayName: 'Karthik',
    emailConfirmed: true,
    preferredLanguage: 'en',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    repository = _MockAuthRepository();
    authStreamController = StreamController<AuthUser?>.broadcast();
    when(() => repository.authStateChanges)
        .thenAnswer((_) => authStreamController.stream);
    when(() => repository.restoreSession())
        .thenAnswer((_) async => const Success(null));
    await configureDependencies(authRepository: repository);
  });

  tearDown(() async {
    await authStreamController.close();
    await sl.reset();
  });

  group('Auth screens, validation, localization, and routing', () {
    testWidgets(
      'validates login form, toggles password visibility, and shows mapped error',
      (tester) async {
        when(
          () => repository.signInWithEmail(
            email: 'citizen@civiclens.in',
            password: 'wrongpassword',
          ),
        ).thenAnswer(
          (_) async =>
              const FailureResult(AuthFailure(message: 'invalid_credentials')),
        );

        final router = createAppRouter(
          initialLocation: AppRoutes.login,
          authBloc: sl<AuthBloc>(),
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(CivicLensApp(router: router));
        await tester.pumpAndSettle();

        // Empty submit triggers validation errors
        await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
        await tester.pumpAndSettle();
        expect(find.text('Enter a valid email address.'), findsOneWidget);
        expect(
          find.text('Password must be at least 8 characters.'),
          findsOneWidget,
        );

        // Password visibility toggle changes tooltip
        expect(find.byTooltip('Show password'), findsOneWidget);
        await tester.tap(find.byTooltip('Show password'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Hide password'), findsOneWidget);

        // Valid format with wrong credentials shows safe localized error banner
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'citizen@civiclens.in');
        await tester.enterText(fields.at(1), 'wrongpassword');
        await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
        await tester.pumpAndSettle();

        expect(
          find.text('Incorrect email or password. Please try again.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'redirects logged-out user from /report to login and returns to /report after sign-in',
      (tester) async {
        when(
          () => repository.signInWithEmail(
            email: 'citizen@civiclens.in',
            password: 'password123',
          ),
        ).thenAnswer((_) async => const Success(testUser));

        await tester.pumpWidget(const CivicLensApp());
        await tester.pumpAndSettle();

        // Tap protected Report tab while logged out
        await tester.tap(find.text('Report'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);

        // Sign in -> should land back on Report tab automatically
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'citizen@civiclens.in');
        await tester.enterText(fields.at(1), 'password123');
        await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
        await tester.pumpAndSettle();

        expect(find.text('Submit a Civic Report'), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);

        // Authenticated user sees Profile details and can sign out
        when(() => repository.signOut())
            .thenAnswer((_) async => const Success(null));
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Karthik'), findsOneWidget);
        expect(find.text('citizen@civiclens.in'), findsOneWidget);

        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();
        expect(find.text('Citizen Profile'), findsOneWidget);
      },
    );

    testWidgets('authenticated user visiting /auth/login redirects to /feed', (
      tester,
    ) async {
      when(() => repository.restoreSession())
          .thenAnswer((_) async => const Success(testUser));

      final router = createAppRouter(
        initialLocation: AppRoutes.login,
        authBloc: sl<AuthBloc>(),
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(CivicLensApp(router: router));
      await tester.pumpAndSettle();

      expect(find.text('Community Feed'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets(
      'renders Tamil localization across Login, Register, and Forgot Password screens',
      (tester) async {
        sl<LocaleCubit>().setLocale(const Locale('ta'));

        final router = createAppRouter(
          initialLocation: AppRoutes.login,
          authBloc: sl<AuthBloc>(),
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(CivicLensApp(router: router));
        await tester.pumpAndSettle();

        expect(find.widgetWithText(AppBar, 'உள்நுழைக'), findsOneWidget);
        expect(find.text('கடவுச்சொல் மறந்துவிட்டதா?'), findsOneWidget);

        await tester.tap(find.text('கடவுச்சொல் மறந்துவிட்டதா?'));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(AppBar, 'கடவுச்சொல் மீட்டமைப்பு'),
          findsOneWidget,
        );
        expect(find.text('மீட்டமைப்பு இணைப்பை அனுப்பு'), findsOneWidget);

        await tester.tap(find.text('உள்நுழைவுக்குத் திரும்பு'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'கணக்கை உருவாக்குக'));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(AppBar, 'கணக்கை உருவாக்குக'),
          findsOneWidget,
        );
        expect(find.text('காட்சிப் பெயர்'), findsOneWidget);
      },
    );

    testWidgets(
      'registration shows email verification banner on login screen',
      (tester) async {
        when(
          () => repository.signUpWithEmail(
            email: 'new@civiclens.in',
            password: 'password123',
            displayName: 'Priya',
            preferredLanguage: 'en',
          ),
        ).thenAnswer(
          (_) async => const Success(
            SignUpOutcome(user: null, requiresEmailVerification: true),
          ),
        );

        final router = createAppRouter(
          initialLocation: AppRoutes.register,
          authBloc: sl<AuthBloc>(),
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(CivicLensApp(router: router));
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Priya');
        await tester.enterText(fields.at(1), 'new@civiclens.in');
        await tester.enterText(fields.at(2), 'password123');
        await tester.enterText(fields.at(3), 'password123');
        await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
        await tester.pumpAndSettle();

        expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);
        expect(
          find.text(
            'Check your email to verify your account before signing in.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
