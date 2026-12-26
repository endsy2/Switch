import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../session.dart';
import '../widgets/money_row.dart';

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
    if (!mounted) return;
    if (widget.session.status != .loggedIn) {
      // The login no longer works. Close this page to show the login screen.
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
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
        title: Text(_sent ? 'Application sent' : 'Apply to $bank'),
      ),
      body: _sent ? _Sent(bank: bank) : _form(context),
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
          Card(
            margin: .zero,
            child: Padding(
              padding: const .all(16),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: 8,
                children: [
                  Text(
                    '${widget.car.name} ${widget.car.year}',
                    style: theme.textTheme.titleMedium,
                  ),
                  MoneyRow('Price', formatDollars(price)),
                  MoneyRow(
                    'Deposit ($depositPercent%)',
                    formatDollars(deposit),
                  ),
                  MoneyRow('Loan', formatDollars(loanAmount)),
                  const Divider(),
                  Text(
                    perMonth(offer.paymentPerMonth),
                    style: theme.textTheme.headlineSmall,
                  ),
                  Text('for $months months'),
                  Text(offer.interestInWords, style: theme.textTheme.bodySmall),
                  const Divider(),
                  MoneyRow(
                    'Total interest',
                    formatDollars('${offer.totalInterest}'),
                  ),
                ],
              ),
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
              border: OutlineInputBorder(),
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
          CheckboxListTile(
            contentPadding: .zero,
            controlAffinity: .leading,
            value: _agreed,
            onChanged: _busy
                ? null
                : (agreed) => setState(() => _agreed = agreed ?? false),
            title: Text(
              'I agree to share my name, phone number and the details on this '
              'page with ${offer.bank}.',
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
            onPressed: _busy ? null : _send,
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
