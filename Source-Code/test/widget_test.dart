import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walking_distance_log/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows weekly progress and the default target', (tester) async {
    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pumpAndSettle();

    expect(find.text('Your week in motion'), findsOneWidget);
    expect(find.text('WEEKLY DISTANCE'), findsOneWidget);
    expect(find.text('of 25 km'), findsOneWidget);
  });

  testWidgets('records a walk locally and updates weekly distance', (
    tester,
  ) async {
    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log a walk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('walk-distance')), '3.5');
    await tester.tap(find.text('Save walk'));
    await tester.pumpAndSettle();

    expect(find.text('of 25 km'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    final savedEntries =
        jsonDecode(preferences.getString('walk_entries')!) as List<dynamic>;
    expect(savedEntries, hasLength(1));
    expect(savedEntries.single['distanceKm'], 3.5);

    await tester.tap(find.text('All walks'));
    await tester.pumpAndSettle();
    expect(find.text('3.5 km'), findsOneWidget);

    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('All walks'));
    await tester.pumpAndSettle();
    expect(find.text('3.5 km'), findsOneWidget);
  });

  testWidgets('saves an updated weekly distance target', (tester) async {
    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Change weekly target'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('weekly-target')), '30');
    await tester.tap(find.text('Save target'));
    await tester.pumpAndSettle();

    expect(find.text('of 30 km'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getDouble('weekly_target_km'), 30);
  });
}
