import 'package:file_picker/file_picker.dart';

const _types = ['jpg', 'jpeg', 'png', 'pdf'];
const _maxBytes = 10 * 1024 * 1024;

/// Opens the phone's file chooser. A variable so tests can replace it.
Future<List<PlatformFile>> Function() pickPapers = () =>
    FilePicker.pickFiles(type: FileType.custom, allowedExtensions: _types);

/// A photo or PDF up to 10 MB. Checked again here because some choosers ignore the type filter.
Future<bool> isUsablePaper(PlatformFile file) async {
  final size = await file.length();
  return _types.contains(file.extension?.toLowerCase()) &&
      size != null &&
      size > 0 &&
      size <= _maxBytes;
}
