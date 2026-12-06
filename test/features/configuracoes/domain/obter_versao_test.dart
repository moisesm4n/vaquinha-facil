import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/configuracoes/data/gateways/versao_gateway_impl.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/obter_versao.dart';

void main() {
  test('devolve a versão da plataforma', () async {
    final uc = ObterVersao(VersaoGatewayImpl(ler: () async => '1.2.3'));
    expect((await uc()).valorOuNulo, '1.2.3');
  });

  test('falha da plataforma vira erro inesperado', () async {
    final uc = ObterVersao(
      VersaoGatewayImpl(ler: () => Future.error(StateError('sem plugin'))),
    );
    expect((await uc()).falhaOuNula, isA<ErroInesperado>());
  });
}
