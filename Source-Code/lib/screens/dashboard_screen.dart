import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/distance_unit.dart';
import '../models/walk_entry.dart';
import '../services/walk_store.dart';
import 'add_walk_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.store = const WalkStore(),
    required this.isDarkMode,
    required this.onThemeModeChanged,
    required this.onAllDataCleared,
  });

  final WalkStore store;
  final bool isDarkMode;
  final Future<void> Function(bool isDarkMode) onThemeModeChanged;
  final Future<void> Function() onAllDataCleared;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<WalkEntry> _entries = [];
  double _weeklyTargetKm = WalkStore.defaultWeeklyTargetKm;
  DistanceUnit _distanceUnit = DistanceUnit.kilometers;
  bool _isLoading = true;
  bool _isSavingDistanceUnit = false;
  bool _isSavingThemeMode = false;
  int _selectedTab = 0;
  Object? _loadError;
  bool _initialTargetDialogShowing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await widget.store.load();
      if (!mounted) return;
      setState(() {
        _entries = _sortEntries(data.entries);
        _weeklyTargetKm = data.weeklyTargetKm;
        _distanceUnit = data.distanceUnit;
        _isLoading = false;
        _loadError = null;
      });
      if (!data.hasWeeklyTarget) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_initialTargetDialogShowing) {
            _showInitialTargetDialog();
          }
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error;
      });
    }
  }

  List<WalkEntry> _sortEntries(Iterable<WalkEntry> entries) {
    return entries.toList()..sort((first, second) {
      final byDate = second.day.compareTo(first.day);
      return byDate != 0 ? byDate : second.id.compareTo(first.id);
    });
  }

  List<WalkEntry> get _thisWeekEntries {
    final start = _weekStart(DateTime.now());
    final end = start.add(const Duration(days: 7));
    return _entries
        .where((entry) => !entry.day.isBefore(start) && entry.day.isBefore(end))
        .toList();
  }

  double get _thisWeekDistance =>
      _thisWeekEntries.fold<double>(0, (sum, entry) => sum + entry.distanceKm);

  int get _thisWeekDuration => _thisWeekEntries.fold<int>(
    0,
    (sum, entry) => sum + (entry.durationMinutes ?? 0),
  );

  void _showInitialTargetDialog({bool afterClear = false}) {
    _initialTargetDialogShowing = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _InitialTargetDialog(
        onSave: _saveInitialTarget,
        distanceUnit: _distanceUnit,
        afterClear: afterClear,
      ),
    ).whenComplete(() => _initialTargetDialogShowing = false);
  }

  Future<void> _saveInitialTarget(double targetKm) async {
    await widget.store.saveWeeklyTarget(targetKm);
    if (!mounted) return;
    setState(() => _weeklyTargetKm = targetKm);
  }

  Map<DateTime, List<WalkEntry>> get _entriesByWeek {
    final groups = <DateTime, List<WalkEntry>>{};
    for (final entry in _entries) {
      final weekStart = _weekStart(entry.day);
      (groups[weekStart] ??= <WalkEntry>[]).add(entry);
    }
    return groups;
  }

  Future<void> _addWalk() async {
    final entry = await Navigator.push<WalkEntry>(
      context,
      MaterialPageRoute(
        builder: (context) => AddWalkScreen(distanceUnit: _distanceUnit),
      ),
    );
    if (entry == null || !mounted) return;

    final updatedEntries = _sortEntries([entry, ..._entries]);
    try {
      await widget.store.saveEntries(updatedEntries);
      if (!mounted) return;
      setState(() => _entries = updatedEntries);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Walk saved on this phone.')),
      );
    } catch (error) {
      if (!mounted) return;
      _showStorageError(error);
    }
  }

  Future<void> _editWalk(WalkEntry entry) async {
    final updatedEntry = await Navigator.push<WalkEntry>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AddWalkScreen(walk: entry, distanceUnit: _distanceUnit),
      ),
    );
    if (updatedEntry == null || !mounted) return;

    final updatedEntries = _sortEntries(
      _entries.map(
        (existing) => existing.id == updatedEntry.id ? updatedEntry : existing,
      ),
    );
    try {
      await widget.store.saveEntries(updatedEntries);
      if (!mounted) return;
      setState(() => _entries = updatedEntries);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Walk updated on this phone.')),
      );
    } catch (error) {
      if (!mounted) return;
      _showStorageError(error);
    }
  }

  Future<void> _changeTarget() async {
    final targetKm = await showDialog<double>(
      context: context,
      builder: (context) => _TargetDialog(
        currentTargetKm: _weeklyTargetKm,
        distanceUnit: _distanceUnit,
      ),
    );
    if (targetKm == null || !mounted) return;

    try {
      await widget.store.saveWeeklyTarget(targetKm);
      if (!mounted) return;
      setState(() => _weeklyTargetKm = targetKm);
    } catch (error) {
      if (!mounted) return;
      _showStorageError(error);
    }
  }

  Future<void> _changeDistanceUnit(DistanceUnit? distanceUnit) async {
    if (distanceUnit == null ||
        distanceUnit == _distanceUnit ||
        _isSavingDistanceUnit) {
      return;
    }

    setState(() => _isSavingDistanceUnit = true);
    try {
      await widget.store.saveDistanceUnit(distanceUnit);
      if (!mounted) return;
      setState(() => _distanceUnit = distanceUnit);
    } catch (error) {
      if (!mounted) return;
      _showStorageError(error);
    } finally {
      if (mounted) setState(() => _isSavingDistanceUnit = false);
    }
  }

  Future<void> _changeThemeMode(bool? isDarkMode) async {
    if (isDarkMode == null ||
        isDarkMode == widget.isDarkMode ||
        _isSavingThemeMode) {
      return;
    }

    setState(() => _isSavingThemeMode = true);
    try {
      await widget.onThemeModeChanged(isDarkMode);
    } catch (error) {
      if (!mounted) return;
      _showStorageError(error);
    } finally {
      if (mounted) setState(() => _isSavingThemeMode = false);
    }
  }

  Future<void> _confirmClearAllData() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text(
          'This permanently deletes all walks and resets your weekly target, '
          'distance unit, and appearance preference on this device. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear all data'),
          ),
        ],
      ),
    );
    if (shouldClear != true || !mounted) return;

    try {
      await widget.store.clearAllData();
      if (!mounted) return;
      setState(() {
        _entries = [];
        _weeklyTargetKm = WalkStore.defaultWeeklyTargetKm;
        _distanceUnit = DistanceUnit.kilometers;
        _selectedTab = 0;
      });
      await widget.onAllDataCleared();
      if (!mounted) return;
      _showInitialTargetDialog(afterClear: true);
    } catch (error) {
      if (!mounted) return;
      _showStorageError(error);
    }
  }

  Future<void> _deleteWalk(WalkEntry entry) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this walk?'),
        content: const Text('This entry will be deleted from your device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep walk'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    final updatedEntries = _entries
        .where((item) => item.id != entry.id)
        .toList();
    try {
      await widget.store.saveEntries(updatedEntries);
      if (!mounted) return;
      setState(() => _entries = updatedEntries);
    } catch (error) {
      if (!mounted) return;
      _showStorageError(error);
    }
  }

  void _showStorageError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not save your changes: $error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Your walk log could not be opened.'),
                      const SizedBox(height: 8),
                      Text(_loadError.toString(), textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () {
                          setState(() => _isLoading = true);
                          _load();
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            : IndexedStack(
                index: _selectedTab,
                children: [
                  _buildOverview(colors),
                  _buildHistory(colors),
                  _buildSettings(colors),
                ],
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Setting',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading || _loadError != null ? null : _addWalk,
        icon: const Icon(Icons.add),
        label: const Text('Log a walk'),
      ),
    );
  }

  Widget _buildOverview(ColorScheme colors) {
    final recentEntries = _entries.take(3).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WALKING DISTANCE LOG',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your week in motion',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            CircleAvatar(
              radius: 25,
              backgroundColor: colors.primaryContainer,
              child: Icon(
                Icons.directions_walk_rounded,
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _buildGoalCard(colors),
        const SizedBox(height: 18),
        _buildWeekStats(colors),
        const SizedBox(height: 18),
        _buildWeekChart(colors),
        const SizedBox(height: 24),
        _sectionTitle(
          'Recent walks',
          trailing: _entries.isNotEmpty
              ? TextButton(
                  onPressed: () => setState(() => _selectedTab = 1),
                  child: const Text('See all'),
                )
              : null,
        ),
        const SizedBox(height: 8),
        if (recentEntries.isEmpty)
          _EmptyWalksCard(colors: colors)
        else
          ...recentEntries.map(
            (entry) => _WalkTile(
              entry: entry,
              colors: colors,
              distanceUnit: _distanceUnit,
              onEdit: () => _editWalk(entry),
              onDelete: () => _deleteWalk(entry),
            ),
          ),
        const SizedBox(height: 18),
        Row(
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 16,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Your walks stay on this device. No account needed.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoalCard(ColorScheme colors) {
    final progress = (_thisWeekDistance / _weeklyTargetKm).clamp(0.0, 1.0);
    final percentage = (_thisWeekDistance / _weeklyTargetKm * 100).round();
    final distanceToGoal = _weeklyTargetKm - _thisWeekDistance;
    final remaining = distanceToGoal > 0 ? distanceToGoal : 0.0;
    return Card(
      color: colors.primary,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'WEEKLY DISTANCE',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.onPrimary.withValues(alpha: 0.78),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Change weekly target',
                  onPressed: _changeTarget,
                  icon: Icon(Icons.tune_rounded, color: colors.onPrimary),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _distanceUnit.formatDistance(_thisWeekDistance),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 4),
                  child: Text(
                    'of ${_distanceUnit.formatDistance(_weeklyTargetKm)} '
                    '${_distanceUnit.abbreviation}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.onPrimary.withValues(alpha: 0.82),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                key: const ValueKey('weekly-goal-progress'),
                value: progress,
                minHeight: 10,
                backgroundColor: colors.onPrimary.withValues(alpha: 0.2),
                color: colors.tertiaryContainer,
                semanticsLabel: 'Weekly distance goal',
                semanticsValue: '${(progress * 100).round()}',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$percentage% complete',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_distanceUnit.formatDistance(remaining)} '
                    '${_distanceUnit.abbreviation} remaining',
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (progress >= 1) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.celebration_rounded,
                    color: colors.onPrimary.withValues(alpha: 0.9),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Congratulations! You reached your weekly distance target!',
                      key: const ValueKey('weekly-goal-congratulations'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWeekChart(ColorScheme colors) {
    final start = _weekStart(DateTime.now());
    final distances = List<double>.generate(7, (index) {
      final day = start.add(Duration(days: index));
      return _thisWeekEntries
          .where((entry) => _sameDay(entry.day, day))
          .fold<double>(0, (sum, entry) => sum + entry.distanceKm);
    });
    final largest = distances.fold<double>(
      _weeklyTargetKm / 7,
      (largest, amount) => largest > amount ? largest : amount,
    );
    final today = DateTime.now();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Distance each day',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              '${_shortDate(start)} – '
              '${_shortDate(start.add(const Duration(days: 6)))} · '
              '${_distanceUnit.abbreviation}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 118,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List<Widget>.generate(7, (index) {
                  final amount = distances[index];
                  final day = start.add(Duration(days: index));
                  final isToday = _sameDay(today, day);
                  final heightFactor = amount == 0
                      ? 0.06
                      : (amount / largest).clamp(0.12, 1.0);
                  return Expanded(
                    child: Column(
                      children: [
                        Text(
                          _distanceUnit.formatDistance(amount),
                          key: ValueKey('daily-distance-${day.weekday}'),
                          maxLines: 1,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontSize: 11,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: heightFactor,
                              child: Container(
                                width: 14,
                                decoration: BoxDecoration(
                                  color: amount > 0
                                      ? colors.primary
                                      : colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _weekdayAbbreviation(day.weekday),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: isToday
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                fontWeight: isToday
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekStats(ColorScheme colors) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
        child: Row(
          children: [
            _weekStat(
              colors,
              'DISTANCE',
              '${_distanceUnit.formatDistance(_thisWeekDistance)} '
                  '${_distanceUnit.abbreviation}',
              'week-distance-total',
            ),
            const SizedBox(
              height: 46,
              child: VerticalDivider(width: 1, thickness: 1),
            ),
            _weekStat(
              colors,
              'DURATION',
              _formatDuration(_thisWeekDuration),
              'week-duration-total',
            ),
            const SizedBox(
              height: 46,
              child: VerticalDivider(width: 1, thickness: 1),
            ),
            _weekStat(
              colors,
              'WALKS',
              '${_thisWeekEntries.length}',
              'week-walk-count',
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekStat(ColorScheme colors, String label, String value, String key) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: colors.onSurfaceVariant, letterSpacing: 0.6),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            key: ValueKey(key),
            maxLines: 1,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: colors.primary, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _buildHistory(ColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your walk log',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '${_entries.length} ${_entries.length == 1 ? 'walk' : 'walks'} recorded on this device',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        Expanded(
          child: _entries.isEmpty
              ? Center(child: _EmptyWalksCard(colors: colors))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  children: [
                    for (final group in _entriesByWeek.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 20, 2, 8),
                        child: Text(
                          _weekSectionTitle(group.key),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      ...group.value.map(
                        (entry) => _WalkTile(
                          entry: entry,
                          colors: colors,
                          distanceUnit: _distanceUnit,
                          onEdit: () => _editWalk(entry),
                          onDelete: () => _deleteWalk(entry),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildSettings(ColorScheme colors) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 100),
      children: [
        Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        Text(
          'Personalize your walking goal',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            leading: CircleAvatar(
              backgroundColor: colors.primaryContainer,
              child: Icon(Icons.flag_rounded, color: colors.onPrimaryContainer),
            ),
            title: const Text('Weekly distance target'),
            subtitle: Text(
              '${_distanceUnit.formatDistance(_weeklyTargetKm)} '
              '${_distanceUnit.abbreviation} per week',
            ),
            trailing: TextButton.icon(
              onPressed: _changeTarget,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Change'),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            leading: CircleAvatar(
              backgroundColor: colors.primaryContainer,
              child: Icon(
                widget.isDarkMode
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                color: colors.onPrimaryContainer,
              ),
            ),
            title: const Text('Appearance'),
            subtitle: const Text('Choose light or dark mode'),
            trailing: DropdownButton<bool>(
              key: const ValueKey('theme-mode-selector'),
              value: widget.isDarkMode,
              onChanged: _isSavingThemeMode ? null : _changeThemeMode,
              items: const [
                DropdownMenuItem(value: false, child: Text('Light')),
                DropdownMenuItem(value: true, child: Text('Dark')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            leading: CircleAvatar(
              backgroundColor: colors.primaryContainer,
              child: Icon(
                Icons.straighten_rounded,
                color: colors.onPrimaryContainer,
              ),
            ),
            title: const Text('Distance unit'),
            subtitle: const Text('Applies to all distance values'),
            trailing: DropdownButton<DistanceUnit>(
              key: const ValueKey('distance-unit-selector'),
              value: _distanceUnit,
              onChanged: _isSavingDistanceUnit ? null : _changeDistanceUnit,
              items: DistanceUnit.values
                  .map(
                    (unit) =>
                        DropdownMenuItem(value: unit, child: Text(unit.label)),
                  )
                  .toList(),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            leading: CircleAvatar(
              backgroundColor: colors.primaryContainer,
              child: Icon(
                Icons.lock_outline_rounded,
                color: colors.onPrimaryContainer,
              ),
            ),
            title: const Text('Private by design'),
            subtitle: const Text(
              'Your walks and goal stay on this device. No account or cloud sync.',
            ),
            isThreeLine: true,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            leading: CircleAvatar(
              backgroundColor: colors.primaryContainer,
              child: Icon(
                Icons.directions_walk_rounded,
                color: colors.onPrimaryContainer,
              ),
            ),
            title: const Text('Walking Distance Log'),
            subtitle: const Text(
              'A simple way to keep moving, one walk at a time.',
            ),
            isThreeLine: true,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            leading: CircleAvatar(
              backgroundColor: colors.errorContainer,
              child: Icon(
                Icons.delete_forever_outlined,
                color: colors.onErrorContainer,
              ),
            ),
            title: Text(
              'Clear All Data',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: colors.error, fontWeight: FontWeight.w800),
            ),
            subtitle: const Text(
              'Delete saved walks and reset all preferences.',
            ),
            trailing: TextButton(
              key: const ValueKey('clear-all-data'),
              onPressed: _confirmClearAllData,
              style: TextButton.styleFrom(foregroundColor: colors.error),
              child: const Text('Clear'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, {Widget? trailing}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _InitialTargetDialog extends StatefulWidget {
  const _InitialTargetDialog({
    required this.onSave,
    required this.distanceUnit,
    required this.afterClear,
  });

  final Future<void> Function(double targetKm) onSave;
  final DistanceUnit distanceUnit;
  final bool afterClear;

  @override
  State<_InitialTargetDialog> createState() => _InitialTargetDialogState();
}

class _InitialTargetDialogState extends State<_InitialTargetDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  String? _saveError;
  bool _isSaving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      await widget.onSave(
        widget.distanceUnit.toKilometers(double.parse(_controller.text.trim())),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Could not save your weekly target: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Set your weekly target'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.afterClear
                    ? 'All data was cleared. Choose a new weekly target to '
                          'start fresh.'
                    : 'Choose the distance you would like to walk each week.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('weekly-target'),
                controller: _controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Weekly target',
                  hintText: 'e.g. 25',
                  suffixText: '${widget.distanceUnit.abbreviation} per week',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                validator: (value) {
                  final target = double.tryParse(value?.trim() ?? '');
                  if (target == null || !target.isFinite || target <= 0) {
                    return 'Enter a target greater than zero';
                  }
                  return null;
                },
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _saveError!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: _isSaving ? null : _save,
            child: Text(_isSaving ? 'Saving...' : 'Set target'),
          ),
        ],
      ),
    );
  }
}

class _TargetDialog extends StatefulWidget {
  const _TargetDialog({
    required this.currentTargetKm,
    required this.distanceUnit,
  });

  final double currentTargetKm;
  final DistanceUnit distanceUnit;

  @override
  State<_TargetDialog> createState() => _TargetDialogState();
}

class _TargetDialogState extends State<_TargetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  late final String _initialTargetText;

  @override
  void initState() {
    super.initState();
    _initialTargetText = widget.distanceUnit.formatDistance(
      widget.currentTargetKm,
    );
    _controller = TextEditingController(text: _initialTargetText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _controller.text.trim() == _initialTargetText
          ? widget.currentTargetKm
          : widget.distanceUnit.toKilometers(
              double.parse(_controller.text.trim()),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Weekly distance target'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const ValueKey('weekly-target'),
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Target',
            suffixText: '${widget.distanceUnit.abbreviation} per week',
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          validator: (value) {
            final target = double.tryParse(value?.trim() ?? '');
            if (target == null || !target.isFinite || target <= 0) {
              return 'Enter a target greater than zero';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save target')),
      ],
    );
  }
}

class _WalkTile extends StatelessWidget {
  const _WalkTile({
    required this.entry,
    required this.colors,
    required this.distanceUnit,
    required this.onEdit,
    required this.onDelete,
  });

  final WalkEntry entry;
  final ColorScheme colors;
  final DistanceUnit distanceUnit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          child: Icon(
            Icons.directions_walk_rounded,
            color: colors.onPrimaryContainer,
          ),
        ),
        title: Text(
          '${distanceUnit.formatDistance(entry.distanceKm)} '
          '${distanceUnit.abbreviation}',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          [
            _longDate(entry.date),
            if (entry.durationMinutes != null) '${entry.durationMinutes} min',
            if (entry.location.isNotEmpty) entry.location,
            if (entry.note.isNotEmpty) entry.note,
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit walk',
              onPressed: onEdit,
              icon: Icon(Icons.edit_outlined, color: colors.primary),
            ),
            IconButton(
              tooltip: 'Remove walk',
              onPressed: onDelete,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWalksCard extends StatelessWidget {
  const _EmptyWalksCard({required this.colors});

  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            Icon(
              Icons.directions_walk_rounded,
              size: 36,
              color: colors.primary,
            ),
            const SizedBox(height: 10),
            Text(
              'Every great walk starts with one step.',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            Text(
              'Log your first walk to start building your weekly progress.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

DateTime _weekStart(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _formatDuration(int minutes) {
  final hours = minutes ~/ 60;
  final remainingMinutes = minutes % 60;
  if (hours == 0) return '$remainingMinutes min';
  if (remainingMinutes == 0) return '${hours}h';
  return '${hours}h ${remainingMinutes}m';
}

String _weekdayAbbreviation(int weekday) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];

String _shortDate(DateTime date) =>
    '${_monthAbbreviation(date.month)} ${date.day}';

String _weekSectionTitle(DateTime weekStart) {
  final currentWeekStart = _weekStart(DateTime.now());
  final lastWeekStart = currentWeekStart.subtract(const Duration(days: 7));
  final weekEnd = weekStart.add(const Duration(days: 6));
  final dateRange = weekStart.year == weekEnd.year
      ? '${_shortDate(weekStart)} – ${_shortDate(weekEnd)}'
      : '${_shortDate(weekStart)} ${weekStart.year} – '
            '${_shortDate(weekEnd)} ${weekEnd.year}';

  if (weekStart == currentWeekStart) return 'This week · $dateRange';
  if (weekStart == lastWeekStart) return 'Last week · $dateRange';
  return 'Week of $dateRange';
}

String _longDate(DateTime date) {
  final today = DateTime.now();
  final normalized = DateTime(date.year, date.month, date.day);
  final normalizedToday = DateTime(today.year, today.month, today.day);
  if (_sameDay(normalized, normalizedToday)) {
    return 'Today, ${_shortDate(date)}';
  }
  if (_sameDay(normalized, normalizedToday.subtract(const Duration(days: 1)))) {
    return 'Yesterday, ${_shortDate(date)}';
  }
  return '${_weekdayName(date.weekday)}, ${_monthAbbreviation(date.month)} ${date.day}';
}

String _monthAbbreviation(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];

String _weekdayName(int weekday) => const [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
][weekday - 1];
