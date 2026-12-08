import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';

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

  Future<void> abrir(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(412, 4000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: '/vaquinhas/v1',
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router));
    await tester.pumpAndSettle();
  }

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
    // "Já pagaram" some: a única pessoa ali (Joana) não bate com a busca.
    expect(find.text('Já pagaram (1)'), findsNothing);
    expect(find.text('Falta pagar (11)'), findsOneWidget);
    expect(find.text('Cobrar todos (11)'), findsOneWidget);

    await buscar(tester, 'CONCEICAO');
    expect(find.text('Joana Conceição'), findsOneWidget);
    expect(find.text('Já pagaram (1)'), findsOneWidget);
    expect(find.text('Falta pagar (11)'), findsNothing);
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
    final limpar = tester.getSize(find.byType(TextButton).last);
    expect(limpar.height, greaterThanOrEqualTo(56));

    await tester.tap(find.text('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.text('Ninguém com esse nome.'), findsNothing);
    expect(find.text('Limpar busca'), findsNothing);
    expect(find.text('José da Silva'), findsOneWidget);
    expect(find.text('Pessoa 11'), findsOneWidget);
    final campo = tester.widget<TextField>(campoBusca());
    expect(campo.controller!.text, isEmpty);
  });
}
