import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../dates.dart';
import '../money.dart';
import '../widgets/grab_wallet_label.dart';
import '../widgets/money_row.dart';

/// Shown after paying for a charge.
class PaidScreen extends StatelessWidget {
  const PaidScreen({super.key, required this.bill, required this.receipt});

  final Bill bill;
  final Receipt receipt;

  /// Leaves the app. The phone then shows what was open before it: the station's page.
  void _backToStation(BuildContext context) {
    Navigator.of(context).pop();
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final paidAt = dayAndTime(receipt.paidAt, now: inCambodia(DateTime.now()));
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const .fromLTRB(20, 48, 20, 20),
                children: [
                  Text(
                    'Paid',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                  Text(
                    formatCents(receipt.paid),
                    style: theme.textTheme.displaySmall?.copyWith(fontSize: 44),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${bill.stationName} · $paidAt',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  _Details(bill: bill, receipt: receipt),
                ],
              ),
            ),
            Padding(
              padding: const .fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: 10,
                children: [
                  FilledButton(
                    onPressed: () => _backToStation(context),
                    child: const Text('Back to the station'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.bill, required this.receipt});

  final Bill bill;
  final Receipt receipt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: .zero,
      child: Padding(
        padding: const .all(16),
        child: Column(
          spacing: 12,
          children: [
            MoneyRow('Energy', bill.energy),
            MoneyRow('Total', formatCents(bill.total)),
            if (receipt.discount > 0)
              MoneyRow(
                'Reward',
                '−${formatCents(receipt.discount)}',
                color: theme.colorScheme.primary,
              ),
            const Divider(height: 1),
            DefaultTextStyle.merge(
              style: theme.textTheme.titleLarge,
              child: MoneyRow('You paid', formatCents(receipt.paid)),
            ),
            Row(
              spacing: 8,
              children: [
                const Expanded(child: GrabWalletLabel('Grab wallet now')),
                Text(
                  formatCents(receipt.balance),
                  style: const TextStyle(fontWeight: .w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
