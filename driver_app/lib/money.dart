/// Turns 183 into "$183/month".
String perMonth(int dollars) => '${formatDollars('$dollars')}/month';

/// Turns "0.3400" into "$0.34/kWh", and "0.3375" into "$0.3375/kWh".
String perKwh(String dollars) =>
    '\$${dollars.replaceFirst(RegExp(r'0{1,2}$'), '')}/kWh';

/// Turns "24500.50" into "$24,500.50", and "20000.00" into "$20,000".
String formatDollars(String amount) {
  final [dollars, ...cents] = amount.split('.');
  final withCommas = dollars.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  final hasCents = cents.isNotEmpty && int.parse(cents.first) != 0;
  return hasCents ? '\$$withCommas.${cents.first}' : '\$$withCommas';
}

/// Turns "6.40" into 640.
int toCents(String amount) => (double.parse(amount) * 100).round();

/// Turns 640 into "$6.40", and 800 into "$8.00". A bill always shows its cents.
String formatCents(int cents) {
  final dollars = formatDollars('${cents ~/ 100}');
  return '$dollars.${'${cents % 100}'.padLeft(2, '0')}';
}
