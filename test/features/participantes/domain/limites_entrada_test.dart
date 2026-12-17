import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/limites_entrada.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Datas aceitas em "Participa desde" (RF-13, RF-17, RN-10).
void main() {
  final semanal = vaquinhaDeTeste(recorrencia: d(2026, 11, 2));

  test('ao adicionar, vai do início da vaquinha até hoje', () {
    final l = LimitesEntrada.calcular(vaquinha: semanal, hoje: hojeDosTestes);
    expect(l.minima, d(2026, 11, 1));
    expect(l.maxima, hojeDosTestes);
  });

  test('a menor entre hoje, saída e fim do primeiro período pago', () {
    final l = LimitesEntrada.calcular(
      vaquinha: semanal,
      hoje: hojeDosTestes,
      participante: participanteDeTeste(saida: d(2026, 11, 20)),
      pagamentos: [pagamentoDeTeste(numero: 4), pagamentoDeTeste(numero: 2)],
    );
    expect(l.primeiroPago!.numero, 2);
    expect(l.maxima, d(2026, 11, 15));
    expect(l.semanal, isTrue);
  });

  test('entrou no meio da semana paga: a data gravada cabe', () {
    final l = LimitesEntrada.calcular(
      vaquinha: semanal,
      hoje: hojeDosTestes,
      participante: participanteDeTeste(entrada: d(2026, 11, 18)),
      pagamentos: [pagamentoDeTeste(numero: 3)],
    );
    expect(l.maxima, d(2026, 11, 22));
    expect(l.validar(d(2026, 11, 18)), isNull);
  });

  test('semana de 5 dias: vai até o domingo da semana paga', () {
    final l = LimitesEntrada.calcular(
      vaquinha: vaquinhaDeTeste(recorrencia: d(2026, 11, 2), dias: 5),
      hoje: hojeDosTestes,
      participante: participanteDeTeste(),
      pagamentos: [pagamentoDeTeste(numero: 3)],
    );
    expect(l.primeiroPago!.fim, d(2026, 11, 20));
    expect(l.maxima, d(2026, 11, 22));
  });

  test('pagamento adiantado não limita além de hoje', () {
    final l = LimitesEntrada.calcular(
      vaquinha: semanal,
      hoje: hojeDosTestes,
      participante: participanteDeTeste(),
      pagamentos: [pagamentoDeTeste(numero: 6)],
    );
    expect(l.ultimoDiaPago, d(2026, 12, 13));
    expect(l.maxima, hojeDosTestes);
  });

  test('período único sem fim: o pagamento não limita', () {
    final l = LimitesEntrada.calcular(
      vaquinha: vaquinhaDeTeste(),
      hoje: hojeDosTestes,
      participante: participanteDeTeste(entrada: d(2026, 11, 20)),
      pagamentos: [pagamentoDeTeste()],
    );
    expect(l.semanal, isFalse);
    expect(l.ultimoDiaPago, isNull);
    expect(l.maxima, hojeDosTestes);
    expect(l.validar(d(2026, 11, 20)), isNull);
  });

  test('período único com fim: vai até o fim', () {
    final l = LimitesEntrada.calcular(
      vaquinha: vaquinhaDeTeste(finalizacao: d(2026, 11, 25)),
      hoje: hojeDosTestes,
      participante: participanteDeTeste(),
      pagamentos: [pagamentoDeTeste()],
    );
    expect(l.maxima, d(2026, 11, 25));
    expect(l.validar(d(2026, 11, 26))!.dataMaxima, d(2026, 11, 25));
  });
}
