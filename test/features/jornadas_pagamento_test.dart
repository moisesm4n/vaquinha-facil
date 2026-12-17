import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Jornadas HU-04 a HU-08 (fase 4) nas telas reais, sobre repositórios falsos.
///
/// Hoje é quarta, 02/12/2026. As semanas começam em 23/11: a 1 vai de
/// 23/11 a 29/11 e a 2, a atual, de 30/11 a 06/12.
void main() {
  late BancoFalso banco;
  late CobrancaGatewayFalso whatsapp;

  Future<void> preparar({CanalCobranca canal = CanalCobranca.whatsapp}) async {
    whatsapp = CobrancaGatewayFalso(canal: canal);
    banco = await configurarComFakes(cobranca: whatsapp)
      ..semear(
        v: [
          // Sem valor: cada pagamento é de uma semana (RN-08).
          vaquinhaDeTeste(recorrencia: d(2026, 11, 23), pix: 'lucia@email.com'),
        ],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', nome: 'João Lima', fone: '11912345678'),
        ],
      );
  }

  setUp(preparar);
  tearDown(() => banco.fechar());

  Future<void> abrir(WidgetTester tester, [String local = '/']) async {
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

  group('HU-04 Registrar pagamento', () {
    testWidgets('3 toques do Início: Maria passa para "Já pagaram" (HU-04.1)', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, find.text('Oferta da igreja'));
      expect(find.text('Falta pagar (2)'), findsOneWidget);

      await tocar(tester, botaoDe('Maria Souza', 'Marcar como pago'));
      expect(find.text('Hoje, quarta, 02/12/2026'), findsOneWidget);
      expect(find.text('Semana de 30/11 a 06/12'), findsWidgets);
      expect(find.text('Dia seguinte'), findsNothing);
      await tocar(tester, texto('Confirmar pagamento'));

      final g = banco.pagamentos.values.single;
      expect(g.numeroPeriodo, 2);
      expect(g.dataPagamento, hojeDosTestes);
      expect(find.text('Falta pagar (1)'), findsOneWidget);
      expect(find.text('Já pagaram (1)'), findsOneWidget);
      expect(find.text('Pago em 02/12/2026'), findsOneWidget);
      expect(find.text('Pagamento de Maria Souza marcado.'), findsOneWidget);
    });

    testWidgets('"Desfazer" na snackbar devolve para "Falta pagar" (HU-04.2)', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, botaoDe('Maria Souza', 'Marcar como pago'));
      await tocar(tester, texto('Confirmar pagamento'));
      expect(banco.pagamentos, hasLength(1));

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(banco.pagamentos, isEmpty);
      expect(find.text('Falta pagar (2)'), findsOneWidget);
      expect(
        find.text('Pagamento desfeito. Maria Souza voltou para "Falta pagar".'),
        findsOneWidget,
      );
    });

    testWidgets('pagou ontem: "Dia anterior" grava a data de ontem (HU-04.3)', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, botaoDe('João Lima', 'Marcar como pago'));
      await tocar(tester, texto('Dia anterior'));
      expect(find.text('Terça, 01/12/2026'), findsOneWidget);
      expect(find.text('Dia seguinte'), findsOneWidget);
      await tocar(tester, texto('Confirmar pagamento'));
      expect(banco.pagamentos.values.single.dataPagamento, d(2026, 12, 1));
      expect(find.text('Pago em 01/12/2026'), findsOneWidget);
    });

    testWidgets('"Cancelar" fecha a folha sem gravar', (tester) async {
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, botaoDe('Maria Souza', 'Marcar como pago'));
      await tocar(tester, texto('Cancelar'));
      expect(banco.pagamentos, isEmpty);
      expect(find.text('Confirmar pagamento'), findsNothing);
    });

    testWidgets(
      'detalhes opcionais: valor, forma e observação (RF-25, RF-26)',
      (tester) async {
        await abrir(tester, '/vaquinhas/v1');
        await tocar(tester, botaoDe('Maria Souza', 'Marcar como pago'));
        await tocar(tester, texto('Mais detalhes (opcional)'));
        final valor = tester.widget<TextField>(find.byType(TextField).first);
        expect(valor.controller!.text, '');
        await tester.enterText(find.byType(TextField).first, '1500');
        await tocar(tester, texto('Dinheiro'));
        await tester.enterText(find.byType(TextField).last, 'Trouxe na missa');
        await tocar(tester, texto('Confirmar pagamento'));
        final g = banco.pagamentos.values.single;
        expect(g.valor, const Money(1500));
        expect(g.observacao, 'Trouxe na missa');
        expect(g.forma?.name, 'dinheiro');
      },
    );

    testWidgets('erro nos detalhes reabre o bloco recolhido', (tester) async {
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, botaoDe('Maria Souza', 'Marcar como pago'));
      await tocar(tester, texto('Mais detalhes (opcional)'));
      // A máscara só aceita números: o erro possível é o valor zero (0,00).
      await tester.enterText(find.byType(TextField).first, '0');
      await tocar(tester, texto('Mais detalhes (opcional)'));
      expect(find.byType(TextField), findsNothing);
      await tocar(tester, texto('Confirmar pagamento'));
      expect(banco.pagamentos, isEmpty);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('O valor precisa ser maior que zero'), findsOneWidget);
    });

    testWidgets('"Ver pagamento" edita e "Desfazer pagamento" confirma antes', (
      tester,
    ) async {
      banco.semear(g: [pagamentoDeTeste(numero: 2, data: d(2026, 11, 30))]);
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, texto('Ver pagamento'));
      expect(find.text('Pagamento de Maria Souza'), findsOneWidget);
      expect(find.text('Segunda, 30/11/2026'), findsOneWidget);

      await tocar(tester, texto('Dia seguinte'));
      await tocar(tester, texto('Salvar alteração'));
      expect(banco.pagamentos['g1']!.dataPagamento, d(2026, 12, 1));
      expect(find.text('Alterações salvas.'), findsOneWidget);

      await tocar(tester, texto('Ver pagamento'));
      await tocar(tester, texto('Desfazer pagamento'));
      expect(find.text('Desfazer o pagamento de Maria Souza?'), findsOneWidget);
      expect(
        find.text(
          'Maria Souza volta para Falta pagar na semana de 30/11 a 06/12.',
        ),
        findsOneWidget,
      );
      await tocar(tester, texto('Cancelar'));
      expect(banco.pagamentos, hasLength(1));

      await tocar(tester, texto('Desfazer pagamento'));
      await tocar(tester, texto('Desfazer pagamento'));
      expect(banco.pagamentos, isEmpty);
      expect(find.text('Falta pagar (2)'), findsOneWidget);
    });
  });

  testWidgets(
    'HU-05 pagamento atrasado da semana anterior com a data de hoje',
    (tester) async {
      await abrir(tester, '/vaquinhas/v1?semana=1');
      expect(find.text('Atrasado'), findsNWidgets(2));
      await tocar(tester, botaoDe('João Lima', 'Marcar como pago'));
      expect(find.text('Semana de 23/11 a 29/11'), findsWidgets);
      await tocar(tester, texto('Confirmar pagamento'));
      final g = banco.pagamentos.values.single;
      expect(g.numeroPeriodo, 1);
      expect(g.dataPagamento, hojeDosTestes);
      expect(find.text('Já pagaram (1)'), findsOneWidget);
    },
  );

  testWidgets(
    'semana que ainda não começou aceita pagamento antecipado (RN-04)',
    (tester) async {
      banco.semear(
        v: [vaquinhaDeTeste(id: 'v2', recorrencia: d(2026, 12, 10))],
        p: [participanteDeTeste(id: 'p3', vaquinhaId: 'v2', nome: 'Ana')],
      );
      await abrir(tester, '/vaquinhas/v2');
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Cobrar'), findsNothing);
      expect(find.textContaining('Cobrar todos'), findsNothing);

      await tocar(tester, texto('Marcar como pago'));
      await tocar(tester, texto('Confirmar pagamento'));
      final g = banco.pagamentos.values.single;
      expect(g.numeroPeriodo, 1);
      expect(g.dataPagamento, hojeDosTestes);
      expect(find.text('Já pagaram (1)'), findsOneWidget);
    },
  );

  group('HU-08 Cobrar participante', () {
    testWidgets('abre o WhatsApp com a mensagem da semana (HU-08.1)', (
      tester,
    ) async {
      // Com valor, {valor} é o que falta até a semana, atrasos inclusive:
      // a de 23/11 e a atual (RN-16, RN-21).
      banco.semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 11, 23),
            valor: const Money(1000),
            pix: 'lucia@email.com',
          ),
        ],
      );
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, botaoDe('Maria Souza', 'Cobrar'));
      final (fone, mensagem) = whatsapp.enviados.single;
      expect(fone.paraWhatsApp, '5511987654321');
      expect(
        mensagem,
        'Olá, Maria Souza!\n'
        'Passando para lembrar da Oferta da igreja da semana de 30/11 a 06/12.\n'
        'Valor: R\$ 20,00.\n'
        'Pix: lucia@email.com.\n'
        'Obrigado!',
      );
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('na semana anterior, a mensagem fala daquela semana', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1?semana=1');
      await tocar(tester, botaoDe('João Lima', 'Cobrar'));
      expect(whatsapp.enviados.single.$2, contains('de 23/11 a 29/11'));
    });

    testWidgets('sem WhatsApp, avisa e usa o compartilhamento (HU-08.2)', (
      tester,
    ) async {
      await banco.fechar();
      await preparar(canal: CanalCobranca.compartilhamento);
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, botaoDe('Maria Souza', 'Cobrar'));
      expect(whatsapp.enviados, hasLength(1));
      expect(
        find.text(
          'O WhatsApp não foi encontrado. '
          'Escolha outro app para enviar a mensagem.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('quem saiu da vaquinha não tem "Cobrar"', (tester) async {
      banco.semear(p: [participanteDeTeste(saida: d(2026, 12, 3))]);
      await abrir(tester, '/vaquinhas/v1');
      expect(botaoDe('Maria Souza', 'Cobrar'), findsNothing);
      expect(botaoDe('João Lima', 'Cobrar'), findsOneWidget);
    });
  });

  group('Histórico do participante', () {
    testWidgets('marca uma semana antiga e desfaz pela snackbar (RF-23)', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1/participantes/p1');
      // Semanas 1 e 2, mais as 3 seguintes (RF-27).
      expect(find.text('Marcar como pago'), findsNWidgets(5));
      await tocar(tester, texto('Marcar como pago'));
      expect(find.text('Semana de 23/11 a 29/11'), findsWidgets);
      await tocar(tester, texto('Confirmar pagamento'));
      expect(banco.pagamentos.values.single.numeroPeriodo, 1);
      expect(find.text('Pago em 02/12/2026'), findsOneWidget);
      expect(find.text('Ver pagamento'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(banco.pagamentos, isEmpty);
      expect(find.text('Marcar como pago'), findsNWidgets(5));
    });

    testWidgets('"Cobrar" usa a semana atual', (tester) async {
      await abrir(tester, '/vaquinhas/v1/participantes/p2');
      await tocar(tester, texto('Cobrar'));
      expect(whatsapp.enviados.single.$2, contains('de 30/11 a 06/12'));
    });

    testWidgets('com a semana atual paga, o histórico não tem "Cobrar"', (
      tester,
    ) async {
      banco.semear(
        g: [pagamentoDeTeste(id: 'g9', participanteId: 'p2', numero: 2)],
      );
      await abrir(tester, '/vaquinhas/v1/participantes/p2');
      expect(find.text('Ver pagamento'), findsOneWidget);
      expect(find.text('Cobrar'), findsNothing);
    });
  });
}
