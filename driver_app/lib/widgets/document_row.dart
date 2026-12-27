import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../screens/document_photos_screen.dart';
import '../session.dart';
import 'add_photo_button.dart';

/// One document: a button to add it, or tap it to see and change its photos.
class DocumentRow extends StatelessWidget {
  const DocumentRow({super.key, required this.session, required this.kind});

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
