import 'package:material_ui/material_ui.dart';

const appFont = 'KantumruyPro';

const buttonText = TextStyle(fontFamily: appFont, fontSize: 17, fontWeight: FontWeight.w700);

/// Green is energy and availability. Mango is reward, or the one selected thing. Forest is the dark ground.
abstract final class AppColors {
  static const background = Color(0xFFF4F6F5);
  static const ink = Color(0xFF1F2328);
  static const muted = Color(0xFF5B636B);
  static const line = Color(0xFFE2E6E9);
  static const green = Color(0xFF00803E);
  static const greenDark = Color(0xFF006B33);
  static const greenBright = Color(0xFF00B14F);
  static const forest = Color(0xFF06382A);
  static const mango = Color(0xFFFFC83D);
}

final appTheme = ThemeData(
  fontFamily: appFont,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.greenBright,
    primary: AppColors.green,
    onSurface: AppColors.ink,
    surface: Colors.white,
  ),
  // Kantumruy's 400 is too thin for small Khmer text in sunlight.
  textTheme: const TextTheme(
    bodyMedium: TextStyle(fontWeight: FontWeight.w500),
    bodyLarge: TextStyle(fontWeight: FontWeight.w500),
  ),
  scaffoldBackgroundColor: AppColors.background,
);
