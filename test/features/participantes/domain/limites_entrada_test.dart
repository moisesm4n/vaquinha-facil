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

  test('a menor entre hoje, saída e início do primeiro período pago', () {
    final l = LimitesEntrada.calcular(
      vaquinha: semanal,
      hoje: hojeDosTestes,
      participante: participanteDeTeste(saida: d(2026, 11, 20)),
      pagamentos: [pagamentoDeTeste(numero: 4), pagamentoDeTeste(numero: 2)],
    );
    expect(l.primeiroPago, d(2026, 11, 9));
    expect(l.maxima, d(2026, 11, 9));
  });

  test('pagamento adiantado não limita além de hoje', () {
    final l = LimitesEntrada.calcular(
      vaquinha: semanal,
      hoje: hojeDosTestes,
      participante: participanteDeTeste(),
      pagamentos: [pagamentoDeTeste(numero: 6)],
    );
    expect(l.primeiroPago, d(2026, 12, 7));
    expect(l.maxima, hojeDosTestes);
  });

  test('período único: o pagamento prende a entrada na criação', () {
    final l = LimitesEntrada.calcular(
      vaquinha: vaquinhaDeTeste(),
      hoje: hojeDosTestes,
      participante: participanteDeTeste(),
      pagamentos: [pagamentoDeTeste()],
    );
    expect(l.maxima, d(2026, 11, 1));
    expect(l.validar(d(2026, 11, 1)), isNull);
    expect(l.validar(d(2026, 11, 2)), isNotNull);
  });
}
