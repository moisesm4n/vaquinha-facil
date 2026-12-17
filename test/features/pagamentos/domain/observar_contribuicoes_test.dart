import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/observar_contribuicoes.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Contribuições de Editar participante (RF-25, RN-21).
void main() {
  late BancoFalso banco;
  // Semanas desde 02/11/2026; hoje (02/12) está na 5ª.
  setUp(
    () => banco = BancoFalso()
      ..semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 2),
            valor: const Money(1000),
          ),
        ],
        p: [participanteDeTeste()],
      ),
  );
  tearDown(() => banco.fechar());

  ObservarContribuicoes observar() =>
      ObservarContribuicoes(banco.vaquinhaRepo, banco.pagamentoRepo, relogio());

  test('mais recente primeiro, com o pago e o crédito', () async {
    banco.semear(
      g: [
        pagamentoDeTeste(
          numero: null,
          valor: const Money(3000),
          data: d(2026, 11, 5),
        ),
        pagamentoDeTeste(
          id: 'g2',
          numero: null,
          valor: const Money(2500),
          data: d(2026, 11, 30),
        ),
      ],
    );
    final c = (await observar()('v1', 'p1').first).valorOuNulo!;
    expect(c.pagamentos.map((g) => g.id), ['g2', 'g1']);
    expect(c.pago, const Money(5500));
    expect(c.credito, const Money(500));
    expect(c.emAberto, Money.zero);
  });

  test('sem pagamento, mostra o que está em aberto', () async {
    final c = (await observar()('v1', 'p1').first).valorOuNulo!;
    expect(c.pagamentos, isEmpty);
    expect(c.emAberto, const Money(5000));
  });

  test('vaquinha sem valor não tem lista; quem sumiu dá erro', () async {
    banco.semear(v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))]);
    final semValor = await observar()('v1', 'p1').first;
    expect(semValor.valorOuNulo, isNull);
    expect(semValor.falhaOuNula, isNull);
    expect(
      (await observar()('nao', 'p1').first).falhaOuNula,
      isA<NaoEncontrado>(),
    );
  });
}
