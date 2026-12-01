import 'package:flutter/material.dart';

import '../core/models/school.dart';

/// The Figma design system's brand blue (verified via the Figma API against
/// the Parent persona file, 2026-09-16) — the fallback color passed into
/// [buildAppTheme] when a school hasn't set its own primary color. Screen
/// code should NOT reference this constant directly anymore: read
/// `Theme.of(context).colorScheme.primary` instead, which resolves to the
/// tenant's live saved brand color (or falls back to this same constant when
/// none is set). Note: this is slightly different from the web app's
/// --color-brand-500 (#1A74D8), which this constant matched before the
/// Figma verification; the mobile app now follows Figma.
const Color kDefaultBrandColor = Color(0xFF1663B8);

/// The one grey used for secondary/muted text and icons across the app.
const Color kGreyColor = Color(0xFF808080);

/// Status colors verified against the Figma file's actual fills (not
/// guessed from screenshots) — used for success/present/paid,
/// warning/late, and error/urgent/overdue states respectively.
const Color kSuccessColor = Color(0xFF16A34A);
const Color kWarningColor = Color(0xFFEA580C);
const Color kErrorColor = Color(0xFFE80000);

/// The dark navy used for summary/highlight cards (Finance, Attendance)
/// throughout the Parent persona in Figma.
const Color kDarkCardColor = Color(0xFF061B32);

/// A distinct, slightly lighter blue Figma uses specifically for the
/// featured "Next Class" hero card and live-join buttons (Teacher persona)
/// — kept apart from the tenant brand color (`Theme.of(context).colorScheme.primary`,
/// falling back to [kDefaultBrandColor]) used everywhere else.
const Color kCtaBlue = Color(0xFF1A74D8);

Color? _parseHexColor(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  var value = hex.replaceFirst('#', '');
  if (value.length == 6) value = 'FF$value';
  final parsed = int.tryParse(value, radix: 16);
  return parsed == null ? null : Color(parsed);
}

ThemeData buildAppTheme(School? school) {
  final brand = _parseHexColor(school?.primaryColor) ?? kDefaultBrandColor;
  final accent = _parseHexColor(school?.secondaryColor);
  final background = _parseHexColor(school?.appBackgroundColor) ?? const Color(0xFFFAFAFA);
  final colorScheme = ColorScheme.fromSeed(
    seedColor: brand,
    primary: brand,
    secondary: accent ?? kSuccessColor,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: background,
    fontFamily: 'Roboto',
    appBarTheme: AppBarTheme(
      backgroundColor: brand,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: brand,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: brand, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: brand,
      unselectedItemColor: const Color(0xFFAAAAAA),
      selectedLabelStyle: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 11,
      ),
      unselectedLabelStyle: const TextStyle(
        fontWeight: FontWeight.normal,
        fontSize: 11,
      ),
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
  );
}
