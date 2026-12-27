import 'package:material_ui/material_ui.dart';

import '../session.dart';
import 'close_if_logged_out.dart';

/// The popup where a new driver types a friend's code. It closes when the code is
/// saved, and then the session knows who invited them.
class InviteCodeDialog extends StatefulWidget {
  const InviteCodeDialog({super.key, required this.session});

  final Session session;

  @override
  State<InviteCodeDialog> createState() => _InviteCodeDialogState();
}

class _InviteCodeDialogState extends State<InviteCodeDialog> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_busy) return;
    final code = _code.text.trim();
    if (code.isEmpty) {
      setState(() => _error = "Enter your friend's code.");
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.session.addInviteCode(code);
    // They may have closed the popup while this was saving.
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    if (error == null) return Navigator.of(context).pop();
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Invite code'),
      content: TextField(
        controller: _code,
        enabled: !_busy,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: .characters,
        textInputAction: .done,
        onSubmitted: (_) => _add(),
        decoration: InputDecoration(
          labelText: "Your friend's code",
          hintText: 'Example: K7M4P',
          border: const OutlineInputBorder(),
          errorText: _error,
          errorMaxLines: 3,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _add,
          child: Text(_busy ? 'Adding...' : 'Add'),
        ),
      ],
    );
  }
}
