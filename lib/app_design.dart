import 'package:flutter/material.dart';

const appBackground = Color(0xFFFFFFFF);
const appSurface = appBackground;
const appSurfaceSoft = appBackground;
const appTextPrimary = Color(0xFF2D2D27);
const appTextSecondary = Color(0xFF6F695C);
const appBorder = Color(0xFFE3D7BE);
const appBorderStrong = Color(0xFFCDBE9D);
const appBrand = Color(0xFF4F7D34);
const appBrandSoft = Color(0xFFE8F1D7);
const appSuccess = Color(0xFF73A946);
const appInfo = Color(0xFF4F7E8F);
const appWarning = Color(0xFFF2CC4D);
const appFavoriteGold = Color(0xFFD4AF37);
const appMuted = appTextSecondary;
const appWorkDark = Color(0xFF25281F);
const appWorkText = Color(0xFFF1EBD8);
const appDanger = Color(0xFFB64B3C);
const appPressedShadow = Color(0xFF8D7B59);
const appRadius = 6.0;
const appIconSize = 24.0;

const appBrandGradient = LinearGradient(
  colors: [appBrand, appWarning, appBrand, appWarning],
  stops: [0, 0.32, 0.68, 1],
);
const appBrandLineWidth = 1.0;

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors._(this.brightness, this._colors);

  final Brightness brightness;
  final Map<String, Color> _colors;

  static const light = AppColors._(Brightness.light, {
    'background': appBackground,
    'surface': appSurface,
    'surfaceSoft': appSurfaceSoft,
    'textPrimary': appTextPrimary,
    'textSecondary': appTextSecondary,
    'border': appBorder,
    'borderStrong': appBorderStrong,
    'brand': appBrand,
    'brandFill': appBrand,
    'brandSoft': appBrandSoft,
    'success': appSuccess,
    'info': appInfo,
    'warning': appWarning,
    'muted': appMuted,
    'workDark': appWorkDark,
    'workText': appWorkText,
    'danger': appDanger,
    'dangerFill': appDanger,
    'pressedShadow': appPressedShadow,
    'onAccent': Colors.white,
    'onBrand': Colors.white,
  });

  static const dark = AppColors._(Brightness.dark, {
    'background': Color(0xFF141618),
    'surface': Color(0xFF1E2124),
    'surfaceSoft': Color(0xFF292D31),
    'textPrimary': Color(0xFFF0F2F3),
    'textSecondary': Color(0xFFBAC2C8),
    'border': Color(0xFF3C4349),
    'borderStrong': Color(0xFF707A82),
    'brand': Color(0xFF9BCB77),
    'brandFill': Color(0xFF4B782F),
    'brandSoft': Color(0xFF293B23),
    'success': Color(0xFF91C96F),
    'info': Color(0xFF89BCCA),
    'warning': Color(0xFFE5BD65),
    'muted': Color(0xFFAEB7BE),
    'workDark': Color(0xFF25281F),
    'workText': Color(0xFFF1EBD8),
    'danger': Color(0xFFEF9B8C),
    'dangerFill': Color(0xFFB5463A),
    'pressedShadow': Color(0xFF070809),
    'onAccent': Colors.white,
    'onBrand': Colors.white,
  });

  static AppColors forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  Color get background => _colors['background']!;
  Color get surface => _colors['surface']!;
  Color get surfaceSoft => _colors['surfaceSoft']!;
  Color get textPrimary => _colors['textPrimary']!;
  Color get textSecondary => _colors['textSecondary']!;
  Color get border => _colors['border']!;
  Color get borderStrong => _colors['borderStrong']!;
  Color get brand => _colors['brand']!;
  Color get brandFill => _colors['brandFill']!;
  Color get brandSoft => _colors['brandSoft']!;
  Color get success => _colors['success']!;
  Color get info => _colors['info']!;
  Color get warning => _colors['warning']!;
  Color get muted => _colors['muted']!;
  Color get workDark => _colors['workDark']!;
  Color get workText => _colors['workText']!;
  Color get danger => _colors['danger']!;
  Color get dangerFill => _colors['dangerFill']!;
  Color get pressedShadow => _colors['pressedShadow']!;
  Color get onAccent => _colors['onAccent']!;
  Color get onBrand => _colors['onBrand']!;

  @override
  AppColors copyWith({Map<String, Color>? colors}) =>
      AppColors._(brightness, Map.unmodifiable({..._colors, ...?colors}));

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    return AppColors._(
      t < 0.5 ? brightness : other.brightness,
      Map.unmodifiable({
        for (final key in _colors.keys)
          key: Color.lerp(_colors[key], other._colors[key], t)!,
      }),
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColors get appColors {
    final theme = Theme.of(this);
    return theme.extension<AppColors>() ??
        AppColors.forBrightness(theme.brightness);
  }
}

class DashboardFlatSection extends InheritedWidget {
  const DashboardFlatSection({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DashboardFlatSection>() != null;

  @override
  bool updateShouldNotify(DashboardFlatSection oldWidget) => false;
}

BoxDecoration appPixelPanelDecoration(
  BuildContext context, {
  Color? color,
  Color? borderColor,
}) {
  return BoxDecoration(
    color: color ?? context.appColors.surface,
    borderRadius: DashboardFlatSection.of(context) ? null : BorderRadius.circular(appRadius),
    border: DashboardFlatSection.of(context) ? null
        : Border.all(color: borderColor ?? context.appColors.borderStrong),
  );
}

BoxDecoration appInsetPanelDecoration(
  BuildContext context, {
  Color? color,
  Color? borderColor,
}) {
  return BoxDecoration(
    color: color ?? context.appColors.surfaceSoft,
    borderRadius: BorderRadius.circular(appRadius),
    border: Border.all(color: borderColor ?? context.appColors.border),
  );
}

ThemeData buildAppTheme({
  Brightness brightness = Brightness.light,
  TextTheme? textTheme,
}) {
  final colors = AppColors.forBrightness(brightness);
  final baseTextTheme =
      textTheme ?? ThemeData(brightness: brightness).textTheme;

  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors.brand,
      brightness: brightness,
      primary: colors.brandFill,
      onPrimary: colors.onAccent,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      error: colors.dangerFill,
      onError: colors.onAccent,
      outline: colors.borderStrong,
      outlineVariant: colors.border,
    ),
    extensions: [colors],
    iconTheme: IconThemeData(size: appIconSize, color: colors.textSecondary),
    primaryIconTheme: IconThemeData(
      size: appIconSize,
      color: colors.textPrimary,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(iconSize: appIconSize),
    ),
    textTheme: baseTextTheme.copyWith(
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: colors.textPrimary,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: colors.textPrimary,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: colors.textPrimary,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: colors.textPrimary,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: colors.textSecondary,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
    scaffoldBackgroundColor: colors.background,
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      modalBackgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      headerForegroundColor: colors.textPrimary,
    ),
    timePickerTheme: TimePickerThemeData(backgroundColor: colors.surface),
    appBarTheme: AppBarTheme(
      iconTheme: IconThemeData(size: appIconSize),
      actionsIconTheme: IconThemeData(size: appIconSize),
      backgroundColor: colors.surface,
      foregroundColor: colors.textPrimary,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: colors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.borderStrong, thickness: 1),
    cardTheme: CardThemeData(
      color: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(appRadius),
        side: BorderSide(color: colors.borderStrong),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      labelStyle: TextStyle(
        color: colors.textSecondary,
        fontWeight: FontWeight.w400,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(appRadius),
        borderSide: BorderSide(color: colors.borderStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(appRadius),
        borderSide: BorderSide(color: colors.borderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(appRadius),
        borderSide: BorderSide(color: colors.brand, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colors.brandFill,
        foregroundColor: colors.onAccent,
        minimumSize: const Size.fromHeight(52),
        elevation: 0,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(appRadius),
          side: const BorderSide(color: appBrand, width: 2),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.textPrimary,
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: colors.borderStrong),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(appRadius),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.brand,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    useMaterial3: true,
  );
}
