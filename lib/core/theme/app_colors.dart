import 'package:flutter/material.dart';

/// Design tokens for Between Us
/// Theme: Warm Ivory, Soft Beige, Warm White, Dark Warm Brown, Muted Taupe, Soft Earthy Sage.
/// A quiet, calm, editorial, personal memory journal and diary aesthetic.
abstract final class AppColors {
  // Main Canvas & Surfaces
  static const Color background = Color(0xFFF8F5EF); // Warm ivory / cream
  static const Color surfaceSecondary = Color(0xFFEDE6DA); // Soft beige
  static const Color surfaceRaised = Color(0xFFFFFFFF); // Pure clean warm white for elevated cards
  static const Color card = Color(0xFFFFFEFA); // Warm white card background
  static const Color surfaceOverlay = Color(0xDDF8F5EF);

  // Borders & Dividers
  static const Color border = Color(0xFFE5DED3); // Subtle beige
  static const Color borderSubtle = Color(0xFFEFE8DE); // Very light beige
  static const Color borderStrong = Color(0xFFD6CBC0); // Defined warm taupe border

  // Accents & Brand
  static const Color accent = Color(0xFFA4AA91); // Soft earthy sage
  static const Color accentSecondary = Color(0xFF8F967B); // Deep sage
  static const Color accentMuted = Color(0x33A4AA91); // Soft sage wash (20%)
  static const Color accentSubtle = Color(0x18A4AA91); // Very subtle sage tint (10%)

  // Semantic
  static const Color success = Color(0xFF7E9A82); // Muted organic olive green
  static const Color error = Color(0xFFBA6B64); // Soft terracotta red
  static const Color warning = Color(0xFFC99859); // Warm honey amber
  static const Color info = Color(0xFF7E97A6); // Slate blue-grey

  // Text Hierarchy
  static const Color textPrimary = Color(0xFF40382F); // Dark warm brown
  static const Color textSecondary = Color(0xFF918477); // Muted taupe
  static const Color textTertiary = Color(0xFFB4A89C); // Light taupe / subtle metadata
  static const Color textInverse = Color(0xFFFFFFFF); // High-contrast white for colored buttons

  // Mood colors (Warm, organic, editorial palette)
  static const Color moodHappy = Color(0xFFD4A359); // Honey amber
  static const Color moodCalm = Color(0xFFA4AA91); // Sage
  static const Color moodGrateful = Color(0xFF8BA58D); // Meadow green
  static const Color moodSad = Color(0xFF9EA3B0); // Dusky grey
  static const Color moodExcited = Color(0xFFD0826C); // Terracotta
  static const Color moodAnxious = Color(0xFFAC9BA8); // Lavender dust
  static const Color moodReflective = Color(0xFFB8A692); // Warm sand
}
