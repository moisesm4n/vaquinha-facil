/// Tamanho do texto escolhido em Ajustes (RF-36).
///
/// O [fator] multiplica o tamanho base antes da escala do sistema.
enum TamanhoTexto {
  /// Texto no tamanho base.
  normal(1),

  /// Texto 15% maior.
  grande(1.15),

  /// Texto 30% maior.
  muitoGrande(1.3);

  new(this.fator);

  /// Multiplicador aplicado ao tamanho base.
  final double fator;
}
