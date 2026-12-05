import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/features/configuracoes/data/gateways/arquivo_gateway_impl.dart';

void main() {
  test('salvar manda o texto em UTF-8 com o nome', () async {
    late (String, List<int>) oferecido;
    final g = ArquivoGatewayImpl(
      oferecer: (nome, bytes) async {
        oferecido = (nome, bytes);
        return true;
      },
    );
    expect(await g.salvar('b.json', '{"nome":"João"}'), isTrue);
    expect(oferecido.$1, 'b.json');
    expect(utf8.decode(oferecido.$2), '{"nome":"João"}');
  });

  test('abrir lê UTF-8 e aceita desistência', () async {
    ({String nome, List<int> bytes}) arquivo = (
      nome: 'b.json',
      bytes: utf8.encode('{"a":"ç"}'),
    );
    final g = ArquivoGatewayImpl(escolher: () async => arquivo);
    expect(await g.abrir(), (nome: 'b.json', conteudo: '{"a":"ç"}'));

    arquivo = (nome: 'foto.json', bytes: [0xff, 0xfe]);
    expect((await g.abrir())!.conteudo, isNotEmpty);

    final desistiu = ArquivoGatewayImpl(escolher: () async => null);
    expect(await desistiu.abrir(), isNull);
  });
}
