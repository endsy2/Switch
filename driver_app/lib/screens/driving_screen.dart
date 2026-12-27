import 'package:material_ui/material_ui.dart';

import '../session.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/driving_form.dart';

/// Where the driver changes how much they drive. Opened from Me.
class DrivingScreen extends StatelessWidget {
  const DrivingScreen({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My driving')),
      body: ListView(
        padding: const .all(16),
        children: [
          const Text('We use this to show how much you could save with an EV.'),
          const SizedBox(height: 16),
          DrivingForm(
            driver: session.driver,
            buttonLabel: 'Save',
            onSubmit: (fuelPerDay, kmPerDay) async {
              final error = await session.saveDriving(fuelPerDay, kmPerDay);
              if (context.mounted) closeIfLoggedOut(context, session);
              return error;
            },
          ),
        ],
      ),
    );
  }
}
