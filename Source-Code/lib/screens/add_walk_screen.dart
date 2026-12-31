import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/distance_unit.dart';
import '../models/walk_entry.dart';

class AddWalkScreen extends StatefulWidget {
  const AddWalkScreen({
    super.key,
    this.walk,
    this.distanceUnit = DistanceUnit.kilometers,
  });

  final WalkEntry? walk;
  final DistanceUnit distanceUnit;

  @override
  State<AddWalkScreen> createState() => _AddWalkScreenState();
}

class _AddWalkScreenState extends State<AddWalkScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _distanceController;
  late final String _initialDistanceText;
  late final TextEditingController _durationController;
  late final TextEditingController _locationController;
  late final TextEditingController _noteController;
  DateTime _date = DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    final walk = widget.walk;
    _initialDistanceText = walk == null
        ? '0'
        : widget.distanceUnit.formatDistance(walk.distanceKm);
    _distanceController = TextEditingController(text: _initialDistanceText);
    _durationController = TextEditingController(
      text: walk?.durationMinutes?.toString() ?? '0',
    );
    _locationController = TextEditingController(text: walk?.location ?? '');
    _noteController = TextEditingController(text: walk?.note ?? '');
    if (walk != null) {
      _date = DateUtils.dateOnly(walk.date);
    }
  }

  @override
  void dispose() {
    _distanceController.dispose();
    _durationController.dispose();
    _locationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today) ? today : _date,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (selected != null) {
      setState(() => _date = selected);
    }
  }

  void _saveWalk() {
    if (!_formKey.currentState!.validate()) return;
    if (_date.isAfter(DateUtils.dateOnly(DateTime.now()))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Walk date cannot be in the future.')),
      );
      return;
    }

    final now = DateTime.now();
    final enteredDistance = double.parse(_distanceController.text.trim());
    final distanceKm =
        widget.walk != null &&
            _distanceController.text.trim() == _initialDistanceText
        ? widget.walk!.distanceKm
        : widget.distanceUnit.toKilometers(enteredDistance);
    Navigator.pop(
      context,
      WalkEntry(
        id: widget.walk?.id ?? '${now.microsecondsSinceEpoch}',
        date: DateTime(_date.year, _date.month, _date.day),
        distanceKm: distanceKm,
        durationMinutes: int.parse(_durationController.text.trim()),
        location: _locationController.text.trim(),
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.walk == null ? 'Add Walk' : 'Edit Walk'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Text(
                      widget.walk == null
                          ? 'Capture your walk'
                          : 'Update your walk',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.walk == null
                          ? 'Add the distance and time you spent moving.'
                          : 'Update the details of your saved walk.',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 22),
                    Card(
                      child: ListTile(
                        onTap: _pickDate,
                        leading: CircleAvatar(
                          backgroundColor: colors.primaryContainer,
                          child: Icon(
                            Icons.calendar_month_outlined,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        title: const Text('Date'),
                        subtitle: Text(
                          _formatWalkDate(_date),
                          key: const ValueKey('walk-date-value'),
                        ),
                        trailing: const Icon(Icons.edit_calendar_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('walk-distance'),
                      controller: _distanceController,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: 'Distance (required)',
                        hintText: 'e.g. 3.5',
                        suffixText: widget.distanceUnit.abbreviation,
                        prefixIcon: Icon(Icons.route_outlined),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      validator: (value) {
                        final distance = double.tryParse(value?.trim() ?? '');
                        if (distance == null ||
                            !distance.isFinite ||
                            distance <= 0) {
                          return 'Enter a distance greater than 0 '
                              '${widget.distanceUnit.abbreviation}.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('walk-duration'),
                      controller: _durationController,
                      decoration: const InputDecoration(
                        labelText: 'Duration (required)',
                        hintText: 'e.g. 35',
                        suffixText: 'min',
                        prefixIcon: Icon(Icons.timer_outlined),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (value) {
                        final duration = int.tryParse(value?.trim() ?? '');
                        if (duration == null || duration < 1) {
                          return 'Enter a duration greater than 0 minutes.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('walk-location'),
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location (optional)',
                        hintText: 'Park, trail, neighborhood...',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                      textCapitalization: TextCapitalization.words,
                      maxLength: 60,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('walk-note'),
                      controller: _noteController,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        hintText: 'Park loop, evening stroll...',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 60,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saveWalk,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      widget.walk == null ? 'Save walk' : 'Save changes',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatWalkDate(DateTime date) {
  final weekday = const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ][date.weekday - 1];
  final month = const [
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
  ][date.month - 1];
  return '$weekday, $month ${date.day}';
}
