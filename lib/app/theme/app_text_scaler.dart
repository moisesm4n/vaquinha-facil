import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Combina o tamanho de texto do app com a escala do sistema (SDD 7.3).
///
/// `scale(f) = min(sistema.scale(f * fatorApp), f * 2.6)`, sem mínimo: o fator
/// entra antes da escala do Android (não linear no 14+) (RF-36, RNF-04).
@immutable
class AppTextScaler extends TextScaler {
  /// Envolve [sistema] aplicando [fatorApp].
  const new({required this.sistema, required this.fatorApp});

  /// Maior ampliação permitida sobre o tamanho base.
  static const double limite = 2.6;

  /// Escala de texto vinda do Android.
  final TextScaler sistema;

  /// Fator escolhido em Ajustes (1,0, 1,15 ou 1,3).
  final double fatorApp;

  @override
  double scale(double fontSize) {
    return math.min(sistema.scale(fontSize * fatorApp), fontSize * limite);
  }

  @override
  @Deprecated('Use scale(). Mantido só para cumprir a interface.')
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) {
    return other is AppTextScaler &&
        other.sistema == sistema &&
        other.fatorApp == fatorApp;
  }

  @override
  int get hashCode => Object.hash(sistema, fatorApp);
}
