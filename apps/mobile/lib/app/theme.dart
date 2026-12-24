import 'package:flutter/material.dart';

/// Colour tokens from the owner's chosen kit (spec 009 Assumptions).
abstract final class AppColors {
  /// Darker green for green text and icons on white (about 5.3:1).
  static const brandText = Color(0xFF237A47);
  static const text = Color(0xFF181725);
  // Kit #7C7C7C is 4.2:1 on white; darkened to pass AA for body text.
  static const secondaryText = Color(0xFF6B6B6B);

  /// Money in and money out, AA on white.
  static const income = Color(0xFF237A47);
  static const spending = Color(0xFFC0392B);

  /// Pastel category tints (fill at low opacity, border at full).
  static const tints = <Color>[
    Color(0xFF53B175),
    Color(0xFFF8A44C),
    Color(0xFFF7A593),
    Color(0xFFD3B0E0),
    Color(0xFFFDE598),
    Color(0xFFB7DFF5),
  ];
}

abstract final class AppRadii {
  static const double card = 20;
}
