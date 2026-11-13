import 'package:flutter/material.dart';

/// Design tokens for Between Us
/// Theme: Dark archival, cinematic, minimal, tactile, elegant, personal, calm.
abstract final class AppColors {
  // Surfaces
  static const Color background = Color(0xFF080A0F);
  static const Color surfaceSecondary = Color(0xFF0D111A);
  static const Color surfaceRaised = Color(0xFF161C2A);
  static const Color surfaceOverlay = Color(0xDD080A0F);

  // Borders & Dividers
  static const Color border = Color(0x12FFFFFF); // ~7% white
  static const Color borderSubtle = Color(0x0AFFFFFF); // ~4% white
  static const Color borderStrong = Color(0x24FFFFFF); // ~14% white

  // Accents
  static const Color accent = Color(0xFFF59E0B); // Amber 500
  static const Color accentSecondary = Color(0xFFD97706); // Amber 600
  static const Color accentMuted = Color(0x26F59E0B); // 15% Amber

  // Semantic
  static const Color success = Color(0xFF10B981); // Emerald 500
  static const Color error = Color(0xFFEF4444); // Red 500
  static const Color warning = Color(0xFFFBBF24); // Amber 400
  static const Color info = Color(0xFF38BDF8); // Sky 400

  // Text Hierarchy
  static const Color textPrimary = Color(0xFFF3F4F6); // Soft warm white
  static const Color textSecondary = Color(0xFF9CA3AF); // Muted neutral
  static const Color textTertiary = Color(0xFF6B7280); // Subdued metadata
  static const Color textInverse = Color(0xFF080A0F); // Contrast for accent buttons

  // Mood colors (for journal & memory states)
  static const Color moodHappy = Color(0xFFFBBF24);
  static const Color moodCalm = Color(0xFF38BDF8);
  static const Color moodGrateful = Color(0xFF34D399);
  static const Color moodSad = Color(0xFF818CF8);
  static const Color moodExcited = Color(0xFFF97316);
  static const Color moodAnxious = Color(0xFFA78BFA);
  static const Color moodReflective = Color(0xFFE2E8F0);
}
