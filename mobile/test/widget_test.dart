import 'dart:ui' show Tristate;

import 'package:civiclens/app/app.dart';
import 'package:civiclens/app/di/injection.dart';
import 'package:civiclens/app/router/app_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    await configureDependencies();
  });

  tearDown(() async {
    await sl.reset();
  });

  group('CivicLensApp navigation, localization, and theme', () {
    testWidgets(
      'navigates tabs, hides bottom bar on Settings, and preserves tab on back',
      (tester) async {
        await tester.pumpWidget(const CivicLensApp());
        await tester.pumpAndSettle();

        // Starts on Feed tab in English with 3 destinations
        expect(find.text('Community Feed'), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationDestination), findsNWidgets(3));

        // Tapping protected Report tab while logged out redirects to Login
        await tester.tap(find.text('Report'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, 'Sign In'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        // Guest can return to Feed
        final guestButton = find.text('Continue browsing Feed');
        await tester.ensureVisible(guestButton);
        await tester.pumpAndSettle();
        await tester.tap(guestButton);
        await tester.pumpAndSettle();
        expect(find.text('Community Feed'), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);

        // Switch to Profile tab
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Citizen Profile'), findsOneWidget);

        // Open Settings from Profile — bottom bar must be hidden
        await tester.tap(find.text('Open Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        // Navigate back — Profile tab and bottom bar must be restored
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('Citizen Profile'), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);
        final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(navBar.selectedIndex, 2);
      },
    );

    testWidgets(
      'updates locale, theme, and selected semantics without resetting route',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(const CivicLensApp());
          await tester.pumpAndSettle();

          await tester.tap(find.text('Profile'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Open Settings'));
          await tester.pumpAndSettle();

          // Initially English + System default are selected
          expect(
            tester
                .widget<ListTile>(find.widgetWithText(ListTile, 'English'))
                .selected,
            isTrue,
          );
          expect(
            tester
                .widget<ListTile>(
                  find.widgetWithText(ListTile, 'System default'),
                )
                .selected,
            isTrue,
          );
          expect(
            tester
                .getSemantics(find.widgetWithText(ListTile, 'English'))
                .flagsCollection
                .isSelected,
            Tristate.isTrue,
          );

          // Switch to Tamil — stays on Settings route
          await tester.tap(find.text('தமிழ் (Tamil)'));
          await tester.pumpAndSettle();
          expect(find.text('அமைப்புகள்'), findsOneWidget);
          expect(
            tester
                .widget<ListTile>(find.widgetWithText(ListTile, 'தமிழ்'))
                .selected,
            isTrue,
          );

          // Switch back to English
          await tester.tap(find.text('English (ஆங்கிலம்)'));
          await tester.pumpAndSettle();
          expect(find.text('Settings'), findsOneWidget);

          // Cycle theme: Dark -> Light -> System
          await tester.tap(find.text('Dark'));
          await tester.pumpAndSettle();
          expect(
            tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
            ThemeMode.dark,
          );
          expect(
            tester
                .widget<ListTile>(find.widgetWithText(ListTile, 'Dark'))
                .selected,
            isTrue,
          );

          await tester.tap(find.text('Light'));
          await tester.pumpAndSettle();
          expect(
            tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
            ThemeMode.light,
          );

          await tester.tap(find.text('System default'));
          await tester.pumpAndSettle();
          expect(
            tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
            ThemeMode.system,
          );
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'createAppRouter creates isolated navigator keys across instances',
      (tester) async {
        final routerA = createAppRouter(initialLocation: AppRoutes.feed);
        final routerB = createAppRouter(initialLocation: AppRoutes.profile);
        addTearDown(routerA.dispose);
        addTearDown(routerB.dispose);

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                Expanded(child: CivicLensApp(router: routerA)),
                Expanded(child: CivicLensApp(router: routerB)),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Community Feed'), findsOneWidget);
        expect(find.text('Citizen Profile'), findsOneWidget);
      },
    );
  });
}
