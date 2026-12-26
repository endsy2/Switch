/// Turns 183 into "$183/month".
String perMonth(int dollars) => '${formatDollars('$dollars')}/month';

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
