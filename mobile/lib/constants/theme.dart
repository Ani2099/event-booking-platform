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

  // Accent Colors (Vibrant Pulse Color Palette)
  static const Color accentPurple = Color(0xFF24389C); // Deep Indigo
  static const Color accentBlue = Color(0xFF006875); // Electric Teal
  static const Color accentPink = Color(0xFF00E3FD); // Electric Cyan

  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Seating Colors
  static const Color seatAvailable = Color(0xFF475569);
  static const Color seatBooked = Color(0xFF1E293B);
  static const Color seatSelected = Color(0xFF10B981);
  static const Color seatVip = Color(0xFF24389C); // Indigo
  static const Color seatPremium = Color(0xFFBA1A1A); // Deep Red
  static const Color seatGold = Color(0xFFF59E0B);
  static const Color seatSilver = Color(0xFF00E3FD); // Electric Cyan

  // Premium Gradients
  static const LinearGradient gradPrimary = LinearGradient(
    colors: [accentPurple, accentPink], // Deep Indigo to Electric Cyan
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient gradSecondary = LinearGradient(
    colors: [accentBlue, accentPurple],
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
        displayLarge: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: textPrimary, letterSpacing: -0.02),
        displayMedium: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: textPrimary, letterSpacing: -0.02),
        displaySmall: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary, letterSpacing: -0.01),
        headlineMedium: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: textPrimary, letterSpacing: -0.01),
        titleLarge: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600, color: textPrimary),
        titleMedium: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500, color: textPrimary),
        bodyLarge: GoogleFonts.inter(fontSize: 14, color: textPrimary),
        bodyMedium: GoogleFonts.inter(fontSize: 13, color: textSecondary),
        bodySmall: GoogleFonts.inter(fontSize: 11, color: textMuted),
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
