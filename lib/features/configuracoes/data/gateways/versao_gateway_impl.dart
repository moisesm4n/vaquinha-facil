import 'package:package_info_plus/package_info_plus.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/versao_gateway.dart';

/// Versão pelo `package_info_plus` (SDD 3).
final class VersaoGatewayImpl implements VersaoGateway {
  /// Cria o gateway; o parâmetro troca a plataforma nos testes.
  const new({this._ler = _lerPadrao});

  final Future<String> Function() _ler;

  @override
  Future<String> versao() => _ler();
}

Future<String> _lerPadrao() async => (await PackageInfo.fromPlatform()).version;
