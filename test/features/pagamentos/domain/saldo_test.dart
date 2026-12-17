import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Saldo com valor: quita a semana mais antiga, sobra vira crédito (RN-21).
void main() {
  // Semanas desde 02/11/2026; hoje (02/12) está na 5ª (30/11 a 06/12).
  final semanal = vaquinhaDeTeste(
    recorrencia: d(2026, 11, 2),
    valor: const Money(2500),
  );
  final maria = participanteDeTeste();

  SaldoParticipante saldo(
    List<Money> valores, {
    int ate = 8,
    TabelaDevidos? devidos,
  }) => SaldoParticipante.calcular(
    devidos: devidos ?? TabelaDevidos(semanal, [maria]),
    participante: maria,
    pagamentos: [
      for (final (i, v) in valores.indexed)
        pagamentoDeTeste(
          id: 'g$i',
          numero: null,
          valor: v,
          data: d(2026, 11, 2 + i),
        ),
    ],
    hoje: hojeDosTestes,
    ate: ate,
  );

  test('sem pagamento, deve as 5 semanas já começadas', () {
    final s = saldo(const []);
    expect(s.semanas, hasLength(8));
    expect(s.devidoAteHoje, const Money(12500));
    expect(s.emAberto, const Money(12500));
    expect(s.credito, Money.zero);
  });

  test('o dinheiro quita a semana mais antiga primeiro', () {
    final s = saldo(const [Money(3000)]);
    expect(s.semana(1)!.paga, isTrue);
    expect(s.semana(2)!.parcial, isTrue);
    expect(s.semana(2)!.falta, const Money(2000));
    expect(s.semana(3)!.coberto, Money.zero);
    expect(s.emAberto, const Money(9500));
  });

  test('pagar o mês deixa crédito para as semanas seguintes', () {
    final s = saldo(const [Money(15000)]);
    expect(s.emAberto, Money.zero);
    expect(s.credito, const Money(2500));
    expect(s.semana(6)!.paga, isTrue);
    expect(s.semana(7)!.coberto, Money.zero);
    expect(s.faltaAte(8), const Money(5000));
  });

  test('a semana quitada aponta o pagamento que a completou', () {
    final s = saldo(const [Money(1000), Money(1500), Money(2500)]);
    expect(s.semana(1)!.quitadaPor!.id, 'g1');
    expect(s.semana(2)!.quitadaPor!.id, 'g2');
    expect(s.abertosAntesDe(5).map((p) => p.numero), [3, 4]);
  });

  test('pagamento sem valor anotado vale o devido do período dele', () {
    final s = SaldoParticipante.calcular(
      devidos: TabelaDevidos(semanal, [maria]),
      participante: maria,
      pagamentos: [pagamentoDeTeste(numero: 2)],
      hoje: hojeDosTestes,
      ate: 5,
    );
    expect(s.totalPago, const Money(2500));
    expect(s.semana(2)!.paga, isTrue);
    expect(s.semana(1)!.paga, isFalse);
  });

  test('só deve as semanas em que participa (RN-09, RN-10)', () {
    final joao = participanteDeTeste(
      id: 'p2',
      entrada: d(2026, 11, 20),
      saida: d(2026, 11, 25),
    );
    final s = SaldoParticipante.calcular(
      devidos: TabelaDevidos(semanal, [maria, joao]),
      participante: joao,
      pagamentos: const [],
      hoje: hojeDosTestes,
      ate: 8,
    );
    expect(s.semanas.map((x) => x.periodo.numero), [3, 4]);
    expect(s.emAberto, const Money(5000));
  });

  group('total a dividir (RN-22)', () {
    final total = vaquinhaDeTeste(
      recorrencia: d(2026, 11, 2),
      total: const Money(10000),
    );

    test('divide entre quem participa de cada semana', () {
      final joao = participanteDeTeste(id: 'p2', entrada: d(2026, 11, 16));
      final t = TabelaDevidos(total, [maria, joao]);
      final c = t.calendario;
      expect(t.devido(maria, c.periodo(1)), const Money(10000));
      expect(t.devido(maria, c.periodo(3)), const Money(5000));
      expect(t.devido(joao, c.periodo(1)), Money.zero);
      expect(t.porPessoa(c.periodo(3)), const Money(5000));
    });

    test('centavos arredondados para cima', () {
      final tres = [
        maria,
        participanteDeTeste(id: 'p2'),
        participanteDeTeste(id: 'p3'),
      ];
      final t = TabelaDevidos(total, tres);
      expect(t.devido(maria, t.calendario.periodo(1)), const Money(3334));
    });
  });

  test('o valor novo vale do período dele em diante (RN-20)', () {
    final mudou = semanal.copyWith(
      valores: const [
        ValorVaquinha(
          aPartirDe: 1,
          modo: ModoValor.porPessoa,
          valor: Money(2500),
        ),
        ValorVaquinha(
          aPartirDe: 4,
          modo: ModoValor.porPessoa,
          valor: Money(3000),
        ),
      ],
    );
    final t = TabelaDevidos(mudou, [maria]);
    expect(t.devido(maria, t.calendario.periodo(3)), const Money(2500));
    expect(t.devido(maria, t.calendario.periodo(4)), const Money(3000));
    final s = saldo(const [], devidos: t);
    expect(s.devidoAteHoje, const Money(13500));
  });

  test('sem valor na vaquinha, não há devido', () {
    final t = TabelaDevidos(vaquinhaDeTeste(), [maria]);
    expect(t.devido(maria, t.calendario.periodo(1)), isNull);
    expect(t.porPessoa(t.calendario.periodo(1)), isNull);
  });

  test('só com o total pago, para o Início', () {
    final s = SaldoParticipante.doTotal(
      devidos: TabelaDevidos(semanal, [maria]),
      participante: maria,
      livre: const Money(12500),
      hoje: hojeDosTestes,
      ate: 5,
    );
    expect(s.semana(5)!.paga, isTrue);
    expect(s.semana(5)!.quitadaPor, isNull);
  });

  group('pagamento com semana (de antes do saldo)', () {
    SaldoParticipante comSemanas(List<(int?, Money?)> pagamentos) =>
        SaldoParticipante.calcular(
          devidos: TabelaDevidos(semanal, [maria]),
          participante: maria,
          pagamentos: [
            for (final (i, (n, v)) in pagamentos.indexed)
              pagamentoDeTeste(
                id: 'g$i',
                numero: n,
                valor: v,
                data: d(2026, 11, 2 + i),
              ),
          ],
          hoje: hojeDosTestes,
          ate: 5,
        );

    test('quita a própria semana, mesmo com uma antes em aberto', () {
      final s = comSemanas(const [(1, Money(2500)), (3, Money(2500))]);
      expect(
        [for (final w in s.semanas) w.paga],
        [true, false, true, false, false],
      );
      expect(s.semana(3)!.quitadaPor!.id, 'g1');
    });

    test('o saldo livre quita a semana que ficou para trás', () {
      final s = comSemanas(const [(3, Money(2500)), (null, Money(2500))]);
      expect(s.semana(1)!.paga, isTrue);
      expect(s.semana(2)!.paga, isFalse);
      expect(s.semana(3)!.quitadaPor!.id, 'g0');
    });

    test('valor menor que o devido mostra o que falta', () {
      final s = comSemanas(const [(4, Money(1000))]);
      expect(s.semana(4)!.falta, const Money(1500));
      expect(s.semana(1)!.coberto, Money.zero);
    });

    test('o que passa do devido vai para o saldo', () {
      final s = comSemanas(const [(3, Money(5000))]);
      expect(s.semana(3)!.paga, isTrue);
      expect(s.semana(1)!.paga, isTrue);
      expect(s.semana(2)!.paga, isFalse);
    });

    test('no Início, as somas dão o mesmo resultado', () {
      final s = SaldoParticipante.doTotal(
        devidos: TabelaDevidos(semanal, [maria]),
        participante: maria,
        livre: const Money(1000),
        marcados: const [
          (numero: 1, valor: null),
          (numero: 3, valor: Money(2500)),
        ],
        hoje: hojeDosTestes,
        ate: 5,
      );
      expect(s.semana(1)!.paga, isTrue);
      expect(s.semana(2)!.falta, const Money(1500));
      expect(s.semana(3)!.paga, isTrue);
    });
  });
}
