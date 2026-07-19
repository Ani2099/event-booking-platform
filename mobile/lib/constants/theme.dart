import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Theme Colors
  static const Color bgDark = Color(0xFF0B0F19);
  static const Color bgCard = Color(0x73111827); // rgba(17, 24, 39, 0.45)
  static const Color bgCardHover = Color(0xA61F2937); // rgba(31, 41, 55, 0.65)
  static const Color borderGlass = Color(0x14FFFFFF); // rgba(255, 255, 255, 0.08)
  static const Color borderGlassFocus = Color(0x2EFFFFFF); // rgba(255, 255, 255, 0.18)

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Accent Colors
  static const Color accentPurple = Color(0xFFA855F7);
  static const Color accentBlue = Color(0xFF06B6D4);
  static const Color accentPink = Color(0xFFEC4899);

  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Seating Colors
  static const Color seatAvailable = Color(0xFF475569);
  static const Color seatBooked = Color(0xFF1E293B);
  static const Color seatSelected = Color(0xFF10B981);
  static const Color seatVip = Color(0xFFA855F7);
  static const Color seatPremium = Color(0xFFE11D48);
  static const Color seatGold = Color(0xFFF59E0B);
  static const Color seatSilver = Color(0xFF06B6D4);

  // Premium Gradients
  static const LinearGradient gradPrimary = LinearGradient(
    colors: [accentPurple, accentBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient gradSecondary = LinearGradient(
    colors: [accentPink, accentPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient gradDark = LinearGradient(
    colors: [Color(0xFF111827), bgDark],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient gradGlass = LinearGradient(
    colors: [Color(0x08FFFFFF), Color(0x03FFFFFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static RadialGradient gradGlow(Offset center) {
    return RadialGradient(
      colors: [accentPurple.withOpacity(0.15), Colors.transparent],
      center: Alignment(center.dx, center.dy),
      radius: 0.7,
    );
  }

  // Get Custom Dark Theme Config
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDark,
      primaryColor: accentPurple,
      hintColor: accentBlue,
      textTheme: TextTheme(
        displayLarge: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.bold, color: textPrimary),
        displayMedium: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: textPrimary),
        displaySmall: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: textPrimary),
        headlineMedium: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: textPrimary),
        titleLarge: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: textPrimary),
        titleMedium: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w500, color: textPrimary),
        bodyLarge: GoogleFonts.plusJakartaSans(fontSize: 14, color: textPrimary),
        bodyMedium: GoogleFonts.plusJakartaSans(fontSize: 13, color: textSecondary),
        bodySmall: GoogleFonts.plusJakartaSans(fontSize: 11, color: textMuted),
      ),
      colorScheme: const ColorScheme.dark(
        primary: accentPurple,
        secondary: accentBlue,
        surface: bgCard,
        error: danger,
      ),
    );
  }
}
