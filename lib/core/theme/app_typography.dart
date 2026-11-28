import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

abstract final class AppTypography {
  // Editorial Display & Headlines (Newsreader serif - warm, literary, calm)
  static TextStyle displayLarge = GoogleFonts.newsreader(
    fontSize: 32,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.5,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  static TextStyle displayMedium = GoogleFonts.newsreader(
    fontSize: 26,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.3,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  static TextStyle displaySmall = GoogleFonts.newsreader(
    fontSize: 22,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  // Section Headers & Titles (Plus Jakarta Sans - clean, understated, highly legible)
  static TextStyle titleLarge = GoogleFonts.plusJakartaSans(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  static TextStyle titleMedium = GoogleFonts.plusJakartaSans(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.4,
    color: AppColors.textPrimary,
  );

  static TextStyle titleSmall = GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
    color: AppColors.textPrimary,
  );

  // Body Text (Plus Jakarta Sans - generous line spacing, comfortable typing and reading)
  static TextStyle bodyLarge = GoogleFonts.plusJakartaSans(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.6,
    color: AppColors.textPrimary,
  );

  static TextStyle bodyMedium = GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.6,
    color: AppColors.textSecondary,
  );

  static TextStyle bodySmall = GoogleFonts.plusJakartaSans(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.1,
    height: 1.5,
    color: AppColors.textTertiary,
  );

  static TextStyle caption = bodySmall;

  // Diary Entry Paragraph Style (Long-form serif reading font)
  static TextStyle diaryText = GoogleFonts.newsreader(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.1,
    height: 1.7,
    color: AppColors.textPrimary,
  );

  // Archival & Monospace Identifiers (JetBrains Mono)
  static TextStyle monoLabel = GoogleFonts.jetBrainsMono(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
    color: AppColors.accent,
  );

  static TextStyle monoMeta = GoogleFonts.jetBrainsMono(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
    color: AppColors.textSecondary,
  );

  static TextStyle button = GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: AppColors.textInverse,
  );
}
