import 'package:material_ui/material_ui.dart';

/// Switch's own colour. Too bright to read as text on white, so it is only used
/// behind black text.
const brandColor = Color(0xFF3DDC84);

/// Almost black: text and main buttons.
const inkColor = Color(0xFF0D0F0E);

/// Light grey, behind text fields and coupons.
const boxColor = Color(0xFFF1F3F2);

const _greyText = Color(0xFF626865);
const _lineColor = Color(0xFFE3E6E4);

final _colors = ColorScheme.fromSeed(seedColor: brandColor).copyWith(
  // A darker green, for text and icons on white.
  primary: const Color(0xFF0A7A43),
  onPrimary: Colors.white,
  primaryContainer: brandColor,
  onPrimaryContainer: inkColor,
  // The chosen option in a row of options.
  secondaryContainer: inkColor,
  onSecondaryContainer: Colors.white,
  surface: Colors.white,
  onSurface: inkColor,
  onSurfaceVariant: _greyText,
  outlineVariant: _lineColor,
);

final _buttonShape = RoundedRectangleBorder(borderRadius: .circular(14));
const _buttonSize = Size(64, 50);
const _buttonText = TextStyle(
  fontFamily: 'Kantumruy Pro',
  fontSize: 16,
  fontWeight: .w600,
);

/// The look of the whole app: colours, letters, buttons and boxes.
final switchTheme = ThemeData(
  colorScheme: _colors,
  fontFamily: 'Kantumruy Pro',
  textTheme: const TextTheme(
    displaySmall: TextStyle(fontWeight: .w700, height: 1.1),
    headlineMedium: TextStyle(fontWeight: .w700),
    headlineSmall: TextStyle(fontWeight: .w700),
    titleLarge: TextStyle(fontWeight: .w700),
    titleMedium: TextStyle(fontWeight: .w600, letterSpacing: 0),
    // Flutter's normal spacing is made for another font and is too wide here.
    bodyLarge: TextStyle(letterSpacing: 0),
    bodyMedium: TextStyle(letterSpacing: 0),
    bodySmall: TextStyle(letterSpacing: 0),
  ),
  appBarTheme: const AppBarThemeData(
    backgroundColor: Colors.white,
    scrolledUnderElevation: 0,
    titleTextStyle: TextStyle(
      fontFamily: 'Kantumruy Pro',
      fontSize: 26,
      fontWeight: .w700,
      color: inkColor,
    ),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.white,
    // A soft shadow, because the page behind it is white too.
    elevation: 8,
    shadowColor: Colors.black38,
    indicatorColor: brandColor,
    iconTheme: .resolveWith(
      (states) => IconThemeData(
        color: states.contains(WidgetState.selected) ? inkColor : _greyText,
      ),
    ),
    labelTextStyle: .resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? const TextStyle(fontSize: 12, fontWeight: .w700, color: inkColor)
          : const TextStyle(fontSize: 12, fontWeight: .w500, color: _greyText),
    ),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: .circular(20),
      side: const BorderSide(color: _lineColor),
    ),
  ),
  listTileTheme: const ListTileThemeData(
    iconColor: inkColor,
    titleTextStyle: TextStyle(
      fontFamily: 'Kantumruy Pro',
      fontSize: 16,
      fontWeight: .w600,
      color: inkColor,
    ),
    subtitleTextStyle: TextStyle(
      fontFamily: 'Kantumruy Pro',
      fontSize: 14,
      color: _greyText,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: inkColor,
      foregroundColor: Colors.white,
      minimumSize: _buttonSize,
      shape: _buttonShape,
      textStyle: _buttonText,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: inkColor,
      minimumSize: _buttonSize,
      shape: _buttonShape,
      textStyle: _buttonText,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: inkColor,
      textStyle: _buttonText,
    ),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: boxColor,
    floatingLabelStyle: const TextStyle(color: _greyText),
    enabledBorder: _BoxBorder(.none),
    disabledBorder: _BoxBorder(.none),
    focusedBorder: _BoxBorder(const BorderSide(color: inkColor, width: 2)),
    errorBorder: _BoxBorder(BorderSide(color: _colors.error)),
    focusedErrorBorder: _BoxBorder(BorderSide(color: _colors.error, width: 2)),
  ),
);

/// A rounded box around a text field, with the label inside the box. Flutter puts
/// the label on top of the line for a normal outline.
class _BoxBorder extends OutlineInputBorder {
  _BoxBorder(BorderSide side)
    : super(borderSide: side, borderRadius: .circular(14));

  @override
  bool get isOutline => false;

  /// Without the gap that a normal outline leaves for its label.
  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) => super.paint(canvas, rect, textDirection: textDirection);
}
