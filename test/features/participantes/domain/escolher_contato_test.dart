import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/participantes/domain/gateways/contatos_gateway.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/escolher_contato.dart';

import '../../../helpers/fakes.dart';

/// Gateway que quebra, como uma agenda que o Android não abriu.
final class _AgendaQuebrada implements ContatosGateway {
  @override
  Future<bool> temAcesso() => Future.error(StateError('sem plugin'));

  @override
  Future<ContatoDaAgenda?> escolher() => Future.error(StateError('x'));
}

void main() {
  ContatoDaAgenda contato(List<({String numero, bool celular})> t) =>
      (nome: '  Ana Lima ', telefones: t);

  test('prefere o primeiro celular válido e formata (RF-15)', () async {
    final gateway = ContatosGatewayFalso(
      contato: contato([
        (numero: '(11) 3333-4444', celular: false),
        (numero: '12345', celular: true),
        (numero: '+55 11 98765-4321', celular: true),
      ]),
    );
    final r = (await EscolherContato(gateway)()).valorOuNulo!;
    expect(r.nome, 'Ana Lima');
    expect(r.telefone, '(11) 98765-4321');
  });

  test('sem celular usa o fixo; sem válido, o número como está', () async {
    final fixo = ContatosGatewayFalso(
      contato: contato([(numero: '1133334444', celular: false)]),
    );
    expect(
      (await EscolherContato(fixo)()).valorOuNulo!.telefone,
      '(11) 3333-4444',
    );

    final ruim = ContatosGatewayFalso(
      contato: contato([(numero: '12345', celular: true)]),
    );
    expect((await EscolherContato(ruim)()).valorOuNulo!.telefone, '12345');

    final semTelefone = ContatosGatewayFalso(contato: contato([]));
    expect(
      (await EscolherContato(semTelefone)()).valorOuNulo!.telefone,
      isNull,
    );
  });

  test('desistir é Sucesso(null); negar vira ContatosNegado', () async {
    final r = await EscolherContato(ContatosGatewayFalso())();
    expect(r.falhaOuNula, isNull);
    expect(r.valorOuNulo, isNull);

    final negado = ContatosGatewayFalso(negar: true);
    expect(
      (await EscolherContato(negado)()).falhaOuNula,
      isA<ContatosNegado>(),
    );
  });

  test('erro da plataforma: sem acesso e erro inesperado', () async {
    final uc = EscolherContato(_AgendaQuebrada());
    expect(await uc.temAcesso(), isFalse);
    expect((await uc()).falhaOuNula, isA<ErroInesperado>());
  });
}
