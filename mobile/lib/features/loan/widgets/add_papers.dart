import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/paper_picker.dart';

/// Lets the driver choose files and returns the usable ones. Says so when some were refused.
Future<List<PlatformFile>> choosePapers(BuildContext context) async {
  final t = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  try {
    final files = await pickPapers();
    final good = <PlatformFile>[];
    for (final file in files) {
      if (await isUsablePaper(file)) good.add(file);
    }
    if (good.length < files.length) messenger.showSnackBar(SnackBar(content: Text(t.errPaper)));
    return good;
  } on PlatformException {
    messenger.showSnackBar(SnackBar(content: Text(t.errPicker)));
    return const [];
  }
}
