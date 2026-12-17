import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/formulario_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/editar_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/registrar_pagamento.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

List<String> codigos(Result<Object?> r) =>
    (r.falhaOuNula! as Validacao).erros.map((e) => e.codigo).toList();

void main() {
  late BancoFalso banco;
  // Semanas a partir de 02/11/2026; hoje (02/12) está no período 5.
  setUp(() {
    banco = BancoFalso()
      ..semear(
        v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
        p: [participanteDeTeste()],
      );
  });
  tearDown(() => banco.fechar());

  RegistrarPagamento registrar() => RegistrarPagamento(
    banco.vaquinhaRepo,
    banco.participanteRepo,
    banco.pagamentoRepo,
    relogio(),
    IdsSequenciais(),
  );

  group('RegistrarPagamento', () {
    test('grava o pagamento do período atual com hoje (RF-21)', () async {
      final r = await registrar()(
        'p1',
        5,
        FormularioPagamento(
          dataPagamento: hojeDosTestes,
          valor: const Money(1000),
          forma: FormaPagamento.pix,
          observacao: '  ',
        ),
      );
      final g = r.valorOuNulo!;
      expect(g.numeroPeriodo, 5);
      expect(g.observacao, isNull);
      expect(g.forma, FormaPagamento.pix);
      expect(banco.pagamentos['id-1'], g);
    });

    test('período anterior com a data real do pagamento (RF-23)', () async {
      final r = await registrar()(
        'p1',
        1,
        FormularioPagamento(dataPagamento: d(2026, 11, 30)),
      );
      expect(r.valorOuNulo!.dataPagamento, d(2026, 11, 30));
    });

    test('data futura, valor zero e observação longa (RN-11, RF-26)', () async {
      final r = await registrar()(
        'p1',
        5,
        FormularioPagamento(
          dataPagamento: d(2026, 12, 3),
          valor: Money.zero,
          observacao: 'x' * 141,
        ),
      );
      expect(codigos(r), [
        FormularioPagamento.dataFutura,
        FormularioPagamento.naoPositivo,
        FormularioPagamento.longa,
      ]);
      expect(banco.pagamentos, isEmpty);
    });

    test('período antes do 1 ou além de 3 semanas da atual (RF-29)', () async {
      for (final n in [0, 9]) {
        final r = await registrar()(
          'p1',
          n,
          FormularioPagamento(dataPagamento: hojeDosTestes),
        );
        expect(codigos(r), [FormularioPagamento.periodoFuturo], reason: '$n');
      }
    });

    test('adianta até 3 semanas depois da atual (RF-29)', () async {
      final r = await registrar()(
        'p1',
        8,
        FormularioPagamento(dataPagamento: hojeDosTestes),
      );
      expect(r.valorOuNulo?.numeroPeriodo, 8);
    });

    test('com valor: sem período, e o valor é obrigatório (RN-21)', () async {
      banco.semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 2),
            valor: const Money(1000),
          ),
        ],
      );
      final semValor = await registrar()(
        'p1',
        5,
        FormularioPagamento(dataPagamento: hojeDosTestes),
      );
      expect(codigos(semValor), [FormularioPagamento.valorObrigatorio]);
      final mesmo = registrar();
      for (final numero in [5, null]) {
        final r = await mesmo(
          'p1',
          numero,
          FormularioPagamento(
            dataPagamento: hojeDosTestes,
            valor: const Money(2500),
          ),
        );
        expect(r.valorOuNulo?.numeroPeriodo, isNull);
      }
      // Dois pagamentos de saldo convivem: não há PagamentoJaExiste.
      expect(banco.pagamentos, hasLength(2));
    });

    test('quem não participa do período (RN-10)', () async {
      banco.semear(
        p: [participanteDeTeste(id: 'p2', entrada: d(2026, 11, 20))],
      );
      final r = await registrar()(
        'p2',
        2,
        FormularioPagamento(dataPagamento: hojeDosTestes),
      );
      expect(codigos(r), [FormularioPagamento.foraDoPeriodo]);
    });

    test('segundo pagamento do período devolve o existente (RN-08)', () async {
      banco.semear(g: [pagamentoDeTeste(numero: 5)]);
      final r = await registrar()(
        'p1',
        5,
        FormularioPagamento(dataPagamento: hojeDosTestes),
      );
      expect((r.falhaOuNula! as PagamentoJaExiste).pagamentoId, 'g1');
    });

    test('pagamento antecipado no período 1 antes do início (RN-04)', () async {
      banco.semear(
        v: [vaquinhaDeTeste(id: 'v2', recorrencia: d(2026, 12, 7))],
        p: [participanteDeTeste(id: 'p2', vaquinhaId: 'v2')],
      );
      final r = await registrar()(
        'p2',
        1,
        FormularioPagamento(dataPagamento: hojeDosTestes),
      );
      expect(r, isA<Sucesso<Object?>>());
    });

    test(
      'vaquinha encerrada aceita pagamento de período existente (RN-14)',
      () async {
        banco.semear(
          v: [
            vaquinhaDeTeste(
              recorrencia: d(2026, 11, 2),
              encerradaEm: d(2026, 11, 20),
            ),
          ],
        );
        final ok = await registrar()(
          'p1',
          3,
          FormularioPagamento(dataPagamento: hojeDosTestes),
        );
        expect(ok, isA<Sucesso<Object?>>());
        final depois = await registrar()(
          'p1',
          4,
          FormularioPagamento(dataPagamento: hojeDosTestes),
        );
        expect(codigos(depois), [FormularioPagamento.periodoFuturo]);
      },
    );

    test('participante ou vaquinha inexistente', () async {
      final f = FormularioPagamento(dataPagamento: hojeDosTestes);
      expect((await registrar()('x', 1, f)).falhaOuNula, isA<NaoEncontrado>());
      banco.semear(
        p: [participanteDeTeste(id: 'p3', vaquinhaId: 'sumiu')],
      );
      expect((await registrar()('p3', 1, f)).falhaOuNula, isA<NaoEncontrado>());
    });
  });

  group('EditarPagamento', () {
    EditarPagamento editar() => EditarPagamento(banco.pagamentoRepo, relogio());

    test('troca data, valor e forma sem mudar o período (RF-22)', () async {
      banco.semear(g: [pagamentoDeTeste(numero: 3)]);
      final g = (await editar()(
        'g1',
        FormularioPagamento(
          dataPagamento: d(2026, 11, 18),
          valor: const Money(500),
          forma: FormaPagamento.dinheiro,
          observacao: ' pagou em mãos ',
        ),
      )).valorOuNulo!;
      expect(g.numeroPeriodo, 3);
      expect(g.dataPagamento, d(2026, 11, 18));
      expect(g.observacao, 'pagou em mãos');
      expect(g.registradoEm, pagamentoDeTeste().registradoEm);
      expect(banco.pagamentos['g1'], g);
    });

    test('data futura e pagamento inexistente', () async {
      banco.semear(g: [pagamentoDeTeste()]);
      final r = await editar()(
        'g1',
        FormularioPagamento(dataPagamento: d(2027, 1, 1)),
      );
      expect(codigos(r), [FormularioPagamento.dataFutura]);
      final x = await editar()(
        'x',
        FormularioPagamento(dataPagamento: hojeDosTestes),
      );
      expect(x.falhaOuNula, isA<NaoEncontrado>());
    });

    test('pagamento de saldo não fica sem valor (RN-21)', () async {
      banco.semear(
        g: [pagamentoDeTeste(numero: null, valor: const Money(2500))],
      );
      final r = await editar()(
        'g1',
        FormularioPagamento(dataPagamento: hojeDosTestes),
      );
      expect(codigos(r), [FormularioPagamento.valorObrigatorio]);
      expect(banco.pagamentos['g1']!.valor, const Money(2500));
    });
  });

  group('DesfazerPagamento', () {
    test('apaga o registro (RF-24)', () async {
      banco.semear(g: [pagamentoDeTeste()]);
      final desfazer = DesfazerPagamento(banco.pagamentoRepo);
      expect(await desfazer('g1'), isA<Sucesso<void>>());
      expect(banco.pagamentos, isEmpty);
      expect((await desfazer('g1')).falhaOuNula, isA<NaoEncontrado>());
    });
  });
}
