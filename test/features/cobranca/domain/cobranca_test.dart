import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/cobranca/domain/entities/mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/montar_fila_cobranca.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  final semana = Periodo(5, d(2026, 11, 30), d(2026, 12, 6));
  final maria = participanteDeTeste();

  group('MensagemCobranca (RN-16)', () {
    test('semanal completa', () {
      final v = vaquinhaDeTeste(recorrencia: d(2026, 11, 2)).copyWith(
        valorContribuicao: () => const Money(1000),
        chavePix: () => 'pix@igreja.org',
      );
      expect(
        MensagemCobranca.gerar(
          vaquinha: v,
          participante: maria,
          periodo: semana,
        ),
        'Olá, Maria Souza!\n'
        'Passando para lembrar da Oferta da igreja da semana de 30/11 a 06/12.\n'
        'Valor: R\$ 10,00.\n'
        'Pix: pix@igreja.org.\n'
        'Obrigado!',
      );
    });

    test('semanal sem valor nem Pix omite essas linhas', () {
      final v = vaquinhaDeTeste(recorrencia: d(2026, 11, 2));
      expect(
        MensagemCobranca.gerar(
          vaquinha: v,
          participante: maria,
          periodo: semana,
        ),
        'Olá, Maria Souza!\n'
        'Passando para lembrar da Oferta da igreja da semana de 30/11 a 06/12.\n'
        'Obrigado!',
      );
    });

    test('período único com prazo e sem prazo', () {
      final comFim = vaquinhaDeTeste(finalizacao: d(2026, 12, 24));
      final unico = Periodo(1, d(2026, 11, 1), d(2026, 12, 24));
      expect(
        MensagemCobranca.gerar(
          vaquinha: comFim,
          participante: maria,
          periodo: unico,
        ),
        'Olá, Maria Souza!\n'
        'Passando para lembrar da Oferta da igreja.\n'
        'Prazo: até 24/12/2026.\n'
        'Obrigado!',
      );
      final semFim = vaquinhaDeTeste();
      expect(
        MensagemCobranca.gerar(
          vaquinha: semFim,
          participante: maria,
          periodo: Periodo(1, d(2026, 11, 1), null),
        ),
        'Olá, Maria Souza!\n'
        'Passando para lembrar da Oferta da igreja.\n'
        'Obrigado!',
      );
    });

    test('modelo próprio aceita {início} com acento (RF-34)', () {
      final v = vaquinhaDeTeste(recorrencia: d(2026, 11, 2)).copyWith(
        modeloMensagem: () => 'Oi {nome}\nde {início} a {fim}\nPix {chave}',
      );
      expect(MensagemCobranca.modeloDe(v), contains('{início}'));
      expect(
        MensagemCobranca.gerar(
          vaquinha: v,
          participante: maria,
          periodo: semana,
        ),
        'Oi Maria Souza\nde 30/11 a 06/12',
      );
    });
  });

  group('casos de uso', () {
    late BancoFalso banco;
    setUp(() {
      banco = BancoFalso()
        ..semear(
          v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
          p: [
            maria,
            participanteDeTeste(id: 'p2', nome: 'Ana', fone: '11912345678'),
          ],
          g: [pagamentoDeTeste(numero: 5)],
        );
    });
    tearDown(() => banco.fechar());

    GerarMensagemCobranca gerar() => GerarMensagemCobranca(
      banco.vaquinhaRepo,
      banco.participanteRepo,
      relogio(),
    );

    test('GerarMensagemCobranca usa o período pedido ou o atual', () async {
      final atual = (await gerar()('p1')).valorOuNulo!;
      expect(atual.texto, contains('30/11 a 06/12'));
      expect(atual.participante.id, 'p1');
      final passada = (await gerar()('p1', numero: 2)).valorOuNulo!;
      expect(passada.texto, contains('09/11 a 15/11'));
      expect((await gerar()('x')).falhaOuNula, isA<NaoEncontrado>());
      banco.semear(
        p: [participanteDeTeste(id: 'p9', vaquinhaId: 'sumiu')],
      );
      expect((await gerar()('p9')).falhaOuNula, isA<NaoEncontrado>());
    });

    test(
      'CobrarParticipante envia ao telefone e diz o canal (RF-32)',
      () async {
        final gateway = CobrancaGatewayFalso(
          canal: CanalCobranca.compartilhamento,
        );
        final cobrar = CobrarParticipante(gerar(), gateway);
        final r = await cobrar('p2');
        expect(r.valorOuNulo, CanalCobranca.compartilhamento);
        expect(gateway.enviados.single.$1.e164, '+5511912345678');
        expect(gateway.enviados.single.$2, startsWith('Olá, Ana!'));
        expect((await cobrar('x')).falhaOuNula, isA<NaoEncontrado>());
      },
    );

    test('MontarFilaCobranca lista quem falta, em ordem (RF-33)', () async {
      final fila = MontarFilaCobranca(
        ObservarRelatorioPeriodo(
          banco.vaquinhaRepo,
          banco.pagamentoRepo,
          relogio(),
        ),
      );
      final atual = (await fila('v1')).valorOuNulo!;
      expect(atual.map((p) => p.nome), ['Ana']);
      final antiga = (await fila('v1', numero: 1)).valorOuNulo!;
      expect(antiga.map((p) => p.nome), ['Ana', 'Maria Souza']);
      expect((await fila('x')).falhaOuNula, isA<NaoEncontrado>());
    });
  });
}
