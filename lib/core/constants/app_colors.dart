import 'package:flutter/material.dart';

class AppColors {
  // Primary (Ocean Azure - Clean, trustworthy, fresh)
  static const Color primary = Color(0xFF0284C7); // Sky 600
  static const Color primaryLight = Color(0xFF38BDF8); // Sky 400
  static const Color primaryDark = Color(0xFF0369A1); // Sky 700
  static const Color primaryContainer = Color(0xFFE0F2FE); // Sky 100
  static const Color primarySoft = Color(0xFFF0F9FF); // Sky 50

  // Deep Navy (For high-contrast executive cards & hero banners)
  static const Color navyDark = Color(0xFF0B192C);

  // Status & Accents
  static const Color success = Color(0xFF10B981); // Emerald 500
  static const Color successDark = Color(0xFF059669); // Emerald 600
  static const Color successContainer = Color(0xFFECFDF5); // Emerald 50
  static const Color successBorder = Color(0xFFA7F3D0);

  static const Color warning = Color(0xFFF59E0B); // Amber 500
  static const Color warningDark = Color(0xFFD97706); // Amber 600
  static const Color warningContainer = Color(0xFFFFFBEB); // Amber 50
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color danger = Color(0xFFEF4444); // Rose / Red 500
  static const Color dangerDark = Color(0xFFDC2626); // Red 600
  static const Color dangerContainer = Color(0xFFFEF2F2); // Red 50
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color info = Color(0xFF0EA5E9);
  static const Color infoContainer = Color(0xFFE0F2FE);

  // Special / Unit Accents (Satuan / Meter)
  static const Color purple = Color(0xFF8B5CF6);
  static const Color purpleDark = Color(0xFF7C3AED);
  static const Color purpleContainer = Color(0xFFF5F3FF);

  // Neutral / Backgrounds
  static const Color background = Color(0xFFF6F8FB); // Crisp warm-slate canvas
  static const Color surface = Colors.white;
  static const Color cardBg = Colors.white;

  // Text
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400

  // Borders & Dividers
  static const Color border = Color(0xFFE2E8F0); // Slate 200
  static const Color borderSubtle = Color(0xFFF1F5F9); // Slate 100
  static const Color inputBorder = Color(0xFFCBD5E1); // Slate 300

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroNavyGradient = LinearGradient(
    colors: [Color(0xFF0B192C), Color(0xFF1E293B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Layered Shadow System (Prevents generic harsh drop shadows)
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.02),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
}
