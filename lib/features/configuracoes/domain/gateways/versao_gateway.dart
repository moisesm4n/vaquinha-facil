/// Versão instalada do app, lida da plataforma (Design 5.10).
abstract interface class VersaoGateway {
  /// Versão para mostrar, como `1.0.0`.
  Future<String> versao();
}
