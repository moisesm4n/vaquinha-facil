import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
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
    final semPagamento = (await obter()('p1', 1)).valorOuNulo!;
    expect(semPagamento.participante.nome, 'Maria Souza');
    expect(semPagamento.periodo.inicio, d(2026, 11, 2));
    expect(semPagamento.pagamento, isNull);
    expect(semPagamento.hoje, hojeDosTestes);

    final comPagamento = (await obter()('p1', 2)).valorOuNulo!;
    expect(comPagamento.pagamento?.id, 'g1');
  });

  test('pessoa ou vaquinha que não existe dá NaoEncontrado', () async {
    expect((await obter()('x', 1)).falhaOuNula, isA<NaoEncontrado>());
    banco.semear(p: [participanteDeTeste()]);
    expect((await obter()('p1', 1)).falhaOuNula, isA<NaoEncontrado>());
  });
}
