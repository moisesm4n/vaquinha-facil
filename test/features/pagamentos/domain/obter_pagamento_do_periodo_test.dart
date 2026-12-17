import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/obter_pagamento_do_periodo.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  late BancoFalso banco;
  setUp(() => banco = BancoFalso());
  tearDown(() => banco.fechar());

  ObterPagamentoDoPeriodo obter() => ObterPagamentoDoPeriodo(
    banco.vaquinhaRepo,
    banco.participanteRepo,
    banco.pagamentoRepo,
    relogio(),
  );

  test('traz pessoa, período, hoje e o pagamento do período (RN-08)', () async {
    banco.semear(
      v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
      p: [participanteDeTeste()],
      g: [pagamentoDeTeste(numero: 2)],
    );
    final semPagamento = (await obter()('p1', numero: 1)).valorOuNulo!;
    expect(semPagamento.participante.nome, 'Maria Souza');
    expect(semPagamento.periodo!.inicio, d(2026, 11, 2));
    expect(semPagamento.pagamento, isNull);
    expect(semPagamento.hoje, hojeDosTestes);

    final comPagamento = (await obter()('p1', numero: 2)).valorOuNulo!;
    expect(comPagamento.pagamento?.id, 'g1');
    expect(comPagamento.sugestao, isNull);
  });

  test('com valor, sugere o que falta até a semana tocada (RN-21)', () async {
    banco.semear(
      v: [
        vaquinhaDeTeste(recorrencia: d(2026, 11, 2), valor: const Money(1000)),
      ],
      p: [participanteDeTeste()],
      g: [pagamentoDeTeste(numero: null, valor: const Money(1500))],
    );
    final r = (await obter()('p1', numero: 3)).valorOuNulo!;
    expect(r.pagamento, isNull);
    expect(r.sugestao, const Money(1500));
    expect(r.atrasadas.map((p) => p.numero), [2]);

    final sem = (await obter()('p1')).valorOuNulo!;
    expect(sem.periodo, isNull);
    expect(sem.sugestao, const Money(3500));

    final edicao = (await obter()('p1', pagamentoId: 'g1')).valorOuNulo!;
    expect(edicao.pagamento?.valor, const Money(1500));
    expect(edicao.sugestao, isNull);
  });

  test('pessoa ou vaquinha que não existe dá NaoEncontrado', () async {
    expect((await obter()('x', numero: 1)).falhaOuNula, isA<NaoEncontrado>());
    banco.semear(p: [participanteDeTeste()]);
    expect((await obter()('p1', numero: 1)).falhaOuNula, isA<NaoEncontrado>());
  });
}
