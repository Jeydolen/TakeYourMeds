import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/route_observer.dart';
import 'package:take_your_meds/pages/home.dart';
import 'package:take_your_meds/widgets/last_med_taken.dart';

/// Minimal in-memory translations needed to build the home page.
class _FixtureAssetLoader extends AssetLoader {
  const _FixtureAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return const <String, dynamic>{
      'add_med': 'Add medication',
      'last_taken': 'Last taken: {} at {}',
      'last_favorite_taken': 'Last favorite taken: {} at {}',
    };
  }
}

Future<void> _pumpHome(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await EasyLocalization.ensureInitialized();

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('fr'), Locale('en')],
      path: 'assets/translations',
      assetLoader: const _FixtureAssetLoader(),
      child: Builder(
        builder: (BuildContext context) => MaterialApp(
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          navigatorObservers: <NavigatorObserver>[appRouteObserver],
          home: const HomePage(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'returning from a route pushed above home refreshes LastMedTaken',
    (WidgetTester tester) async {
      await _pumpHome(tester);

      final LastMedTakenState initialState = tester.state<LastMedTakenState>(
        find.byType(LastMedTaken),
      );

      final NavigatorState navigator = tester.state<NavigatorState>(
        find.byType(Navigator),
      );
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Route above home')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Route above home'), findsOneWidget);

      // Still the same widget state while the covering route is open.
      expect(
        tester.state<LastMedTakenState>(
          find.byType(LastMedTaken, skipOffstage: false),
        ),
        same(initialState),
      );

      navigator.pop();
      await tester.pumpAndSettle();

      final LastMedTakenState refreshedState = tester.state<LastMedTakenState>(
        find.byType(LastMedTaken),
      );
      expect(refreshedState, isNot(same(initialState)));

      // Dispose the home page so ClockButton cancels its timer before the
      // test binding checks for pending timers.
      await tester.pumpWidget(const SizedBox());
    },
  );
}
