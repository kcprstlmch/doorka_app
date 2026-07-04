import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const appBackground = Color(0xFFFFFFFF);
const appSurface = Color(0xFFFFFBEE);
const appSurfaceSoft = Color(0xFFF8F0DC);
const appTextPrimary = Color(0xFF2D2D27);
const appTextSecondary = Color(0xFF777060);
const appBorder = Color(0xFFE3D7BE);
const appBorderStrong = Color(0xFFCDBE9D);
const appBrand = Color(0xFF5D8D3D);
const appBrandSoft = Color(0xFFE8F1D7);
const appSuccess = Color(0xFF73A946);
const appInfo = Color(0xFF4F7E8F);
const appWarning = Color(0xFFD2A33A);
const appMuted = Color(0xFF817968);
const appWorkDark = Color(0xFF25281F);
const appWorkText = Color(0xFFF1EBD8);
const appDanger = Color(0xFFC75B4A);
const appPressedShadow = Color(0xFF8D7B59);
const appRadius = 6.0;

BoxDecoration appPixelPanelDecoration({
  Color color = appSurface,
  Color borderColor = appBorderStrong,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(appRadius),
    border: Border.all(color: borderColor),
  );
}

BoxDecoration appInsetPanelDecoration({
  Color color = appSurfaceSoft,
  Color borderColor = appBorder,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(appRadius),
    border: Border.all(color: borderColor),
  );
}

ThemeData buildAppTheme() {
  final baseTextTheme = GoogleFonts.interTextTheme();

  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: appBrand,
      brightness: Brightness.light,
      primary: appBrand,
      surface: appSurface,
      error: appDanger,
    ),
    fontFamilyFallback: const ['monospace'],
    textTheme: baseTextTheme.copyWith(
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontSize: 21,
        fontWeight: FontWeight.w900,
        color: appTextPrimary,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w900,
        color: appTextPrimary,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w900,
        color: appTextPrimary,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: appTextPrimary,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: appTextSecondary,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w800,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
    scaffoldBackgroundColor: appBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: appSurface,
      foregroundColor: appTextPrimary,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: appTextPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w900,
      ),
    ),
    dividerTheme: const DividerThemeData(color: appBorderStrong, thickness: 1),
    cardTheme: CardThemeData(
      color: appSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(appRadius),
        side: const BorderSide(color: appBorderStrong),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: appSurface,
      labelStyle: const TextStyle(
        color: appTextSecondary,
        fontWeight: FontWeight.w500,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(appRadius),
        borderSide: const BorderSide(color: appBorderStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(appRadius),
        borderSide: const BorderSide(color: appBorderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(appRadius),
        borderSide: const BorderSide(color: appBrand, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: appBrand,
        foregroundColor: appSurface,
        minimumSize: const Size.fromHeight(52),
        elevation: 0,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(appRadius),
          side: const BorderSide(color: Color(0xFF416A2A), width: 2),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: appTextPrimary,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: appBorderStrong),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(appRadius),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: appBrand,
        textStyle: const TextStyle(fontWeight: FontWeight.w900),
      ),
    ),
    useMaterial3: true,
  );
}
