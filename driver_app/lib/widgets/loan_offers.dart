import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../money.dart';
import '../screens/apply_screen.dart';
import '../session.dart';
import '../theme.dart';
import 'green_label.dart';
import 'grey_box.dart';
import 'money_bars.dart';
import 'money_row.dart';
import 'try_again.dart';

/// The driver picks a deposit and a number of months, and sees every bank's loan
/// for this car, cheapest first.
class CompareLoans extends StatefulWidget {
  const CompareLoans({super.key, required this.session, required this.car});

  final Session session;
  final Car car;

  @override
  State<CompareLoans> createState() => _CompareLoansState();
}

class _CompareLoansState extends State<CompareLoans> {
  int _deposit = 20;
  int _months = 48;
  late Future<LoanOffers> _offers = _load();

  Future<LoanOffers> _load() async {
    try {
      return await widget.session.call(
        (token) => widget.session.api.loanOffers(
          token,
          carId: widget.car.id,
          depositPercent: _deposit,
          months: _months,
        ),
      );
    } on ApiException catch (error) {
      // The login no longer works. Close this page to show the login screen.
      if (error.statusCode == 401 && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      rethrow;
    }
  }

  /// Saves the driver's choice and asks the backend again.
  void _choose({int? deposit, int? months}) {
    setState(() {
      _deposit = deposit ?? _deposit;
      _months = months ?? _months;
      _offers = _load();
    });
  }

  Future<void> _apply(LoanOffers offers, LoanOffer offer) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ApplyScreen(
          session: widget.session,
          car: widget.car,
          offers: offers,
          offer: offer,
        ),
      ),
    );
    // The bank may have changed the loan in the meantime.
    if (mounted) _choose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text('Compare loans', style: theme.textTheme.titleLarge),
        _Choices(
          label: 'Deposit',
          options: const {
            10: '10%',
            20: '20%',
            30: '30%',
            40: '40%',
            50: '50%',
          },
          selected: _deposit,
          onSelected: (deposit) => _choose(deposit: deposit),
        ),
        _Choices(
          label: 'Months',
          options: const {12: '12', 24: '24', 36: '36', 48: '48', 60: '60'},
          selected: _months,
          onSelected: (months) => _choose(months: months),
        ),
        FutureBuilder(
          future: _offers,
          builder: (context, snapshot) {
            final waiting = snapshot.connectionState != .done;
            if (waiting && !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return TryAgain(onPressed: _choose);
            // While waiting, the numbers on screen are for the last choice.
            return Opacity(
              opacity: waiting ? 0.3 : 1,
              // Draws the buttons again when the applications change.
              child: ListenableBuilder(
                listenable: widget.session,
                builder: (context, _) => _Results(
                  session: widget.session,
                  result: snapshot.requireData,
                  savings: widget.car.savings,
                  onApply: waiting ? null : _apply,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// A label with a row of options, all equally wide. One is always selected.
class _Choices extends StatelessWidget {
  const _Choices({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final Map<int, String> options;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(label, style: TextStyle(color: colors.onSurfaceVariant)),
        Row(
          spacing: 8,
          children: [
            for (final MapEntry(key: value, value: text) in options.entries)
              Expanded(
                child: ChoiceChip(
                  // As wide as the box, so the words are in the middle.
                  label: SizedBox(
                    width: .infinity,
                    child: Text(text, textAlign: .center),
                  ),
                  labelPadding: .zero,
                  labelStyle: TextStyle(
                    fontWeight: .w600,
                    color: value == selected ? Colors.white : inkColor,
                  ),
                  padding: const .symmetric(horizontal: 4, vertical: 10),
                  backgroundColor: boxColor,
                  side: .none,
                  shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                  showCheckmark: false,
                  selected: value == selected,
                  onSelected: (_) => onSelected(value),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.session,
    required this.result,
    required this.savings,
    required this.onApply,
  });

  final Session session;
  final LoanOffers result;
  final Savings? savings;

  /// Null while new loans are loading, so nobody applies with old numbers.
  final void Function(LoanOffers offers, LoanOffer offer)? onApply;

  @override
  Widget build(BuildContext context) {
    final offers = result.offers;
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          'You pay ${formatDollars(result.deposit)} first. '
          'The bank lends you ${formatDollars(result.loanAmount)}.',
        ),
        if (offers.isEmpty)
          const Text(
            'No loans for this choice. '
            'Try a bigger deposit or different months.',
          )
        else ...[
          for (final (index, offer) in offers.indexed)
            _OfferCard(
              offer: offer,
              months: result.months,
              savings: savings,
              // With only one loan, there is nothing to compare it with.
              isCheapest: index == 0 && offers.length > 1,
              application: session.openApplication(offer.loanProductId),
              onApply: switch (onApply) {
                final onApply? => () => onApply(result, offer),
                null => null,
              },
            ),
          Text(
            'This is an estimate. Bank fees are not included.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.months,
    required this.savings,
    required this.isCheapest,
    required this.application,
    required this.onApply,
  });

  final LoanOffer offer;
  final int months;
  final Savings? savings;
  final bool isCheapest;

  /// The driver's waiting or approved application for this loan, if any.
  final LoanApplication? application;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grey = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return Card(
      margin: .zero,
      child: Padding(
        padding: const .all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(offer.bank, style: theme.textTheme.titleMedium),
                ),
                if (isCheapest) const GreenLabel('Cheapest'),
              ],
            ),
            Text('${offer.name} · $months months', style: grey),
            const SizedBox(height: 8),
            // The biggest number, because this is what they pay the bank.
            BigPayment(offer.paymentPerMonth),
            Text(offer.interestInWords, style: grey),
            const SizedBox(height: 12),
            if (savings case final savings?) ...[
              _ComparedWithNow(offer: offer, savings: savings),
              const SizedBox(height: 12),
            ],
            MoneyRow('Total interest', formatDollars('${offer.totalInterest}')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: application == null ? onApply : null,
              child: Text(switch (application?.status) {
                .waiting => 'Waiting for the bank',
                .approved => 'Approved',
                .started => 'Loan started',
                // If it was refused or didn't go ahead, they can apply again.
                .refused || .cancelled || null => 'Apply',
              }),
            ),
          ],
        ),
      ),
    );
  }
}

/// Everything they would spend each month, next to what they spend today.
class _ComparedWithNow extends StatelessWidget {
  const _ComparedWithNow({required this.offer, required this.savings});

  final LoanOffer offer;
  final Savings savings;

  @override
  Widget build(BuildContext context) {
    final charging = (dollars: savings.chargingPerMonth, color: brandColor);
    final loan = (
      dollars: offer.paymentPerMonth,
      color: Theme.of(context).colorScheme.primary,
    );
    return GreyBox(
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 6,
        children: [
          MoneyBars([
            MoneyBar('Fuel now', [
              (dollars: savings.fuelPerMonth, color: inkColor),
            ]),
            MoneyBar('With EV', [charging, loan]),
          ]),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _ColorName('Charging', charging),
              _ColorName('Loan', loan),
            ],
          ),
        ],
      ),
    );
  }
}

/// Says what one colour in the bar is, like "Loan $251".
class _ColorName extends StatelessWidget {
  const _ColorName(this.name, this.part);

  final String name;
  final BarPart part;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 6,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: part.color,
            borderRadius: .circular(3),
          ),
        ),
        Text('$name ${formatDollars('${part.dollars}')}'),
      ],
    );
  }
}
