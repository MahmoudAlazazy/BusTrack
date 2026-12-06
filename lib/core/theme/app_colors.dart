import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFFFF6500);
  static const peach = Color(0xFFFFE1CD);
  static const background = Color(0xFFFFF9F5);
  static const map = Color(0xFFDCEACF);

  // Semantic surfaces used by screens that need to stay in sync with the
  // selected Material theme. Keep these here instead of scattering raw
  // colours through individual pages.
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightText = Color(0xFF2B211C);
  static const lightMutedText = Color(0xFF6C625D);
  static const lightBorder = Color(0xFFE7E2DE);
  // Dark palette: black-to-charcoal surfaces. Orange remains an accent only.
  static const darkBackground = Color(0xFF080808);
  static const darkSurface = Color(0xFF171717);
  static const darkSurfaceElevated = Color(0xFF242424);
  static const darkText = Color(0xFFF5F5F5);
  static const darkMutedText = Color(0xFFB8B8B8);
  static const darkBorder = Color(0xFF383838);
}
