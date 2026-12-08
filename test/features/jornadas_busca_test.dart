import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

/// Busca de participante pelo nome no Detalhe da vaquinha (RF-20, Design 5.4).
void main() {
  late BancoFalso banco;

  Future<void> preparar(int pessoas, {bool comPagamento = true}) async {
    banco = await configurarComFakes()
      ..semear(
        v: [vaquinhaDeTeste()],
        p: [
          for (var i = 0; i < pessoas; i++)
            participanteDeTeste(
              id: 'p$i',
              nome: switch (i) {
                0 => 'José da Silva',
                1 => 'Joana Conceição',
                _ => 'Pessoa ${i.toString().padLeft(2, '0')}',
              },
              fone: '119876543${i.toString().padLeft(2, '0')}',
            ),
        ],
        g: [if (comPagamento) pagamentoDeTeste()],
      );
  }

  tearDown(() => banco.fechar());

  Future<void> abrir(
    WidgetTester tester, {
    Size tela = const Size(412, 4000),
    TamanhoTexto tamanho = TamanhoTexto.normal,
  }) async {
    tester.view
      ..physicalSize = tela
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: '/vaquinhas/v1',
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router, tamanho: tamanho));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Finder botaoDe(String nome, String rotulo) => find.descendant(
    of: find.ancestor(
      of: find.text(nome),
      matching: find.byWidgetPredicate(
        (w) => w is Padding && w.padding == const EdgeInsets.only(bottom: 8),
      ),
    ),
    matching: find.text(rotulo),
  );

  Finder campoBusca() => find.descendant(
    of: find
        .ancestor(
          of: find.text('Buscar pelo nome'),
          matching: find.byType(Column),
        )
        .first,
    matching: find.byType(TextField),
  );

  Future<void> buscar(WidgetTester tester, String texto) async {
    await tester.enterText(campoBusca(), texto);
    await tester.pumpAndSettle();
  }

  testWidgets('com até 10 pessoas não aparece a busca', (tester) async {
    await preparar(10);
    await abrir(tester);
    expect(find.text('Buscar pelo nome'), findsNothing);
  });

  testWidgets('filtra sem acento e mantém os totais da semana', (tester) async {
    await preparar(12);
    await abrir(tester);
    expect(find.text('Buscar pelo nome'), findsOneWidget);

    await buscar(tester, 'jose');
    expect(find.text('José da Silva'), findsOneWidget);
    expect(find.text('Pessoa 05'), findsNothing);
    expect(find.text('Joana Conceição'), findsNothing);
    // A busca só esconde linhas: cabeçalhos e "Cobrar todos" ficam.
    expect(find.text('Já pagaram (1)'), findsOneWidget);
    expect(find.text('Falta pagar (11)'), findsOneWidget);
    expect(find.text('Cobrar todos (11)'), findsOneWidget);

    await buscar(tester, 'CONCEICAO');
    expect(find.text('Joana Conceição'), findsOneWidget);
    expect(find.text('José da Silva'), findsNothing);
    expect(find.text('Cobrar todos (11)'), findsOneWidget);
  });

  testWidgets('sem resultado avisa e "Limpar busca" mostra todos', (
    tester,
  ) async {
    await preparar(12, comPagamento: false);
    await abrir(tester);
    await buscar(tester, 'Zuleica');
    expect(find.text('Ninguém com esse nome.'), findsOneWidget);
    expect(find.text('José da Silva'), findsNothing);
    // Campo e "Limpar busca" com alvo de 48 dp, contraste e rótulo (RNF-02/03/10).
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    final limpar = tester.getSize(
      find.widgetWithText(TextButton, 'Limpar busca'),
    );
    expect(limpar.height, greaterThanOrEqualTo(56));

    await tester.tap(find.text('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.text('Ninguém com esse nome.'), findsNothing);
    expect(find.text('Limpar busca'), findsNothing);
    expect(find.text('José da Silva'), findsOneWidget);
    expect(find.text('Pessoa 11'), findsOneWidget);
    final campo = tester.widget<TextField>(campoBusca());
    expect(campo.controller!.text, isEmpty);
    // O botão saiu da tela: o foco volta ao campo, não fica solto.
    expect(campo.focusNode!.hasFocus, isTrue);
  });

  testWidgets('com a busca, o foco vai para a próxima pessoa visível', (
    tester,
  ) async {
    await preparar(12, comPagamento: false);
    await abrir(tester);
    await buscar(tester, 'jo');
    // Visíveis: Joana Conceição e José da Silva.
    await tocar(tester, botaoDe('Joana Conceição', 'Marcar como pago'));
    await tocar(tester, find.text('Confirmar pagamento').last);
    expect(banco.pagamentos.values.single.participanteId, 'p1');
    final proximo = botaoDe('José da Silva', 'Marcar como pago');
    expect(Focus.of(tester.element(proximo)).hasFocus, isTrue);
  });

  testWidgets('com fonte 2,0 em tela estreita, nada corta (Design 7.3)', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await preparar(12);
    await abrir(
      tester,
      tela: const Size(320, 6000),
      tamanho: TamanhoTexto.muitoGrande,
    );
    await buscar(tester, 'Zuleica');
    expect(tester.takeException(), isNull);
    expect(find.text('Ninguém com esse nome.'), findsOneWidget);
    expect(find.text('Limpar busca'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });
}
