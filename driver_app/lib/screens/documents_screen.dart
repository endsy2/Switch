import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../session.dart';
import '../widgets/add_photo_button.dart';
import '../widgets/close_if_logged_out.dart';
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
              Text(
                missing == 0
                    ? 'All $total added. You can apply for a loan.'
                    : '${total - missing} of $total added. You need all '
                          '$total to apply for a loan.',
              ),
              const SizedBox(height: 16),
              for (final kind in DocumentKind.values)
                _DocumentRow(session: widget.session, kind: kind),
              const SizedBox(height: 16),
              const Row(
                spacing: 8,
                children: [
                  Icon(Icons.lock_outline),
                  Expanded(
                    child: Text(
                      'Only you, and the banks you apply to, can see these.',
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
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
    return ListTile(
      contentPadding: .zero,
      leading: isAdded
          ? Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            )
          : const Icon(Icons.radio_button_unchecked),
      title: Text(kind.label),
      subtitle: switch (count) {
        _ when hint != null => Text(hint),
        0 => null,
        1 => const Text('Added'),
        _ => Text('$count photos added'),
      },
      trailing: isAdded
          ? const Icon(Icons.chevron_right)
          : AddPhotoButton(session: session, kind: kind),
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
