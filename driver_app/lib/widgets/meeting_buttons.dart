import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import 'open_link.dart';

/// How to get to the meeting with the bank, and who to call.
class MeetingButtons extends StatelessWidget {
  const MeetingButtons({super.key, required this.bank, required this.meeting});

  final String bank;
  final Meeting meeting;

  /// The link Switch added, or a search for the branch.
  Uri get _map => switch (meeting.mapsUrl) {
    final String link => Uri.parse(link),
    null => Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$bank ${meeting.branch}, ${meeting.address}',
    }),
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        FilledButton.icon(
          onPressed: () => openLink(context, _map, googleMapsError),
          icon: const Icon(Icons.directions),
          label: const Text('Open in Google Maps'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: boxColor,
            foregroundColor: inkColor,
          ),
          onPressed: () => openLink(
            context,
            Uri(scheme: 'tel', path: meeting.phone),
            "Couldn't open the phone. Call ${meeting.phone}.",
          ),
          icon: const Icon(Icons.phone),
          label: const Text("Can't come? Call the bank"),
        ),
      ],
    );
  }
}
