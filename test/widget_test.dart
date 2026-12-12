import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_spots/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Location permission: 0 = denied.
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/geolocator'),
          (_) async => 0,
        );
  });

  testWidgets('onboarding leads to the home screen', (tester) async {
    await tester.pumpWidget(const FocusSpotsApp(showOnboarding: true));
    await tester.tap(find.text('Allow location'));
    await tester.pumpAndSettle();
    expect(find.text('Start focus'), findsOneWidget);
  });

  testWidgets('bottom navigation switches tabs', (tester) async {
    await tester.pumpWidget(const FocusSpotsApp(showOnboarding: false));

    await tester.tap(find.text('Spots'));
    await tester.pumpAndSettle();
    expect(find.text('Save this spot'), findsOneWidget);

    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.text('Add friend'), findsOneWidget);

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('Week'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Anna');
    await tester.tap(find.text('Save name'));
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Hi, Anna!'), findsOneWidget);
  });
}
