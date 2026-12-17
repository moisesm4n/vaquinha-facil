import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/texto_relatorio.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/compartilhar_relatorio.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/obter_historico_participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  late BancoFalso banco;
  // Semanas a partir de 02/11/2026; hoje (02/12) está no período 5 (30/11 a 06/12).
  setUp(() {
    banco = BancoFalso()
      ..semear(
        v: [
          // Sem valor: cada pagamento é de uma semana (RN-08).
          vaquinhaDeTeste(recorrencia: d(2026, 11, 2)),
        ],
        p: [
          participanteDeTeste(nome: 'Zélia'),
          participanteDeTeste(id: 'p2', nome: 'Álvaro', fone: '11912345678'),
          participanteDeTeste(id: 'p3', nome: 'Bruno', fone: '11912345679'),
          participanteDeTeste(
            id: 'p4',
            nome: 'Saiu',
            fone: '11912345670',
            saida: d(2026, 11, 20),
          ),
        ],
        g: [
          pagamentoDeTeste(numero: 5, data: d(2026, 12, 1)),
          pagamentoDeTeste(id: 'g2', participanteId: 'p2', numero: 4),
        ],
      );
  });
  tearDown(() => banco.fechar());

  ObservarRelatorioPeriodo observar() => ObservarRelatorioPeriodo(
    banco.vaquinhaRepo,
    banco.pagamentoRepo,
    relogio(),
  );

  test('situação: pago, pendente ou atrasado (RN-12)', () {
    final semana = Periodo(1, d(2026, 11, 2), d(2026, 11, 8));
    expect(
      situacaoNoPeriodo(semana, pagamentoDeTeste(), d(2026, 12, 1)),
      SituacaoPagamento.pago,
    );
    expect(
      situacaoNoPeriodo(semana, null, d(2026, 11, 8)),
      SituacaoPagamento.pendente,
    );
    expect(
      situacaoNoPeriodo(semana, null, d(2026, 11, 9)),
      SituacaoPagamento.atrasado,
    );
  });

  group('ObservarRelatorioPeriodo', () {
    test(
      'período atual: falta pagar primeiro, ordem sem acento (RF-28)',
      () async {
        final r = (await observar()('v1').first).valorOuNulo!;
        expect(r.periodo.numero, 5);
        expect(r.numeroAtual, 5);
        expect(r.faltam.map((l) => l.participante.nome), ['Álvaro', 'Bruno']);
        expect(r.pagaram.map((l) => l.participante.nome), ['Zélia']);
        expect(r.faltam.first.situacao, SituacaoPagamento.pendente);
        // Vai até 3 semanas depois da atual (RF-29).
        expect(r.numeroMaximo, 8);
        expect(r.podeAvancar, isTrue);
        expect(r.podeVoltar, isTrue);
        expect(r.encerrada, isFalse);
      },
    );

    test('resumo com valor por pessoa (RF-30, RN-21)', () async {
      banco.pagamentos.clear();
      banco.semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 2),
            valor: const Money(1000),
          ),
        ],
        g: [
          // Zélia quitou até a semana 5; Álvaro até a 4; Bruno, parte da 1.
          pagamentoDeTeste(numero: null, valor: const Money(5000)),
          pagamentoDeTeste(
            id: 'g2',
            participanteId: 'p2',
            numero: null,
            valor: const Money(4000),
          ),
          pagamentoDeTeste(
            id: 'g3',
            participanteId: 'p3',
            numero: null,
            valor: const Money(400),
          ),
        ],
      );
      final r = (await observar()('v1').first).valorOuNulo!;
      expect(r.resumo.pagos, 1);
      expect(r.resumo.faltam, 2);
      expect(r.resumo.total, 3);
      expect(r.resumo.arrecadado, const Money(1000));
      expect(r.resumo.pendente, const Money(2000));
      expect(r.pagaram.single.pagamento?.id, 'g1');
      expect(r.faltam.map((l) => l.falta), [
        const Money(1000),
        const Money(1000),
      ]);

      final semana1 = (await observar()('v1', numero: 1).first).valorOuNulo!;
      final bruno = semana1.faltam.singleWhere(
        (l) => l.participante.id == 'p3',
      );
      expect(bruno.falta, const Money(600));
      expect(semana1.resumo.arrecadado, const Money(2400));
    });

    test(
      'semana futura coberta pelo crédito já aparece paga (RF-29)',
      () async {
        banco.pagamentos.clear();
        banco.semear(
          v: [
            vaquinhaDeTeste(
              recorrencia: d(2026, 11, 2),
              valor: const Money(1000),
            ),
          ],
          g: [pagamentoDeTeste(numero: null, valor: const Money(7000))],
        );
        final r = (await observar()('v1', numero: 7).first).valorOuNulo!;
        expect(r.periodo.numero, 7);
        expect(r.comecaDepois, isTrue);
        expect(r.pagaram.map((l) => l.participante.nome), ['Zélia']);
        expect(r.cobraveis, isEmpty);
        final alem = (await observar()('v1', numero: 9).first).valorOuNulo!;
        expect(alem.periodo.numero, 5);
      },
    );

    test(
      'trocar 7 por 5 dias não some com quem entrou no domingo e pagou (RN-05)',
      () async {
        banco.semear(
          v: [banco.vaquinhas['v1']!.copyWith(diasPorSemana: 5)],
          p: [
            participanteDeTeste(
              id: 'p5',
              nome: 'Dora',
              entrada: d(2026, 11, 22),
            ),
          ],
          g: [
            pagamentoDeTeste(
              id: 'g5',
              participanteId: 'p5',
              numero: 3,
              valor: const Money(1000),
            ),
          ],
        );
        final r = (await observar()('v1', numero: 3).first).valorOuNulo!;
        expect(r.periodo.fim, d(2026, 11, 20));
        expect(r.pagaram.map((l) => l.participante.nome), ['Dora']);
        expect(r.resumo.arrecadado, const Money(1000));
      },
    );

    test(
      'período passado: atrasados, e quem saiu ainda aparece (RN-09)',
      () async {
        final r = (await observar()('v1', numero: 3).first).valorOuNulo!;
        expect(r.periodo, Periodo(3, d(2026, 11, 16), d(2026, 11, 22)));
        expect(r.faltam.map((l) => l.participante.nome), [
          'Álvaro',
          'Bruno',
          'Saiu',
          'Zélia',
        ]);
        expect(
          r.faltam.every((l) => l.situacao == SituacaoPagamento.atrasado),
          isTrue,
        );
        expect(r.podeAvancar, isTrue);
        // Quem saiu deve a semana, mas não é cobrado (RF-32, RF-33).
        expect(r.cobraveis.map((l) => l.participante.nome), [
          'Álvaro',
          'Bruno',
          'Zélia',
        ]);
      },
    );

    test('número inválido abre o atual (SDD 7.1)', () async {
      final r = (await observar()('v1', numero: 9).first).valorOuNulo!;
      expect(r.periodo.numero, 5);
    });

    test('reage a um pagamento novo', () async {
      final eventos = observar()('v1').map((r) => r.valorOuNulo!.resumo.pagos);
      final esperado = expectLater(eventos, emitsInOrder([1, 2]));
      await Future<void>.delayed(Duration.zero);
      banco.semear(
        g: [pagamentoDeTeste(id: 'g3', participanteId: 'p3', numero: 5)],
      );
      await esperado;
    });

    test('sem valor por pessoa, só "Arrecadado" com o valor pago', () async {
      banco
        ..semear(v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))])
        ..pagamentos['g1'] = Pagamento(
          id: 'g1',
          participanteId: 'p1',
          numeroPeriodo: 5,
          dataPagamento: d(2026, 12, 1),
          valor: const Money(700),
          registradoEm: DateTime.utc(2026, 12),
        );
      final r = (await observar()('v1').first).valorOuNulo!;
      expect(r.resumo.arrecadado, const Money(700));
      expect(r.resumo.pendente, isNull);

      banco.pagamentos.clear();
      final vazio = (await observar()('v1').first).valorOuNulo!;
      expect(vazio.resumo.arrecadado, isNull);
    });

    test('vaquinha apagada vira NaoEncontrado', () async {
      final r = await observar()('x').first;
      expect(r.falhaOuNula, isA<NaoEncontrado>());
    });
  });

  group('ObterHistoricoParticipante (RF-27)', () {
    ObterHistoricoParticipante obter() => ObterHistoricoParticipante(
      banco.vaquinhaRepo,
      banco.participanteRepo,
      banco.pagamentoRepo,
      relogio(),
    );

    test('do mais recente ao mais antigo, com situação e pagamento', () async {
      final h = (await obter()('p2')).valorOuNulo!;
      // Começa 3 semanas depois da atual (RF-27).
      expect(h.periodos.map((p) => p.periodo.numero), [8, 7, 6, 5, 4, 3, 2, 1]);
      expect(h.periodos[0].futuro, isTrue);
      expect(h.periodos[0].situacao, SituacaoPagamento.pendente);
      expect(h.atual?.periodo.numero, 5);
      expect(h.periodos[3].situacao, SituacaoPagamento.pendente);
      expect(h.periodos[4].situacao, SituacaoPagamento.pago);
      expect(h.periodos[4].pagamento!.id, 'g2');
      expect(h.periodos[5].situacao, SituacaoPagamento.atrasado);
      expect(h.saldo, isNull);
    });

    test('só os períodos em que participa (RN-09, RN-10)', () async {
      final saiu = (await obter()('p4')).valorOuNulo!;
      expect(saiu.periodos.map((p) => p.periodo.numero), [3, 2, 1]);
      banco.semear(
        p: [participanteDeTeste(id: 'p5', entrada: d(2026, 11, 25))],
      );
      final entrou = (await obter()('p5')).valorOuNulo!;
      expect(entrou.periodos.map((p) => p.periodo.numero), [8, 7, 6, 5, 4]);
    });

    test('com valor: saldo, o que falta e o crédito (RN-21)', () async {
      banco.pagamentos.clear();
      banco.semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 2),
            valor: const Money(1000),
          ),
        ],
        g: [pagamentoDeTeste(numero: null, valor: const Money(6500))],
      );
      final h = (await obter()('p1')).valorOuNulo!;
      expect(h.saldo, (
        pago: const Money(6500),
        credito: const Money(1500),
        emAberto: Money.zero,
      ));
      final porNumero = {for (final p in h.periodos) p.periodo.numero: p};
      expect(porNumero[6]!.situacao, SituacaoPagamento.pago);
      expect(porNumero[6]!.futuro, isTrue);
      expect(porNumero[7]!.falta, const Money(500));
      expect(porNumero[8]!.falta, const Money(1000));
    });

    test('participante ou vaquinha inexistente', () async {
      expect((await obter()('x')).falhaOuNula, isA<NaoEncontrado>());
      banco.semear(
        p: [participanteDeTeste(id: 'p9', vaquinhaId: 'sumiu')],
      );
      expect((await obter()('p9')).falhaOuNula, isA<NaoEncontrado>());
    });
  });

  group('texto compartilhado (RF-31)', () {
    test('semanal: semana, totais, quem falta e quem pagou', () async {
      final r = (await observar()('v1').first).valorOuNulo!;
      expect(
        textoDoRelatorio(r),
        'Oferta da igreja\n'
        'Semana de 30/11 a 06/12\n'
        '\n'
        '1 de 3 pagaram\n'
        '\n'
        'Falta pagar:\n'
        'Álvaro\n'
        'Bruno\n'
        '\n'
        'Já pagaram:\n'
        'Zélia (01/12)',
      );
    });

    test('período único com e sem data de fim; listas vazias somem', () async {
      banco.semear(
        v: [vaquinhaDeTeste(finalizacao: d(2026, 12, 24))],
        p: [participanteDeTeste(id: 'p4', saida: d(2025, 1, 1))],
      );
      banco.participantes.removeWhere((k, _) => k != 'p1');
      banco.pagamentos.clear();
      final comFim = (await observar()('v1').first).valorOuNulo!;
      expect(
        textoDoRelatorio(comFim),
        'Oferta da igreja\nAté 24/12/2026\n\n0 de 1 pagaram\n\nFalta pagar:\nZélia',
      );
      banco.semear(v: [vaquinhaDeTeste()]);
      final semFim = (await observar()('v1').first).valorOuNulo!;
      expect(
        textoDoRelatorio(semFim),
        startsWith('Oferta da igreja\n\n0 de 1'),
      );
    });

    test('CompartilharRelatorio manda o texto ao gateway', () async {
      final gateway = CompartilhamentoGatewayFalso();
      final compartilhar = CompartilharRelatorio(observar(), gateway);
      expect(await compartilhar('v1'), isA<Sucesso<void>>());
      expect(
        gateway.textos.single,
        startsWith('Oferta da igreja\nSemana de 30/11'),
      );
      expect((await compartilhar('x')).falhaOuNula, isA<NaoEncontrado>());
    });
  });

  group('ObservarVaquinhas (RF-05, RF-11)', () {
    ObservarVaquinhas observarTodas() =>
        ObservarVaquinhas(banco.vaquinhaRepo, banco.pagamentoRepo, relogio());

    test('separa ativas e encerradas com X de Y do período atual', () async {
      banco.semear(
        v: [
          vaquinhaDeTeste(id: 'v2', titulo: 'Água'),
          vaquinhaDeTeste(
            id: 'v3',
            titulo: 'Bolão',
            encerradaEm: d(2026, 11, 10),
          ),
          vaquinhaDeTeste(
            id: 'v4',
            titulo: 'Arraiá',
            finalizacao: d(2026, 11, 30),
          ),
          vaquinhaDeTeste(
            id: 'v5',
            titulo: 'Natal',
            recorrencia: d(2026, 12, 7),
          ),
        ],
      );
      final lista = (await observarTodas()().first).valorOuNulo!;
      // A Oferta tem pagamento registrado: foi usada por último (Design 5.2).
      expect(lista.ativas.map((r) => r.vaquinha.titulo), [
        'Oferta da igreja',
        'Água',
        'Natal',
      ]);
      expect(lista.ativas.first.ultimaAtividade, DateTime.utc(2026, 11, 2, 12));
      expect(lista.ativas[1].ultimaAtividade, DateTime.utc(2026, 11, 1, 12));
      expect(lista.encerradas.map((r) => r.vaquinha.titulo), [
        'Arraiá',
        'Bolão',
      ]);
      final oferta = lista.ativas.first;
      expect(oferta.pagos, 1);
      expect(oferta.participantes, 3);
      expect(oferta.faltam, 2);
      expect(oferta.periodo.numero, 5);
      expect(lista.ativas.last.comecaDepois, isTrue);
      expect(lista.ativas[1].participantes, 0);
    });

    test('atualiza quando uma vaquinha nova é criada', () async {
      final titulos = observarTodas()().map(
        (l) => l.valorOuNulo!.ativas.length,
      );
      final esperado = expectLater(titulos, emitsInOrder([1, 2]));
      await Future<void>.delayed(Duration.zero);
      await banco.vaquinhaRepo.salvar(vaquinhaDeTeste(id: 'v9'));
      await esperado;
    });

    test('com valor, pagou quem cobriu a semana atual (RN-21)', () async {
      banco.pagamentos.clear();
      banco.semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 2),
            valor: const Money(1000),
          ),
        ],
        g: [
          // Zélia cobriu as 5 semanas; Álvaro, só 4 e meia.
          pagamentoDeTeste(numero: null, valor: const Money(5000)),
          pagamentoDeTeste(
            id: 'g2',
            participanteId: 'p2',
            numero: null,
            valor: const Money(4500),
          ),
        ],
      );
      final pagos = observarTodas()().map(
        (l) => l.valorOuNulo!.ativas.single.pagos,
      );
      // Cada pagamento novo refaz a conta (ouve os totais de novo).
      final esperado = expectLater(pagos, emitsInOrder([1, 2, 3]));
      await Future<void>.delayed(Duration.zero);
      await banco.pagamentoRepo.inserir(
        pagamentoDeTeste(
          id: 'g3',
          participanteId: 'p2',
          numero: null,
          valor: const Money(500),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      // Marca de antes do valor vale o devido da semana dela (RN-20).
      await banco.pagamentoRepo.inserir(
        pagamentoDeTeste(id: 'g4', participanteId: 'p3'),
      );
      await banco.pagamentoRepo.inserir(
        pagamentoDeTeste(
          id: 'g5',
          participanteId: 'p3',
          numero: null,
          valor: const Money(4000),
        ),
      );
      await esperado;
    });
  });
}
