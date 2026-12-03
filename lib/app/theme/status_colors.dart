import 'package:material_ui/material_ui.dart';

/// Cores de situação de pagamento, fora do [ColorScheme] (Design 4.1).
///
/// Sempre usadas junto com ícone e palavra, nunca sozinhas (RNF-06).
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  /// Cria as cores de situação.
  const new({
    required this.pago,
    required this.pagoContainer,
    required this.onPagoContainer,
    required this.pendente,
    required this.pendenteContainer,
    required this.onPendenteContainer,
    required this.atrasado,
    required this.atrasadoContainer,
    required this.onAtrasadoContainer,
    required this.encerradaContainer,
    required this.onEncerradaContainer,
  });

  /// Cores do tema claro.
  static const light = StatusColors(
    pago: Color(0xFF1B6B32),
    pagoContainer: Color(0xFFD7F2DD),
    onPagoContainer: Color(0xFF0F4A22),
    pendente: Color(0xFF8A4B00),
    pendenteContainer: Color(0xFFFFEDCC),
    onPendenteContainer: Color(0xFF5C3200),
    atrasado: Color(0xFFB3261E),
    atrasadoContainer: Color(0xFFFCE3E0),
    onAtrasadoContainer: Color(0xFF7A1712),
    encerradaContainer: Color(0xFFE3E2E6),
    onEncerradaContainer: Color(0xFF1B1C1F),
  );

  /// Cores do tema escuro.
  static const dark = StatusColors(
    pago: Color(0xFF8CD9A0),
    pagoContainer: Color(0xFF0F3D1C),
    onPagoContainer: Color(0xFFB6F0C3),
    pendente: Color(0xFFFFB95C),
    pendenteContainer: Color(0xFF4A2A00),
    onPendenteContainer: Color(0xFFFFDDB0),
    atrasado: Color(0xFFFFB4AB),
    atrasadoContainer: Color(0xFF5C1410),
    onAtrasadoContainer: Color(0xFFFFDAD5),
    encerradaContainer: Color(0xFF303034),
    onEncerradaContainer: Color(0xFFE3E2E6),
  );

  /// Ícone e texto "Pago".
  final Color pago;

  /// Fundo do selo "Pago".
  final Color pagoContainer;

  /// Texto e ícone do selo "Pago".
  final Color onPagoContainer;

  /// Ícone "Pendente".
  final Color pendente;

  /// Fundo do selo "Pendente".
  final Color pendenteContainer;

  /// Texto e ícone do selo "Pendente".
  final Color onPendenteContainer;

  /// Ícone e texto "Atrasado".
  final Color atrasado;

  /// Fundo do selo "Atrasado".
  final Color atrasadoContainer;

  /// Texto e ícone do selo "Atrasado".
  final Color onAtrasadoContainer;

  /// Fundo do selo neutro "Encerrada".
  final Color encerradaContainer;

  /// Texto e ícone do selo "Encerrada".
  final Color onEncerradaContainer;

  @override
  StatusColors copyWith({
    Color? pago,
    Color? pagoContainer,
    Color? onPagoContainer,
    Color? pendente,
    Color? pendenteContainer,
    Color? onPendenteContainer,
    Color? atrasado,
    Color? atrasadoContainer,
    Color? onAtrasadoContainer,
    Color? encerradaContainer,
    Color? onEncerradaContainer,
  }) {
    return StatusColors(
      pago: pago ?? this.pago,
      pagoContainer: pagoContainer ?? this.pagoContainer,
      onPagoContainer: onPagoContainer ?? this.onPagoContainer,
      pendente: pendente ?? this.pendente,
      pendenteContainer: pendenteContainer ?? this.pendenteContainer,
      onPendenteContainer: onPendenteContainer ?? this.onPendenteContainer,
      atrasado: atrasado ?? this.atrasado,
      atrasadoContainer: atrasadoContainer ?? this.atrasadoContainer,
      onAtrasadoContainer: onAtrasadoContainer ?? this.onAtrasadoContainer,
      encerradaContainer: encerradaContainer ?? this.encerradaContainer,
      onEncerradaContainer: onEncerradaContainer ?? this.onEncerradaContainer,
    );
  }

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return StatusColors(
      pago: mix(pago, other.pago),
      pagoContainer: mix(pagoContainer, other.pagoContainer),
      onPagoContainer: mix(onPagoContainer, other.onPagoContainer),
      pendente: mix(pendente, other.pendente),
      pendenteContainer: mix(pendenteContainer, other.pendenteContainer),
      onPendenteContainer: mix(onPendenteContainer, other.onPendenteContainer),
      atrasado: mix(atrasado, other.atrasado),
      atrasadoContainer: mix(atrasadoContainer, other.atrasadoContainer),
      onAtrasadoContainer: mix(onAtrasadoContainer, other.onAtrasadoContainer),
      encerradaContainer: mix(encerradaContainer, other.encerradaContainer),
      onEncerradaContainer: mix(
        onEncerradaContainer,
        other.onEncerradaContainer,
      ),
    );
  }
}

/// Atalho para ler as [StatusColors] do tema atual.
extension StatusColorsContext on BuildContext {
  /// Cores de situação do tema atual.
  StatusColors get statusColors => Theme.of(this).extension<StatusColors>()!;
}
