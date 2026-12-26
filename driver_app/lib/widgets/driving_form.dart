import 'package:material_ui/material_ui.dart';

import '../api.dart';

/// The 2 questions about the driver's day. Used on the Loan tab and the Me tab.
class DrivingForm extends StatefulWidget {
  const DrivingForm({
    super.key,
    required this.driver,
    required this.buttonLabel,
    required this.onSubmit,
  });

  /// Their earlier answers are filled in.
  final Driver? driver;
  final String buttonLabel;

  /// Saves the answers. Returns a message if it didn't work, or null if it did.
  final Future<String?> Function(String fuelPerDay, int kmPerDay) onSubmit;

  @override
  State<DrivingForm> createState() => _DrivingFormState();
}

class _DrivingFormState extends State<DrivingForm> {
  // Shows "12.00" as "12", but keeps "9.50".
  late final _fuel = TextEditingController(
    text: widget.driver?.fuelPerDay?.replaceFirst('.00', ''),
  );
  late final _km = TextEditingController(
    text: widget.driver?.kmPerDay?.toString(),
  );
  bool _busy = false;
  bool _saved = false;
  String? _error;

  @override
  void dispose() {
    _fuel.dispose();
    _km.dispose();
    super.dispose();
  }

  /// The same limits as the backend.
  String? _check(String fuel, int? km) {
    final dollars = RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(fuel)
        ? double.parse(fuel)
        : 0;
    if (dollars <= 0 || dollars > 200) {
      return r'Enter your fuel per day, from $0.01 to $200.';
    }
    if (km == null || km < 1 || km > 1000) {
      return 'Enter your km per day, from 1 to 1000.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    // Some phone keyboards only have a comma.
    final fuel = _fuel.text.trim().replaceAll(',', '.');
    final km = int.tryParse(_km.text.trim());
    final problem = _check(fuel, km);
    setState(() {
      _busy = problem == null;
      _saved = false;
      _error = problem;
    });
    if (problem != null) return;

    final error = await widget.onSubmit(fuel, km!);
    // On the Loan tab, this form is gone once the answers are saved.
    if (!mounted) return;
    setState(() {
      _busy = false;
      _saved = error == null;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        TextField(
          controller: _fuel,
          enabled: !_busy,
          keyboardType: const .numberWithOptions(decimal: true),
          textInputAction: .next,
          decoration: const InputDecoration(
            labelText: r'Fuel per day ($)',
            hintText: 'Example: 12',
            border: OutlineInputBorder(),
          ),
        ),
        TextField(
          controller: _km,
          enabled: !_busy,
          keyboardType: .number,
          textInputAction: .done,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            labelText: 'Km per day',
            hintText: 'Example: 120',
            border: OutlineInputBorder(),
          ),
        ),
        if (_error case final error?)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        if (_saved) Semantics(liveRegion: true, child: const Text('Saved.')),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Saving...' : widget.buttonLabel),
        ),
      ],
    );
  }
}
