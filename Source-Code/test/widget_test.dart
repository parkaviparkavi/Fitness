import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walking_distance_log/app.dart';
import 'package:walking_distance_log/theme/app_theme.dart';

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

    final theme = Theme.of(tester.element(find.text('Your week in motion')));
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, AppTheme.seed);
    expect(theme.scaffoldBackgroundColor, AppTheme.background);
    expect(theme.textTheme.bodyMedium?.fontSize, 17);
    expect(theme.textTheme.headlineSmall?.fontSize, 26);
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
