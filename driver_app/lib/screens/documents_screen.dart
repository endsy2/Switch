import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/add_photo_button.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/grey_box.dart';
import '../widgets/try_again.dart';
import 'document_photos_screen.dart';

/// The documents a bank needs. The driver adds them once, for every loan.
class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key, required this.session});

  final Session session;

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.session.loadDocuments();
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    setState(() => _failed = !loaded);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My documents')),
      body: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) {
          if (widget.session.documents == null) {
            return _failed
                ? TryAgain(onPressed: _load)
                : const Center(child: CircularProgressIndicator());
          }
          final total = DocumentKind.values.length;
          final missing = widget.session.missingDocuments.length;
          return ListView(
            padding: const .all(16),
            children: [
              _Progress(added: total - missing, total: total),
              const SizedBox(height: 12),
              for (final kind in DocumentKind.values)
                _DocumentRow(session: widget.session, kind: kind),
              const SizedBox(height: 20),
              const NoteBox(
                icon: Icons.lock_outline,
                text: 'Only you, and the banks you apply to, can see these.',
              ),
            ],
          );
        },
      ),
    );
  }
}

/// How many documents they added, with a green piece for each one.
class _Progress extends StatelessWidget {
  const _Progress({required this.added, required this.total});

  final int added;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Text(
          added == total ? 'All $total added' : '$added of $total added',
          style: theme.textTheme.titleLarge,
        ),
        Row(
          spacing: 6,
          children: [
            for (var piece = 0; piece < total; piece++)
              Expanded(
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: piece < added ? brandColor : colors.outlineVariant,
                    borderRadius: .circular(4),
                  ),
                ),
              ),
          ],
        ),
        Text(
          added == total
              ? 'You can apply for a loan.'
              : 'You need all $total to apply for a loan.',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({required this.session, required this.kind});

  final Session session;
  final DocumentKind kind;

  @override
  Widget build(BuildContext context) {
    final count = session.photosOf(kind).length;
    final isAdded = count >= kind.minPhotos;
    final hint = kind.hint(count);
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: .zero,
      minTileHeight: 68,
      shape: Border(bottom: BorderSide(color: colors.outlineVariant)),
      leading: isAdded
          ? const Icon(Icons.check_circle)
          : Icon(Icons.circle_outlined, color: colors.onSurfaceVariant),
      title: Text(kind.label),
      subtitle: switch (count) {
        _ when hint != null => Text(hint),
        0 => null,
        1 => const Text('Added'),
        _ => Text('$count photos added'),
      },
      trailing: isAdded
          ? Icon(Icons.chevron_right, color: colors.onSurfaceVariant)
          : AddPhotoButton(session: session, kind: kind, isSmall: true),
      onTap: count > 0
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    DocumentPhotosScreen(session: session, kind: kind),
              ),
            )
          : null,
    );
  }
}
