import 'package:flutter/material.dart';

// ─── Accent Palette ───────────────────────────────────────────────────────────
class AccentPalette {
  final String name;
  final Color primary;   // used for active states, icons, focused borders
  final Color secondary; // used for gradients on buttons
  final Color glow;      // kept soft — only used in dark mode subtly
  final int value;

  const AccentPalette({
    required this.name,
    required this.primary,
    required this.secondary,
    required this.glow,
    required this.value,
  });
}

class AppAccents {
  // Muted, iOS-palette-inspired accent colours — no neons
  static const slate = AccentPalette(
    name: 'Slate',
    primary: Color(0xFF5E6AD2),   // soft indigo
    secondary: Color(0xFF8B97E8),
    glow: Color(0xFF5E6AD2),
    value: 0,
  );
  static const sage = AccentPalette(
    name: 'Sage',
    primary: Color(0xFF4CAF88),   // soft teal-green
    secondary: Color(0xFF80C9AD),
    glow: Color(0xFF4CAF88),
    value: 1,
  );
  static const blush = AccentPalette(
    name: 'Blush',
    primary: Color(0xFFE07B8F),   // muted rose
    secondary: Color(0xFFF0A8B5),
    glow: Color(0xFFE07B8F),
    value: 2,
  );
  static const dusk = AccentPalette(
    name: 'Dusk',
    primary: Color(0xFFB07FD4),   // soft lavender
    secondary: Color(0xFFCCA8E8),
    glow: Color(0xFFB07FD4),
    value: 3,
  );

  static const all = [slate, sage, blush, dusk];

  static AccentPalette fromValue(int value) {
    return all.firstWhere((p) => p.value == value, orElse: () => slate);
  }
}

// ─── Glass Style Helpers ──────────────────────────────────────────────────────
class GlassStyle {
  /// Light mode: milky-white card on pearl background — reference image style
  /// Dark mode: translucent dark panel with subtle luminous border
  static BoxDecoration decoration({
    required bool isDark,
    double borderRadius = 20,
    Color? accentColor, // ignored in light mode to avoid hard tints
  }) {
    if (isDark) {
      return BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      );
    } else {
      // ── Light: soft white card, barely-visible border, gentle shadow ──
      return BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Colors.white,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.055),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      );
    }
  }
}

// ─── App Theme Factory ────────────────────────────────────────────────────────
class AppTheme {
  // ── Light Theme — matches reference: pearl bg, milky cards, soft text ──────
  static ThemeData light(AccentPalette accent) {
    // Background: very light pearl-gray (iOS-style)
    const bg = Color(0xFFF2F3F8);
    // Card surface: near-white
    const surface = Color(0xFFFFFFFF);
    // Input/chip fill
    const surfaceVariant = Color(0xFFEEEFF5);
    // Primary text: near-black
    const textPrimary = Color(0xFF1A1A2E);
    // Secondary text: medium gray
    const textMuted = Color(0xFF8E8EA0);

    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Product',
      colorScheme: ColorScheme.light(
        primary: accent.primary,
        secondary: accent.secondary,
        surface: surface,
        surfaceContainerHighest: surfaceVariant,
        onPrimary: Colors.white,
        onSurface: textPrimary,
        error: const Color(0xFFD94F6B),
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'ClashDisplay',
          fontWeight: FontWeight.w600,
          fontSize: 18,
          color: textPrimary,
        ),
      ),
      textTheme: _buildTextTheme(textPrimary, textMuted),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent.primary;
          return const Color(0xFFD0D0DC);
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.90),
        selectedColor: accent.primary.withValues(alpha: 0.14),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
        labelStyle: const TextStyle(color: textPrimary, fontFamily: 'Product', fontSize: 13),
        secondaryLabelStyle: TextStyle(color: accent.primary, fontFamily: 'Product', fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: const StadiumBorder(),
      ),
      dividerColor: Colors.black.withValues(alpha: 0.07),
      hintColor: textMuted,
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: bg,
        selectedItemColor: accent.primary,
        unselectedItemColor: textMuted,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'ClashDisplay',
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: textMuted, fontFamily: 'Product'),
        labelStyle: const TextStyle(color: textMuted, fontFamily: 'Product'),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.primary, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent.primary,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        shadowColor: Colors.transparent,
      ),
    );
  }

  // ── Dark Theme — deep navy, soft glow (no neon saturation) ─────────────────
  static ThemeData dark(AccentPalette accent) {
    const bg = Color(0xFF0E0F1A);
    const surface = Color(0xFF161728);
    const surfaceVariant = Color(0xFF1E1F35);
    const textPrimary = Color(0xFFECECF8);
    const textMuted = Color(0xFF7878A0);

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Product',
      colorScheme: ColorScheme.dark(
        primary: accent.primary,
        secondary: accent.secondary,
        surface: surface,
        surfaceContainerHighest: surfaceVariant,
        onPrimary: Colors.white,
        onSurface: textPrimary,
        error: const Color(0xFFEF6B84),
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'ClashDisplay',
          fontWeight: FontWeight.w600,
          fontSize: 18,
          color: textPrimary,
        ),
      ),
      textTheme: _buildTextTheme(textPrimary, textMuted),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent.primary;
          return textMuted.withValues(alpha: 0.25);
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.07),
        selectedColor: accent.primary.withValues(alpha: 0.22),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        labelStyle: const TextStyle(color: textPrimary, fontFamily: 'Product', fontSize: 13),
        secondaryLabelStyle: TextStyle(color: accent.primary, fontFamily: 'Product', fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: const StadiumBorder(),
      ),
      dividerColor: Colors.white.withValues(alpha: 0.08),
      hintColor: textMuted,
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: bg,
        selectedItemColor: accent.primary,
        unselectedItemColor: textMuted,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'ClashDisplay',
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.07),
        hintStyle: TextStyle(color: textMuted, fontFamily: 'Product'),
        labelStyle: const TextStyle(color: textMuted, fontFamily: 'Product'),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.primary, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent.primary,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color muted) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'ClashDisplay',
        fontSize: 44,
        fontWeight: FontWeight.w600,
        color: primary,
        letterSpacing: -0.5,
      ),
      displayMedium: TextStyle(
        fontFamily: 'ClashDisplay',
        fontSize: 34,
        fontWeight: FontWeight.w600,
        color: primary,
        letterSpacing: -0.5,
      ),
      displaySmall: TextStyle(
        fontFamily: 'ClashDisplay',
        fontSize: 26,
        fontWeight: FontWeight.w500,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'ClashDisplay',
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'ClashDisplay',
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      bodyLarge: TextStyle(fontFamily: 'Product', fontSize: 16, color: primary, height: 1.5),
      bodyMedium: TextStyle(fontFamily: 'Product', fontSize: 14, color: primary, height: 1.5),
      bodySmall: TextStyle(fontFamily: 'Product', fontSize: 12, color: muted, height: 1.4),
      labelLarge: TextStyle(
        fontFamily: 'ClashDisplay',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: primary,
        letterSpacing: 0.3,
      ),
    );
  }
}
