import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../session.dart';
import '../widgets/add_photo_button.dart';
import '../widgets/close_if_logged_out.dart';

/// Shows the photos of one document big, to check, replace or remove them.
class DocumentPhotosScreen extends StatelessWidget {
  const DocumentPhotosScreen({
    super.key,
    required this.session,
    required this.kind,
  });

  final Session session;
  final DocumentKind kind;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(kind.label)),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final photos = session.photosOf(kind);
          return ListView(
            padding: const .all(16),
            children: [
              for (final photo in photos)
                _Photo(
                  // A new photo gets a new widget, which loads the new picture.
                  key: ValueKey(photo.id),
                  session: session,
                  document: photo,
                ),
              if (photos.isEmpty)
                const Padding(
                  padding: .all(24),
                  child: Text('No photo yet.', textAlign: .center),
                ),
              if (photos.length < kind.maxPhotos)
                AddPhotoButton(
                  session: session,
                  kind: kind,
                  label: photos.isEmpty
                      ? 'Add a photo'
                      : kind == .idCard
                      ? 'Add the other side'
                      : 'Add another photo',
                ),
              const SizedBox(height: 16),
              Text(
                'Changes here are for your next loan application. A bank you '
                'already applied to keeps the photos you sent.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Photo extends StatefulWidget {
  const _Photo({super.key, required this.session, required this.document});

  final Session session;
  final DriverDocument document;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  Uint8List? _picture;
  bool _failed = false;
  bool _removing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final Session(:api, :call) = widget.session;
    Uint8List? picture;
    try {
      picture = await call(
        (token) => api.documentPhoto(token, widget.document.id),
      );
    } on Exception {
      // Shows a message with a button to try again.
    }
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    setState(() {
      _picture = picture;
      _failed = picture == null;
    });
  }

  void _tryAgain() {
    setState(() => _failed = false);
    _load();
  }

  Future<void> _remove() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this photo?'),
        content: const Text('You need it to apply for a loan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;

    setState(() => _removing = true);
    // If it works, this photo also disappears from the page.
    final error = await widget.session.removeDocument(widget.document);
    if (!mounted) return;
    setState(() => _removing = false);
    if (closeIfLoggedOut(context, widget.session) || error == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (_picture case final picture?)
          Image.memory(picture, semanticLabel: widget.document.kind.label)
        else
          SizedBox(
            height: 240,
            child: Center(
              child: _failed
                  ? Column(
                      mainAxisSize: .min,
                      spacing: 16,
                      children: [
                        const Text("Can't open this photo right now."),
                        OutlinedButton(
                          onPressed: _tryAgain,
                          child: const Text('Try again'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: ReplacePhotoButton(
                session: widget.session,
                document: widget.document,
              ),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: _removing ? null : _remove,
                icon: const Icon(Icons.delete_outline),
                label: Text(_removing ? 'Removing...' : 'Remove'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
