import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walking_distance_log/app.dart';
import 'package:walking_distance_log/models/walk_entry.dart';
import 'package:walking_distance_log/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows the app name and walking icon on startup', (tester) async {
    await tester.pumpWidget(const WalkingDistanceLogApp());

    expect(find.text('Walking Distance Log'), findsOneWidget);
    expect(find.byIcon(Icons.directions_walk_rounded), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.text('Set your weekly target'), findsOneWidget);
  });

  testWidgets('asks for a weekly target on first launch and remembers it', (
    tester,
  ) async {
    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(find.text('Set your weekly target'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('weekly-target')))
          .controller
          ?.text,
      isEmpty,
    );
    await tester.tap(find.text('Set target'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a target greater than zero'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('weekly-target')), '18');
    await tester.tap(find.text('Set target'));
    await tester.pumpAndSettle();
    expect(find.text('Set your weekly target'), findsNothing);
    expect(find.text('of 18 km'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getDouble('weekly_target_km'), 18);

    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.text('Set your weekly target'), findsNothing);
    expect(find.text('of 18 km'), findsOneWidget);
  });

  testWidgets('shows weekly progress and the default target', (tester) async {
    await _launchApp(tester);

    expect(find.text('Your week in motion'), findsOneWidget);
    expect(find.text('WEEKLY DISTANCE'), findsOneWidget);
    expect(find.text('of 25 km'), findsOneWidget);
    expect(find.text('0% complete'), findsOneWidget);
    expect(find.text('25 km remaining'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('week-distance-total')))
          .data,
      '0 km',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('week-duration-total')))
          .data,
      '0 min',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('week-walk-count'))).data,
      '0',
    );
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Setting'), findsOneWidget);

    final theme = Theme.of(tester.element(find.text('Your week in motion')));
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, AppTheme.seed);
    expect(theme.scaffoldBackgroundColor, AppTheme.background);
    expect(theme.textTheme.bodyMedium?.fontSize, 17);
    expect(theme.textTheme.headlineSmall?.fontSize, 26);
  });

  testWidgets('home target shortcut and recent-walk link work', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'weekly_target_km': 25.0,
      'walk_entries': jsonEncode([_walkJson('recent-walk', today, 2)]),
    });

    await _launchApp(tester);
    await tester.tap(find.byTooltip('Change weekly target'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('of 25 km'), findsOneWidget);

    await tester.tap(find.byTooltip('Change weekly target'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('weekly-target')), '30');
    await tester.tap(find.text('Save target'));
    await tester.pumpAndSettle();
    expect(find.text('of 30 km'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(find.text('Your walk log'), findsOneWidget);
    expect(find.text('2 km'), findsOneWidget);
  });

  testWidgets('switches and remembers light and dark appearance', (
    tester,
  ) async {
    await _launchApp(tester);
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.light,
    );

    await tester.tap(find.byKey(const ValueKey('theme-mode-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.dark,
    );
    expect(
      Theme.of(tester.element(find.text('Settings'))).scaffoldBackgroundColor,
      AppTheme.darkBackground,
    );

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('dark_mode'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.byKey(const ValueKey('theme-mode-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light').last);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.light,
    );
    expect(preferences.getBool('dark_mode'), isFalse);
  });

  testWidgets('clears all saved data only after confirmation', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'weekly_target_km': 10.0,
      'distance_unit': 'miles',
      'dark_mode': true,
      'walk_entries': jsonEncode([
        _walkJson('walk-to-clear', today, 4, durationMinutes: 30),
      ]),
    });

    await _launchApp(tester);
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    await tester.tap(find.byKey(const ValueKey('clear-all-data')));
    await tester.pumpAndSettle();
    expect(find.text('Clear all data?'), findsOneWidget);
    expect(
      find.textContaining('This permanently deletes all walks'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(preferences.getDouble('weekly_target_km'), 10);
    expect(preferences.getString('distance_unit'), 'miles');
    expect(preferences.getBool('dark_mode'), isTrue);

    await tester.tap(find.byKey(const ValueKey('clear-all-data')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all data'));
    await tester.pumpAndSettle();

    expect(find.text('Set your weekly target'), findsOneWidget);
    expect(find.textContaining('All data was cleared.'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Set your weekly target'))).brightness,
      Brightness.light,
    );
    expect(preferences.getString('walk_entries'), isNull);
    expect(preferences.getDouble('weekly_target_km'), isNull);
    expect(preferences.getString('distance_unit'), isNull);
    expect(preferences.getBool('dark_mode'), isNull);

    await tester.enterText(find.byKey(const ValueKey('weekly-target')), '12');
    await tester.tap(find.text('Set target'));
    await tester.pumpAndSettle();
    expect(find.text('of 12 km'), findsOneWidget);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Every great walk starts with one step.'), findsOneWidget);
  });

  testWidgets('shows a friendly message when history is empty', (tester) async {
    await _launchApp(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('Every great walk starts with one step.'), findsOneWidget);
    expect(
      find.text('Log your first walk to start building your weekly progress.'),
      findsOneWidget,
    );
  });

  testWidgets('records a walk locally and updates weekly distance', (
    tester,
  ) async {
    await _launchApp(tester);

    await tester.tap(find.text('Log a walk'));
    await tester.pumpAndSettle();
    expect(find.text('Add Walk'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('walk-distance')), '3.5');
    await tester.enterText(find.byKey(const ValueKey('walk-duration')), '42');
    await tester.enterText(
      find.byKey(const ValueKey('walk-location')),
      'Riverside Park',
    );
    await tester.enterText(
      find.byKey(const ValueKey('walk-note')),
      'Park loop',
    );
    await tester.tap(find.text('Save walk'));
    await tester.pumpAndSettle();

    expect(find.text('Walk saved on this phone.'), findsOneWidget);
    expect(find.text('of 25 km'), findsOneWidget);
    expect(find.text('14% complete'), findsOneWidget);
    expect(find.text('21.5 km remaining'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    final savedEntries =
        jsonDecode(preferences.getString('walk_entries')!) as List<dynamic>;
    expect(savedEntries, hasLength(1));
    expect(savedEntries.single['distanceKm'], 3.5);
    expect(savedEntries.single['durationMinutes'], 42);
    expect(savedEntries.single['location'], 'Riverside Park');
    expect(savedEntries.single['note'], 'Park loop');

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('3.5 km'), findsOneWidget);
    expect(find.textContaining('42 min'), findsOneWidget);
    expect(find.textContaining('Riverside Park'), findsOneWidget);
    expect(find.textContaining('42 min'), findsOneWidget);
    expect(find.textContaining('Riverside Park'), findsOneWidget);
    expect(find.textContaining('Park loop'), findsOneWidget);

    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('3.5 km'), findsOneWidget);
  });

  testWidgets('shows all history entries newest first', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'walk_entries': jsonEncode([
        _walkJson('walk-1', today.subtract(const Duration(days: 3)), 1),
        _walkJson('walk-2', today.subtract(const Duration(days: 2)), 2),
        _walkJson('walk-3', today.subtract(const Duration(days: 1)), 3),
        _walkJson('walk-4', today, 4),
      ]),
    });

    await _launchApp(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('4 walks recorded on this device'), findsOneWidget);
    final newest = tester.getTopLeft(find.text('4 km')).dy;
    final nextNewest = tester.getTopLeft(find.text('3 km')).dy;
    final nextOldest = tester.getTopLeft(find.text('2 km')).dy;
    final oldest = tester.getTopLeft(find.text('1 km')).dy;
    expect(newest, lessThan(nextNewest));
    expect(nextNewest, lessThan(nextOldest));
    expect(nextOldest, lessThan(oldest));
  });

  testWidgets('caps the progress bar and reports over-target percentage', (
    tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'weekly_target_km': 5.0,
      'walk_entries': jsonEncode([
        _walkJson('over-target', today, 6, durationMinutes: 45),
      ]),
    });

    await _launchApp(tester);

    expect(find.text('120% complete'), findsOneWidget);
    expect(find.text('0 km remaining'), findsOneWidget);
    expect(
      find.text('Congratulations! You reached your weekly distance target!'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('weekly-goal-progress')),
          )
          .value,
      1,
    );
  });

  testWidgets('congratulates when the weekly target is reached exactly', (
    tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'weekly_target_km': 5.0,
      'walk_entries': jsonEncode([
        _walkJson('target-reached', today, 5, durationMinutes: 45),
      ]),
    });

    await _launchApp(tester);

    expect(find.text('100% complete'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('weekly-goal-congratulations')),
      findsOneWidget,
    );
  });

  testWidgets('shows daily distances for each day of the current week', (
    tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final entries = [
      _walkJson('today', today, 3),
      if (today.weekday > DateTime.monday)
        _walkJson('yesterday', today.subtract(const Duration(days: 1)), 2),
    ];
    SharedPreferences.setMockInitialValues({
      'weekly_target_km': 25.0,
      'walk_entries': jsonEncode(entries),
    });

    await _launchApp(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();

    expect(find.text('Distance each day'), findsOneWidget);
    expect(find.byType(FractionallySizedBox), findsNWidgets(7));
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      final expectedDistance = weekday == today.weekday
          ? '3'
          : today.weekday > DateTime.monday && weekday == today.weekday - 1
          ? '2'
          : '0';
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('daily-distance-$weekday')))
            .data,
        expectedDistance,
      );
    }
  });

  testWidgets('groups Sunday through Monday into separate weeks', (
    tester,
  ) async {
    final thisMonday = _weekStartForTest(DateUtils.dateOnly(DateTime.now()));
    final lastMonday = thisMonday.subtract(const Duration(days: 7));
    SharedPreferences.setMockInitialValues({
      'walk_entries': jsonEncode([
        _walkJson('last-monday', lastMonday, 1, durationMinutes: 100),
        _walkJson(
          'last-sunday',
          lastMonday.add(const Duration(days: 6)),
          2,
          durationMinutes: 80,
        ),
        _walkJson('this-monday', thisMonday, 3, durationMinutes: 30),
        _walkJson('this-monday-newer', thisMonday, 4, durationMinutes: 45),
      ]),
    });

    await _launchApp(tester);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('week-distance-total')))
          .data,
      '7 km',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('week-duration-total')))
          .data,
      '1h 15m',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('week-walk-count'))).data,
      '2',
    );
    expect(find.text('28% complete'), findsOneWidget);
    expect(find.text('18 km remaining'), findsOneWidget);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.textContaining('This week ·'), findsOneWidget);
    expect(find.textContaining('Last week ·'), findsOneWidget);
    expect(find.text('4 walks recorded on this device'), findsOneWidget);
    expect(
      tester.getTopLeft(find.textContaining('This week ·')).dy,
      lessThan(tester.getTopLeft(find.text('3 km')).dy),
    );
    expect(
      tester.getTopLeft(find.text('3 km')).dy,
      lessThan(tester.getTopLeft(find.textContaining('Last week ·')).dy),
    );
    expect(
      tester.getTopLeft(find.textContaining('Last week ·')).dy,
      lessThan(tester.getTopLeft(find.text('2 km')).dy),
    );
    expect(
      tester.getTopLeft(find.text('2 km')).dy,
      lessThan(tester.getTopLeft(find.text('1 km')).dy),
    );
  });

  testWidgets('deletes a walk only after confirmation', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'walk_entries': jsonEncode([_walkJson('walk-to-remove', today, 2)]),
    });

    await _launchApp(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('2 km'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove walk'));
    await tester.pumpAndSettle();
    expect(find.text('Remove this walk?'), findsOneWidget);
    await tester.tap(find.text('Keep walk'));
    await tester.pumpAndSettle();
    expect(find.text('2 km'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove walk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Every great walk starts with one step.'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    final savedEntries =
        jsonDecode(preferences.getString('walk_entries')!) as List<dynamic>;
    expect(savedEntries, isEmpty);
  });

  testWidgets('updates weekly totals after editing and deleting a walk', (
    tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'weekly_target_km': 25.0,
      'walk_entries': jsonEncode([
        _walkJson('edit-walk', today, 2, durationMinutes: 30),
        _walkJson('keep-walk', today, 3, durationMinutes: 60),
      ]),
    });

    await _launchApp(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit walk').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('walk-distance')), '4');
    await tester.enterText(find.byKey(const ValueKey('walk-duration')), '45');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('week-distance-total')))
          .data,
      '7 km',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('week-duration-total')))
          .data,
      '1h 45m',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('week-walk-count'))).data,
      '2',
    );
    expect(find.text('28% complete'), findsOneWidget);
    expect(find.text('18 km remaining'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove walk').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('week-distance-total')))
          .data,
      '3 km',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('week-duration-total')))
          .data,
      '1h',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('week-walk-count'))).data,
      '1',
    );
    expect(find.text('12% complete'), findsOneWidget);
    expect(find.text('22 km remaining'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    final savedEntries =
        jsonDecode(preferences.getString('walk_entries')!) as List<dynamic>;
    expect(savedEntries, hasLength(1));
    expect(savedEntries.single['id'], 'keep-walk');
    expect(savedEntries.single['distanceKm'], 3);
  });

  testWidgets('edits a saved walk and persists the same entry', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'walk_entries': jsonEncode([
        {
          'id': 'walk-to-edit',
          'date': today.toIso8601String().substring(0, 10),
          'distanceKm': 2.5,
          'durationMinutes': 30,
          'location': 'Old trail',
          'note': 'Morning walk',
        },
      ]),
    });

    await _launchApp(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit walk'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Walk'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('walk-distance')))
          .controller
          ?.text,
      '2.5',
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('walk-duration')))
          .controller
          ?.text,
      '30',
    );
    await tester.enterText(find.byKey(const ValueKey('walk-distance')), '4.2');
    await tester.enterText(find.byKey(const ValueKey('walk-duration')), '45');
    await tester.enterText(
      find.byKey(const ValueKey('walk-location')),
      'Riverside Park',
    );
    await tester.enterText(
      find.byKey(const ValueKey('walk-note')),
      'Updated route',
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Walk updated on this phone.'), findsOneWidget);
    expect(find.text('2.5 km'), findsNothing);
    expect(find.text('4.2 km'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    final savedEntries =
        jsonDecode(preferences.getString('walk_entries')!) as List<dynamic>;
    expect(savedEntries, hasLength(1));
    expect(savedEntries.single['id'], 'walk-to-edit');
    expect(savedEntries.single['distanceKm'], 4.2);
    expect(savedEntries.single['durationMinutes'], 45);
    expect(savedEntries.single['location'], 'Riverside Park');
    expect(savedEntries.single['note'], 'Updated route');
  });

  testWidgets('requires positive distance and duration', (tester) async {
    await _launchApp(tester);
    await tester.tap(find.text('Log a walk'));
    await tester.pumpAndSettle();

    expect(find.text('Distance (required)'), findsOneWidget);
    expect(find.text('Duration (required)'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('walk-distance')))
          .controller
          ?.text,
      '0',
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('walk-duration')))
          .controller
          ?.text,
      '0',
    );
    await tester.tap(find.text('Save walk'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a distance greater than 0 km.'), findsOneWidget);
    expect(
      find.text('Enter a duration greater than 0 minutes.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const ValueKey('walk-distance')), '');
    await tester.enterText(find.byKey(const ValueKey('walk-duration')), '');
    await tester.tap(find.text('Save walk'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a distance greater than 0 km.'), findsOneWidget);
    expect(
      find.text('Enter a duration greater than 0 minutes.'),
      findsOneWidget,
    );
    expect(find.text('Add Walk'), findsOneWidget);
  });

  testWidgets('defaults to today and blocks navigation to future dates', (
    tester,
  ) async {
    await _launchApp(tester);
    await tester.tap(find.text('Log a walk'));
    await tester.pumpAndSettle();

    final today = DateUtils.dateOnly(DateTime.now());
    final weekdayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    expect(
      find.text(
        '${weekdayNames[today.weekday - 1]}, '
        '${monthNames[today.month - 1]} ${today.day}',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Date'));
    await tester.pumpAndSettle();
    final calendar = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(DateUtils.dateOnly(calendar.lastDate), today);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsNothing);

    await tester.tap(find.text('Date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsNothing);
  });

  testWidgets('recovers from an unreadable walk log with retry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'weekly_target_km': 25.0,
      'walk_entries': 'not valid json',
    });

    await tester.pumpWidget(const WalkingDistanceLogApp());
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.text('Your walk log could not be opened.'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('walk_entries', jsonEncode([]));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Your walk log could not be opened.'), findsNothing);
    expect(find.text('Your week in motion'), findsOneWidget);
  });

  test('reads older walk records without a duration', () {
    final entry = WalkEntry.fromJson({
      'id': 'legacy',
      'date': '2026-12-30',
      'distanceKm': 2.4,
      'note': '',
    });

    expect(entry.distanceKm, 2.4);
    expect(entry.durationMinutes, isNull);
    expect(entry.location, isEmpty);
  });

  testWidgets('converts and persists miles across walk and goal screens', (
    tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'weekly_target_km': 10.0,
      'walk_entries': jsonEncode([
        _walkJson('existing-walk', today, 5, durationMinutes: 30),
      ]),
    });

    await _launchApp(tester);
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('distance-unit-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Miles').last);
    await tester.pumpAndSettle();

    expect(find.text('6.2 mi per week'), findsOneWidget);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<InputDecorator>(
            find.descendant(
              of: find.byKey(const ValueKey('weekly-target')),
              matching: find.byType(InputDecorator),
            ),
          )
          .decoration
          .suffixText,
      'mi per week',
    );
    await tester.enterText(find.byKey(const ValueKey('weekly-target')), '10');
    await tester.tap(find.text('Save target'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('distance_unit'), 'miles');
    expect(preferences.getDouble('weekly_target_km'), closeTo(16.09344, 1e-8));

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('of 10 mi'), findsOneWidget);
    expect(find.text('6.9 mi remaining'), findsOneWidget);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('3.1 mi'), findsOneWidget);
    await tester.tap(find.byTooltip('Edit walk'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('walk-distance')))
          .controller
          ?.text,
      '3.1',
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    var savedEntries =
        jsonDecode(preferences.getString('walk_entries')!) as List<dynamic>;
    expect(savedEntries.single['distanceKm'], 5);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log a walk'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<InputDecorator>(
            find.descendant(
              of: find.byKey(const ValueKey('walk-distance')),
              matching: find.byType(InputDecorator),
            ),
          )
          .decoration
          .suffixText,
      'mi',
    );
    await tester.enterText(find.byKey(const ValueKey('walk-distance')), '1.5');
    await tester.enterText(find.byKey(const ValueKey('walk-duration')), '15');
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save walk'));
    await tester.pumpAndSettle();

    savedEntries =
        jsonDecode(preferences.getString('walk_entries')!) as List<dynamic>;
    expect(savedEntries, hasLength(2));
    final addedEntry = savedEntries.singleWhere(
      (entry) => entry['id'] != 'existing-walk',
    );
    expect(addedEntry['distanceKm'], closeTo(2.414016, 1e-8));
    expect(find.text('4.6 mi'), findsOneWidget);
    expect(find.text('5.4 mi remaining'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(ValueKey('daily-distance-${today.weekday}')))
          .data,
      '4.6',
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _launchApp(tester);
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    expect(find.text('Miles'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('distance-unit-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kilometers').last);
    await tester.pumpAndSettle();
    expect(find.text('16.1 km per week'), findsOneWidget);
    expect(preferences.getString('distance_unit'), 'kilometers');
  });

  testWidgets('saves an updated weekly distance target', (tester) async {
    await _launchApp(tester);

    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    expect(find.text('Private by design'), findsOneWidget);
    expect(find.text('25 km per week'), findsOneWidget);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('weekly-target')), '30');
    await tester.tap(find.text('Save target'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('of 30 km'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getDouble('weekly_target_km'), 30);

    await _launchApp(tester);
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    expect(find.text('30 km per week'), findsOneWidget);
  });
}

Future<void> _launchApp(WidgetTester tester) async {
  await tester.pumpWidget(const WalkingDistanceLogApp());
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.pumpAndSettle();
  if (find.text('Set your weekly target').evaluate().isNotEmpty) {
    await tester.enterText(find.byKey(const ValueKey('weekly-target')), '25');
    await tester.tap(find.text('Set target'));
    await tester.pumpAndSettle();
  }
}

Map<String, Object?> _walkJson(
  String id,
  DateTime date,
  int distanceKm, {
  int? durationMinutes,
}) => {
  'id': id,
  'date': date.toIso8601String().substring(0, 10),
  'distanceKm': distanceKm,
  'durationMinutes': durationMinutes,
  'location': '',
  'note': '',
};

DateTime _weekStartForTest(DateTime date) {
  final day = DateUtils.dateOnly(date);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}
