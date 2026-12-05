import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/features/participantes/data/gateways/contatos_gateway_impl.dart';
import 'package:vaquinha_facil/features/participantes/domain/gateways/contatos_gateway.dart';

void main() {
  const ana = (nome: 'Ana', telefones: <({String numero, bool celular})>[]);

  test('pede a permissão antes de abrir o seletor', () async {
    final ordem = <String>[];
    final g = ContatosGatewayImpl(
      tem: () async => false,
      pedir: () async {
        ordem.add('pedir');
        return true;
      },
      abrir: () async {
        ordem.add('abrir');
        return ana;
      },
    );
    expect(await g.temAcesso(), isFalse);
    expect(await g.escolher(), ana);
    expect(ordem, ['pedir', 'abrir']);
  });

  test('permissão negada não abre o seletor', () async {
    var abriu = false;
    final g = ContatosGatewayImpl(
      pedir: () async => false,
      abrir: () async {
        abriu = true;
        return ana;
      },
    );
    expect(g.escolher, throwsA(isA<AcessoContatosNegado>()));
    expect(abriu, isFalse);
  });
}
