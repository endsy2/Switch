import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/car_row.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/document_row.dart';
import '../widgets/grey_box.dart';
import '../widgets/invite_code_dialog.dart';
import '../widgets/money_row.dart';
import '../widgets/try_again.dart';

/// The driver checks the loan they picked, and sends it to the bank.
class ApplyScreen extends StatefulWidget {
  const ApplyScreen({
    super.key,
    required this.session,
    required this.car,
    required this.offers,
    required this.offer,
  });

  final Session session;
  final Car car;

  /// The deposit and months they picked.
  final LoanOffers offers;

  /// The bank they picked.
  final LoanOffer offer;

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  bool _agreed = false;
  bool _busy = false;
  bool _sent = false;
  String? _error;
  bool _documentsFailed = false;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    final loaded = await widget.session.loadDocuments();
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    setState(() => _documentsFailed = !loaded);
  }

  /// The backend checks this too.
  bool get _hasDocuments =>
      widget.session.documents != null &&
      widget.session.missingDocuments.isEmpty;

  Future<void> _send() async {
    if (_busy) return;
    setState(() {
      _busy = _agreed;
      _error = _agreed ? null : 'Tick the box to agree before sending.';
    });
    if (!_agreed) return;

    final error = await widget.session.apply(
      car: widget.car,
      offers: widget.offers,
      offer: widget.offer,
    );
    if (!mounted || closeIfLoggedOut(context, widget.session)) return;
    setState(() {
      _busy = false;
      _sent = error == null;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bank = widget.offer.bank;
    return Scaffold(
      appBar: AppBar(
        // Smaller if the bank has a long name.
        title: FittedBox(
          fit: .scaleDown,
          child: Text(_sent ? 'Application sent' : 'Apply to $bank'),
        ),
      ),
      body: _sent
          ? _Sent(bank: bank)
          // Draws the form again when a document is added.
          : ListenableBuilder(
              listenable: widget.session,
              builder: (context, _) => _form(context),
            ),
    );
  }

  Widget _form(BuildContext context) {
    final theme = Theme.of(context);
    final LoanOffers(:depositPercent, :months, :price, :deposit, :loanAmount) =
        widget.offers;
    final offer = widget.offer;
    return SingleChildScrollView(
      padding: const .all(16),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          CarRow(
            photo: widget.car.photo,
            name: '${widget.car.name} ${widget.car.year}',
            children: [BigPayment(offer.paymentPerMonth)],
          ),
          Text(
            'for $months months · ${offer.interestInWords}',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
          GreyBox(
            child: Column(
              spacing: 4,
              children: [
                MoneyRow('Price', formatDollars(price)),
                MoneyRow('Deposit ($depositPercent%)', formatDollars(deposit)),
                MoneyRow('Loan', formatDollars(loanAmount)),
                MoneyRow(
                  'Total interest',
                  formatDollars('${offer.totalInterest}'),
                ),
              ],
            ),
          ),
          _Documents(
            session: widget.session,
            failed: _documentsFailed,
            onTryAgain: _loadDocuments,
          ),
          // A checkbox has empty space around it. Moving it left puts the box
          // under the names of the documents.
          Transform.translate(
            offset: const Offset(-8, 0),
            child: CheckboxListTile(
              contentPadding: .zero,
              horizontalTitleGap: 4,
              controlAffinity: .leading,
              // The box is next to the first line.
              titleAlignment: .top,
              materialTapTargetSize: .shrinkWrap,
              visualDensity: .compact,
              value: _agreed,
              onChanged: _busy
                  ? null
                  : (agreed) => setState(() => _agreed = agreed ?? false),
              title: Text(
                'I agree to share my name, phone number, documents and the '
                'details on this page with ${offer.bank}.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
          // Codes are only for a driver's first EV.
          if (widget.session.driver case final driver? when !driver.hasEv)
            if (driver.invitedBy case final friend?)
              Text('Invited by $friend', textAlign: .center)
            else
              TextButton(
                onPressed: _busy
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        builder: (_) =>
                            InviteCodeDialog(session: widget.session),
                      ),
                child: const Text('I have an invite code'),
              ),
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: _busy || !_hasDocuments ? null : _send,
            child: Text(_busy ? 'Sending...' : 'Send application'),
          ),
          Text(
            'The bank decides. Bank fees are not included.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// The same 4 documents as in Me, to add or change them here.
class _Documents extends StatelessWidget {
  const _Documents({
    required this.session,
    required this.failed,
    required this.onTryAgain,
  });

  final Session session;

  /// The list couldn't be loaded.
  final bool failed;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final missing = session.missingDocuments.length;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text('Your documents', style: Theme.of(context).textTheme.titleMedium),
        if (session.documents == null)
          failed
              ? TryAgain(onPressed: onTryAgain)
              : const Center(child: CircularProgressIndicator())
        else ...[
          Text(
            missing == 0
                ? 'All ${DocumentKind.values.length} added'
                : 'Add $missing more before you can apply.',
          ),
          for (final kind in DocumentKind.values)
            DocumentRow(session: session, kind: kind),
        ],
      ],
    );
  }
}

class _Sent extends StatelessWidget {
  const _Sent({required this.bank});

  final String bank;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const .all(24),
        child: Column(
          mainAxisSize: .min,
          spacing: 16,
          children: [
            Text(
              'Your application was sent to $bank.\n'
              'They will look at it and decide.',
              textAlign: .center,
            ),
            const Text(
              'See the answer in Me, under My applications.',
              textAlign: .center,
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
