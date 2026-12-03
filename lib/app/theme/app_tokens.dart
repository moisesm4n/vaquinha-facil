/// Espaçamentos da grade de 8 dp (Design 4.3).
abstract final class AppSpacing {
  /// Só entre ícone e texto.
  static const double xs = 4;

  /// Mínimo entre alvos de toque vizinhos.
  static const double sm = 8;

  /// Margem lateral, padding de cartão e espaço entre cartões.
  static const double md = 16;

  /// Padding horizontal de botão e de diálogo.
  static const double lg = 24;

  /// Separação entre blocos.
  static const double xl = 32;

  /// Separação grande, como no estado vazio.
  static const double xxl = 48;

  /// Padding horizontal do selo de situação.
  static const double chipHorizontal = 12;
}

/// Raios dos cantos (Design 4.3).
abstract final class AppRadius {
  /// Selos de situação.
  static const double chip = 8;

  /// Botões e campos.
  static const double control = 12;

  /// Cartões.
  static const double card = 16;

  /// Diálogos e topo da folha inferior.
  static const double sheet = 28;
}

/// Medidas fixas de componentes (Design 4.4 e 8.1).
abstract final class AppSizes {
  /// Lado mínimo de qualquer alvo de toque (RNF-02).
  static const double touch = 56;

  /// Ícone em botões.
  static const double icon = 24;

  /// Ícone dentro dos selos.
  static const double chipIcon = 20;

  /// Altura mínima do selo de situação.
  static const double chipMinHeight = 36;

  /// Altura da barra de progresso do cartão.
  static const double progress = 8;

  /// Ícone do estado vazio.
  static const double emptyIcon = 48;

  /// Espessura da borda de campo e de botão contornado.
  static const double borda = 1.5;

  /// Espessura da borda de campo com foco.
  static const double bordaFoco = 2.5;

  /// Espessura da borda de campo com erro.
  static const double bordaErro = 2;
}
