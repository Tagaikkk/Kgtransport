import 'package:material_ui/material_ui.dart';

/// Палитра: красный и солнечно-жёлтый флага Кыргызстана на тёплом «войлочном» фоне.
abstract final class AppColors {
  static const red = Color(0xFFE8112D);
  static const redDeep = Color(0xFFB0001E);
  static const redSoft = Color(0xFFFFE3E6);
  static const sun = Color(0xFFFFC400);
  static const sunSoft = Color(0xFFFFF3C4);
  static const ink = Color(0xFF14161E);
  static const ink2 = Color(0xFF4A4D5A);
  static const ink3 = Color(0xFF8A8D99);
  static const sand = Color(0xFFF6F3EC);
  static const line = Color(0xFFE8E3D7);
  static const green = Color(0xFF0F8A4F);
  static const greenSoft = Color(0xFFDDF3E6);
  static const blue = Color(0xFF2557D6);
  static const blueSoft = Color(0xFFE2EAFF);
  static const orange = Color(0xFFB86A00);
  static const orangeSoft = Color(0xFFFFEDCC);

  /// Цвет раздела — одинаковый на главной, в «Моих» и в заголовках экранов.
  static const intercity = red;
  static const cargo = ink;
  static const special = sun;

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF3B3B), red, redDeep],
    stops: [0, 0.45, 1],
  );
}

const _radius = 16.0;

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.red,
    onPrimary: Colors.white,
    primaryContainer: AppColors.redSoft,
    onPrimaryContainer: Color(0xFF5C0010),
    secondary: AppColors.sun,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.sunSoft,
    onSecondaryContainer: Color(0xFF3D2E00),
    tertiary: AppColors.ink,
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFE9E7F0),
    onTertiaryContainer: AppColors.ink,
    error: Color(0xFFC62828),
    onError: Colors.white,
    surface: Colors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.ink2,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFFBF9F4),
    surfaceContainer: Color(0xFFF3F0E8),
    surfaceContainerHigh: Color(0xFFEDE9DF),
    surfaceContainerHighest: Color(0xFFE6E1D5),
    outline: Color(0xFFCFC9BA),
    outlineVariant: AppColors.line,
  );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Roboto');
  final text = base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radius));
  const buttonSize = Size(64, 54);
  const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.1);

  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.sand,
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.8),
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.6),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.sand,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Roboto', fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink, letterSpacing: -0.3),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: AppColors.line)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, shape: shape, textStyle: buttonText),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: shape,
        textStyle: buttonText,
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: Color(0xFFCFC9BA)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(AppColors.line),
      enabledBorder: border(AppColors.line),
      focusedBorder: border(AppColors.red, 1.6),
      errorBorder: border(const Color(0xFFC62828)),
      focusedErrorBorder: border(const Color(0xFFC62828), 1.6),
      labelStyle: const TextStyle(color: AppColors.ink2),
      floatingLabelStyle: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w600),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: const BorderSide(color: AppColors.line),
      backgroundColor: Colors.white,
      selectedColor: AppColors.ink,
      secondarySelectedColor: AppColors.ink,
      checkmarkColor: Colors.white,
      labelStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
      secondaryLabelStyle: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(shape),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.ink : Colors.white),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.ink),
        iconColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.sun : AppColors.ink2),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.line)),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w700)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 70,
      indicatorColor: AppColors.redSoft,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? AppColors.red : AppColors.ink2,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? AppColors.red : AppColors.ink2),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.sand,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    listTileTheme: const ListTileThemeData(iconColor: AppColors.ink2),
    dividerTheme: const DividerThemeData(color: AppColors.line, space: 1, thickness: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.green : null),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: AppColors.red, thumbColor: AppColors.red, inactiveTrackColor: AppColors.line),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.red),
  );
}
