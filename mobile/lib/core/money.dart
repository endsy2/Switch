/// Money is integer cents everywhere: 5000 -> "$50", 25 -> "$0.25", 2490000 -> "$24,900".
String formatCents(int cents) {
  final digits = '${cents ~/ 100}'.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  final rest = cents % 100;
  return rest == 0 ? '\$$digits' : '\$$digits.${rest.toString().padLeft(2, '0')}';
}
