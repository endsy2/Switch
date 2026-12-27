import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../session.dart';
import 'close_if_logged_out.dart';

/// Takes or chooses a photo of a document, and uploads it right away.
class AddPhotoButton extends StatefulWidget {
  const AddPhotoButton({
    super.key,
    required this.session,
    required this.kind,
    this.label = 'Add',
    this.isSmall = false,
  });

  final Session session;
  final DocumentKind kind;
  final String label;

  /// At the end of a row.
  final bool isSmall;

  @override
  State<AddPhotoButton> createState() => _AddPhotoButtonState();
}

class _AddPhotoButtonState extends State<AddPhotoButton> with _PhotoUpload {
  @override
  Session get session => widget.session;

  @override
  DocumentKind get kind => widget.kind;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: widget.isSmall
          ? FilledButton.styleFrom(
              minimumSize: const Size(64, 40),
              padding: const .symmetric(horizontal: 16),
            )
          : null,
      onPressed: _busy ? null : _choose,
      child: Text(_busy ? 'Uploading...' : widget.label),
    );
  }
}

/// Takes or chooses a new photo, in place of one they already added.
class ReplacePhotoButton extends StatefulWidget {
  const ReplacePhotoButton({
    super.key,
    required this.session,
    required this.document,
  });

  final Session session;
  final DriverDocument document;

  @override
  State<ReplacePhotoButton> createState() => _ReplacePhotoButtonState();
}

class _ReplacePhotoButtonState extends State<ReplacePhotoButton>
    with _PhotoUpload {
  @override
  Session get session => widget.session;

  @override
  DocumentKind get kind => widget.document.kind;

  @override
  DriverDocument get replaces => widget.document;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: _busy ? null : _choose,
      icon: const Icon(Icons.photo_camera_outlined),
      label: Text(_busy ? 'Uploading...' : 'Replace'),
    );
  }
}

/// What both buttons do: ask for a photo, and upload it right away.
mixin _PhotoUpload<T extends StatefulWidget> on State<T> {
  bool _busy = false;

  Session get session;
  DocumentKind get kind;

  /// The photo that goes away when the new one is saved.
  DriverDocument? get replaces => null;

  Future<void> _choose() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => _CameraOrPhone(title: kind.label),
    );
    if (source == null || !mounted) return;

    setState(() => _busy = true);
    final error = await _pickAndUpload(source);
    if (!mounted) return;
    setState(() => _busy = false);
    if (closeIfLoggedOut(context, session) || error == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  /// Returns a message for the driver if it didn't work, or null if it did.
  Future<String?> _pickAndUpload(ImageSource source) async {
    final Uint8List? photo;
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        // Smaller, so it uploads faster. The text on it stays easy to read.
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 85,
        // The place and time of the photo aren't needed.
        requestFullMetadata: false,
      );
      photo = await file?.readAsBytes();
    } on Exception {
      return source == .camera
          ? "Can't open the camera. Allow it in your phone's settings."
          : "Can't open your photos. Try again.";
    }
    // They closed the camera without taking a photo.
    if (photo == null) return null;
    return session.addDocument(kind, photo, replaces: replaces);
  }
}

class _CameraOrPhone extends StatelessWidget {
  const _CameraOrPhone({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: .min,
        children: [
          Padding(
            padding: const .all(16),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Take a photo'),
            onTap: () => Navigator.of(context).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Choose from phone'),
            onTap: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
        ],
      ),
    );
  }
}
