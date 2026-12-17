import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Saldo e crédito na vaquinha com valor (RN-20 a RN-22), nas telas reais.
///
/// Hoje é quarta, 02/12/2026. As semanas começam em 23/11: a 1 vai de
/// 23/11 a 29/11 e a 2, a atual, de 30/11 a 06/12. R$ 10,00 por pessoa.
void main() {
  late BancoFalso banco;

  setUp(() async {
    banco = await configurarComFakes()
      ..semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 23),
            valor: const Money(1000),
          ),
        ],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', nome: 'João Lima', fone: '11912345678'),
        ],
      );
  });
  tearDown(() => banco.fechar());

  Future<void> abrir(WidgetTester tester, String local) async {
    tester.view
      ..physicalSize = const Size(412, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: local,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Finder texto(String t) => find.text(t).last;

  Finder botaoDe(String nome, String rotulo) => find.descendant(
    of: find.ancestor(
      of: find.text(nome),
      matching: find.byWidgetPredicate(
        (w) => w is Padding && w.padding == const EdgeInsets.only(bottom: 8),
      ),
    ),
    matching: find.text(rotulo),
  );

  Finder campo(String rotulo) => find.descendant(
    of: find
        .ancestor(of: find.text(rotulo), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );

  String valorDe(WidgetTester tester, String rotulo) =>
      tester.widget<TextField>(campo(rotulo)).controller!.text;

  testWidgets('pagar a semana atual quita antes a atrasada (RN-21)', (
    tester,
  ) async {
    await abrir(tester, '/vaquinhas/v1');
    expect(find.text(r'Falta R$ 10,00'), findsNWidgets(2));
    await tocar(tester, botaoDe('Maria Souza', 'Marcar como pago'));
    expect(
      find.text('Inclui a semana de 23/11, em atraso, que é quitada primeiro.'),
      findsOneWidget,
    );
    // O valor fica à vista e já vem com o total até esta semana.
    expect(valorDe(tester, 'Valor pago'), '20,00');
    await tocar(tester, texto('Confirmar pagamento'));

    final g = banco.pagamentos.values.single;
    expect(g.numeroPeriodo, isNull);
    expect(g.valor, const Money(2000));
    expect(find.text('Já pagaram (1)'), findsOneWidget);
  });

  testWidgets('pagamento parcial fica em "Falta pagar" com o resto', (
    tester,
  ) async {
    banco.semear(g: [pagamentoDeTeste(numero: null, valor: const Money(1400))]);
    await abrir(tester, '/vaquinhas/v1');
    expect(find.text('Falta pagar (2)'), findsOneWidget);
    expect(find.text(r'Falta R$ 6,00'), findsOneWidget);
    await tocar(tester, botaoDe('Maria Souza', 'Marcar como pago'));
    expect(valorDe(tester, 'Valor pago'), '6,00');
  });

  testWidgets('navega até 3 semanas depois da atual (RF-29)', (tester) async {
    banco.semear(g: [pagamentoDeTeste(numero: null, valor: const Money(4000))]);
    await abrir(tester, '/vaquinhas/v1');
    for (final inicio in ['07/12', '14/12', '21/12']) {
      await tocar(tester, texto('Próxima semana'));
      expect(find.text('Começa em $inicio'), findsOneWidget);
    }
    expect(find.text('Próxima semana'), findsNothing);
    // Com R$ 40,00, Maria cobre até a semana 4 (14/12 a 20/12).
    expect(find.text(r'Falta R$ 10,00'), findsNWidgets(2));
    await tocar(tester, texto('Semana anterior'));
    expect(find.text('Já pagaram (1)'), findsOneWidget);
    expect(find.text('Cobrar'), findsNothing);
  });

  testWidgets('Histórico mostra o crédito e as semanas seguintes (RF-27)', (
    tester,
  ) async {
    banco.semear(g: [pagamentoDeTeste(numero: null, valor: const Money(3500))]);
    await abrir(tester, '/vaquinhas/v1/participantes/p1');
    expect(find.text(r'Pagou R$ 35,00 até agora'), findsOneWidget);
    expect(find.text(r'Crédito: R$ 15,00'), findsOneWidget);
    expect(find.text('Coberta pelo crédito'), findsOneWidget);
    expect(find.text(r'A pagar R$ 5,00'), findsOneWidget);
    expect(find.text(r'A pagar R$ 10,00'), findsOneWidget);
    expect(find.text('Cobrar'), findsNothing);
  });

  testWidgets('Editar participante lista e adiciona contribuições (RF-25)', (
    tester,
  ) async {
    await abrir(tester, '/vaquinhas/v1/participantes/p1/editar');
    expect(find.text('Contribuições'), findsOneWidget);
    expect(find.text('Nenhuma contribuição ainda.'), findsOneWidget);
    await tocar(tester, texto('Adicionar contribuição'));
    expect(
      find.text('O valor quita primeiro a semana mais antiga em aberto.'),
      findsOneWidget,
    );
    expect(valorDe(tester, 'Valor pago'), '20,00');
    await tester.enterText(campo('Valor pago'), '3000');
    await tocar(tester, texto('Confirmar pagamento'));
    expect(
      find.text(r'Pagou R$ 30,00 até agora. Crédito: R$ 10,00.'),
      findsOneWidget,
    );
    expect(find.text(r'R$ 30,00'), findsOneWidget);

    // Tocar na contribuição abre para corrigir.
    await tocar(tester, find.text(r'R$ 30,00'));
    expect(find.text('Pagamento de Maria Souza'), findsOneWidget);
    await tester.enterText(campo('Valor pago'), '2500');
    await tocar(tester, texto('Salvar alteração'));
    expect(banco.pagamentos.values.single.valor, const Money(2500));
  });

  group('valor da vaquinha (RF-06, RN-20)', () {
    testWidgets('com pagamentos, o valor novo vale da próxima semana', (
      tester,
    ) async {
      banco.semear(
        g: [pagamentoDeTeste(numero: null, valor: const Money(1000))],
      );
      await abrir(tester, '/vaquinhas/v1/editar');
      await tester.enterText(campo('Valor por pessoa (opcional)'), '1500');
      await tester.pumpAndSettle();
      expect(
        find.text('O novo valor vale a partir da semana de 07/12.'),
        findsOneWidget,
      );
      await tocar(tester, texto('Salvar vaquinha'));
      expect(banco.vaquinhas['v1']!.valores, const [
        ValorVaquinha(
          aPartirDe: 1,
          modo: ModoValor.porPessoa,
          valor: Money(1000),
        ),
        ValorVaquinha(
          aPartirDe: 3,
          modo: ModoValor.porPessoa,
          valor: Money(1500),
        ),
      ]);
    });

    testWidgets('tirar o valor com pagamentos explica por que não', (
      tester,
    ) async {
      banco.semear(
        g: [pagamentoDeTeste(numero: null, valor: const Money(1000))],
      );
      await abrir(tester, '/vaquinhas/v1/editar');
      await tester.enterText(campo('Valor por pessoa (opcional)'), '');
      await tocar(tester, texto('Salvar vaquinha'));
      expect(
        find.text(
          'Não dá para tirar o valor porque já há pagamentos. '
          'Você pode mudar o valor.',
        ),
        findsOneWidget,
      );
      expect(banco.vaquinhas['v1']!.temValor, isTrue);
    });

    testWidgets('total a dividir entre quem participa (RN-22)', (tester) async {
      await abrir(tester, '/vaquinhas/v1/editar');
      await tocar(tester, texto('Total a dividir'));
      expect(find.text('Total de cada semana (opcional)'), findsOneWidget);
      await tester.enterText(campo('Total de cada semana (opcional)'), '2500');
      await tocar(tester, texto('Salvar vaquinha'));
      expect(
        banco.vaquinhas['v1']!.valorAtual,
        const ValorVaquinha(
          aPartirDe: 1,
          modo: ModoValor.total,
          valor: Money(2500),
        ),
      );
      // R$ 25,00 entre 2 pessoas: R$ 12,50 para cada.
      await abrir(tester, '/vaquinhas/v1');
      expect(find.text(r'Falta R$ 12,50'), findsNWidgets(2));
    });
  });
}
