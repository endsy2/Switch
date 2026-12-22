/// Money is integer cents everywhere: 5000 -> "$50", 25 -> "$0.25".
String formatCents(int cents) {
  final whole = '\$${cents ~/ 100}';
  final rest = cents % 100;
  return rest == 0 ? whole : '$whole.${rest.toString().padLeft(2, '0')}';
}
