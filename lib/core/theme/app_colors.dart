import 'package:flutter/material.dart';

/// Official MeritNest color tokens.
abstract final class AppColors {
  // Core brand palette
  static const primary = Color(0xFF142B45);
  static const primaryLight = Color(0xFF23456B);
  static const primaryDark = Color(0xFF0C1B2D);
  static const secondary = Color(0xFF0D9488);
  static const secondaryLight = Color(0xFF2DD4BF);
  static const achievement = Color(0xFFF4B942);

  // Light theme neutrals
  static const lightBackground = Color(0xFFF6F8FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceVariant = Color(0xFFEEF2F6);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightTextPrimary = Color(0xFF0F172A);
  static const lightTextSecondary = Color(0xFF475569);

  // Dark theme neutrals
  static const darkBackground = Color(0xFF0B1420);
  static const darkSurface = Color(0xFF111D2D);
  static const darkSurfaceVariant = Color(0xFF19283C);
  static const darkBorder = Color(0xFF24344B);
  static const darkTextPrimary = Color(0xFFF1F5F9);
  static const darkTextSecondary = Color(0xFF94A3B8);

  // Semantic statuses
  static const success = Color(0xFF15803D);
  static const successBg = Color(0xFFDCFCE7);
  static const warning = Color(0xFFB45309);
  static const warningBg = Color(0xFFFEF3C7);
  static const danger = Color(0xFFB91C1C);
  static const dangerBg = Color(0xFFFEE2E2);
  static const info = Color(0xFF1D4ED8);

  // Performance tier colors
  static const gold = Color(0xFF9A6700);
  static const goldBg = Color(0xFFFEF3C7);
  static const silver = Color(0xFF475569);
  static const silverBg = Color(0xFFE2E8F0);
  static const bronze = Color(0xFF9A3412);
  static const bronzeBg = Color(0xFFFFEDD5);
  static const incomplete = Color(0xFF6B21A8);
  static const incompleteBg = Color(0xFFF3E8FF);
  static const unconfigured = Color(0xFF334155);
  static const unconfiguredBg = Color(0xFFF1F5F9);
}
