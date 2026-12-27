import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Turns 5 January 2027, 9:00 into "Tue 5 Jan 2027, 9:00".
String meetingTime(DateTime at) =>
    '${_weekdays[at.weekday - 1]} ${at.day} ${_months[at.month - 1]} ${at.year}, '
    '${at.hour}:${'${at.minute}'.padLeft(2, '0')}';

/// Where and when to meet the bank, how to get there, and who to call.
class MeetingDetails extends StatelessWidget {
  const MeetingDetails({super.key, required this.bank, required this.meeting});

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

  Future<void> _open(BuildContext context, Uri address, String error) async {
    var opened = false;
    try {
      opened = await launchUrl(address, mode: .externalApplication);
    } on PlatformException {
      // No app on this phone can open it.
    }
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        const Text('Your meeting with the bank:'),
        Text(
          meetingTime(meeting.at),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text('${meeting.branch}\n${meeting.address}'),
        FilledButton.icon(
          onPressed: () => _open(context, _map, "Couldn't open Google Maps."),
          icon: const Icon(Icons.map),
          label: const Text('Open in Google Maps'),
        ),
        OutlinedButton.icon(
          onPressed: () => _open(
            context,
            Uri(scheme: 'tel', path: meeting.phone),
            "Couldn't open the phone. Call ${meeting.phone}.",
          ),
          icon: const Icon(Icons.phone),
          label: Text("Can't come? Call ${meeting.phone}"),
        ),
      ],
    );
  }
}
