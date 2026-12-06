import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/versao_gateway.dart';

/// Lê a versão do app para "Sobre o app" (Design 5.10).
final class ObterVersao {
  /// Cria o caso de uso.
  const new(this._gateway);

  final VersaoGateway _gateway;

  /// Versão instalada, como `1.0.0`.
  Future<Result<String>> call() =>
      protegido(() async => Sucesso(await _gateway.versao()));
}
