import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/add_photo_button.dart';
import '../widgets/car_row.dart';
import '../widgets/close_if_logged_out.dart';
import '../widgets/grey_box.dart';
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
  final _income = TextEditingController();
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

  @override
  void dispose() {
    _income.dispose();
    super.dispose();
  }

  int? get _monthlyIncome => int.tryParse(_income.text.trim());

  /// Only a warning: the bank decides, not the app.
  bool get _isTooMuch {
    final income = _monthlyIncome;
    return income != null &&
        income > 0 &&
        widget.offer.paymentPerMonth * 2 > income;
  }

  Future<void> _send() async {
    if (_busy) return;
    final income = _monthlyIncome;
    final String? problem;
    if (income == null || income < 1 || income > 100000) {
      problem = 'Enter your monthly income in whole dollars, like 600.';
    } else if (!_agreed) {
      problem = 'Tick the box to agree before sending.';
    } else {
      problem = null;
    }
    setState(() {
      _busy = problem == null;
      _error = problem;
    });
    if (problem != null) return;

    final error = await widget.session.apply(
      car: widget.car,
      offers: widget.offers,
      offer: widget.offer,
      monthlyIncome: income!,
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
          TextField(
            controller: _income,
            enabled: !_busy,
            keyboardType: .number,
            textInputAction: .done,
            // Draws the page again, so the warning follows what they type.
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: r'Monthly income ($)',
              hintText: 'Example: 600',
            ),
          ),
          if (_isTooMuch)
            Row(
              crossAxisAlignment: .start,
              spacing: 8,
              children: [
                Icon(Icons.warning_amber, color: theme.colorScheme.error),
                Expanded(
                  child: Text(
                    'The loan payment is ${perMonth(offer.paymentPerMonth)}. '
                    "That's more than half of your income, so the bank may "
                    'refuse.',
                  ),
                ),
              ],
            ),
          _Documents(
            session: widget.session,
            failed: _documentsFailed,
            onTryAgain: _loadDocuments,
          ),
          // A checkbox has empty space around it. Moving it left puts the box
          // under the icon of "Your documents".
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

/// The documents that are still missing, each with a button to add it here.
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
    final theme = Theme.of(context);
    final missing = session.missingDocuments;
    if (session.documents != null && missing.isEmpty) {
      return ListTile(
        contentPadding: .zero,
        leading: const Icon(Icons.check_circle),
        title: const Text('Your documents'),
        subtitle: Text('All ${DocumentKind.values.length} added'),
      );
    }
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Text('Your documents', style: theme.textTheme.titleMedium),
        if (session.documents == null)
          failed
              ? TryAgain(onPressed: onTryAgain)
              : const Center(child: CircularProgressIndicator())
        else ...[
          Text('Add ${missing.length} more before you can apply.'),
          for (final kind in missing)
            ListTile(
              // Each button keeps its own "Uploading..." when a row goes away.
              key: ValueKey(kind),
              contentPadding: .zero,
              leading: Icon(
                Icons.circle_outlined,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              title: Text(kind.label),
              subtitle: switch (kind.hint(session.photosOf(kind).length)) {
                final hint? => Text(hint),
                null => null,
              },
              trailing: AddPhotoButton(
                session: session,
                kind: kind,
                isSmall: true,
              ),
            ),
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
            Icon(
              Icons.check_circle,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            Text(
              'Your application was sent to $bank. They will look at it and '
              'decide.',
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
