import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../theme.dart';
import 'applications_screen.dart';
import 'documents_screen.dart';
import 'driving_screen.dart';
import 'invite_screen.dart';
import 'rewards_screen.dart';

/// The Me tab: the driver's name, and a row for each of their own pages.
class MeScreen extends StatelessWidget {
  const MeScreen({super.key, required this.session});

  final Session session;

  /// What is new or still waiting.
  String? get _applications {
    final applications = session.applications;
    // Not loaded yet, or no internet.
    if (applications == null) return null;
    final waiting = applications
        .where((application) => application.status == .waiting)
        .length;
    return switch (session.newAnswers) {
      1 => '1 new answer',
      > 1 && final answers => '$answers new answers',
      _ when waiting > 0 => '$waiting waiting',
      _ when applications.isEmpty => 'No applications yet',
      _ => null,
    };
  }

  String? get _documents {
    // Not loaded yet, or no internet.
    if (session.documents == null) return null;
    final total = DocumentKind.values.length;
    return '${total - session.missingDocuments.length} of $total added';
  }

  String? get _driving => switch (session.driver) {
    Driver(:final fuelPerDay?, :final kmPerDay?) =>
      '${formatDollars(fuelPerDay)} fuel · $kmPerDay km a day',
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final driver = session.driver;
    return SafeArea(
      child: ListView(
        padding: const .symmetric(horizontal: 16, vertical: 20),
        children: [
          if (driver != null) _Name(driver.fullName),
          // The backend refuses drivers without an EV too.
          if (driver?.hasEv ?? false) ...[
            const SizedBox(height: 16),
            _Invite(session: session),
          ],
          const SizedBox(height: 8),
          _Row(
            icon: Icons.description,
            title: 'My applications',
            subtitle: _applications,
            count: session.newAnswers,
            page: ApplicationsScreen(session: session),
          ),
          _Row(
            icon: Icons.badge,
            title: 'My documents',
            subtitle: _documents,
            page: DocumentsScreen(session: session),
          ),
          _Row(
            icon: Icons.card_giftcard,
            title: 'My rewards',
            page: RewardsScreen(session: session),
          ),
          _Row(
            icon: Icons.local_gas_station,
            title: 'My driving',
            subtitle: _driving,
            page: DrivingScreen(session: session),
          ),
          ListTile(
            contentPadding: .zero,
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: session.logout,
          ),
        ],
      ),
    );
  }
}

/// The first letter in a circle, and the name.
class _Name extends StatelessWidget {
  const _Name(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 14,
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: inkColor,
          foregroundColor: brandColor,
          // A Khmer letter can be more than one character.
          child: ExcludeSemantics(
            child: Text(
              name.characters.take(1).toString(),
              style: const TextStyle(fontSize: 24, fontWeight: .w700),
            ),
          ),
        ),
        Expanded(
          child: Text(name, style: Theme.of(context).textTheme.headlineSmall),
        ),
      ],
    );
  }
}

/// A green box that opens Invite a friend.
class _Invite extends StatelessWidget {
  const _Invite({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      tileColor: brandColor,
      shape: RoundedRectangleBorder(borderRadius: .circular(18)),
      contentPadding: const .symmetric(horizontal: 18, vertical: 8),
      title: const Text('Invite a friend', style: TextStyle(fontSize: 19)),
      subtitle: const Text(
        'Share your code',
        style: TextStyle(color: inkColor),
      ),
      trailing: const Icon(Icons.group_add, size: 28),
      onTap: () => _open(context, InviteScreen(session: session)),
    );
  }
}

/// Opens a page. Has a thin line below it.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.count = 0,
    required this.page,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// A red number. Hidden when it is 0.
  final int count;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: .zero,
      minTileHeight: 68,
      shape: Border(bottom: BorderSide(color: colors.outlineVariant)),
      leading: Icon(icon),
      title: Text(title),
      subtitle: switch (subtitle) {
        final subtitle? => Text(subtitle),
        null => null,
      },
      trailing: Row(
        mainAxisSize: .min,
        spacing: 8,
        children: [
          if (count > 0) Badge.count(count: count),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
      onTap: () => _open(context, page),
    );
  }
}

void _open(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
