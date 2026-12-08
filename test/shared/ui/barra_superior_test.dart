import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/botao_voltar.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

Widget ajustes() => TextButton.icon(
  onPressed: () {},
  icon: const Icon(Icons.settings_rounded),
  label: const Text('Ajustes'),
);

void main() {
  testWidgets('título curto fica ao lado do Voltar com texto Normal', (
    tester,
  ) async {
    await tester.pumpComTema(
      const BarraSuperior(titulo: 'Ajustes'),
      tela: const Size(412, 640),
    );
    final voltar = tester.getRect(find.byType(BotaoVoltar));
    final titulo = tester.getRect(find.text('Ajustes'));
    expect(titulo.left, greaterThan(voltar.right));
    expect(titulo.center.dy, closeTo(voltar.center.dy, 1));
  });

  testWidgets('com Voltar e ações, o título fica colado no Voltar', (
    tester,
  ) async {
    await tester.pumpComTema(
      BarraSuperior(titulo: 'Sobre', acoes: [ajustes()]),
      tela: const Size(600, 640),
    );
    final voltar = tester.getRect(find.byType(BotaoVoltar));
    final titulo = tester.getRect(find.text('Sobre'));
    final botao = tester.getRect(find.widgetWithText(TextButton, 'Ajustes'));
    expect(titulo.left - voltar.right, lessThanOrEqualTo(16 + 1));
    expect(titulo.center.dy, closeTo(voltar.center.dy, 1));
    expect(botao.right, closeTo(600 - 8, 1));
  });

  testWidgets('com texto Muito grande, o título desce e quebra sem estourar', (
    tester,
  ) async {
    await tester.pumpComTema(
      BarraSuperior(
        titulo: 'Minhas vaquinhas',
        voltar: false,
        acoes: [ajustes()],
      ),
      tamanho: TamanhoTexto.muitoGrande,
      escalaSistema: 2,
    );
    expect(tester.takeException(), isNull);
    final titulo = tester.getRect(find.text('Minhas vaquinhas'));
    final botao = tester.getRect(find.byType(TextButton));
    expect(botao.top, greaterThanOrEqualTo(titulo.bottom));
    expect(titulo.right, lessThanOrEqualTo(larguraMinima));
  });

  testWidgets('o título é cabeçalho e os botões têm alvo de 56 dp', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpComTema(
      BarraSuperior(titulo: 'Minhas vaquinhas', acoes: [ajustes()]),
    );
    expect(
      tester.getSemantics(find.text('Minhas vaquinhas')),
      matchesSemantics(label: 'Minhas vaquinhas', isHeader: true),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantica.dispose();
  });

  testWidgets('TelaBase põe a barra, o corpo e o rodapé', (tester) async {
    await tester.pumpComTema(
      const TelaBase(
        titulo: 'Nova vaquinha',
        corpo: Text('corpo'),
        rodape: Text('rodapé'),
      ),
    );
    expect(find.byType(BarraSuperior), findsOneWidget);
    expect(find.text('corpo'), findsOneWidget);
    expect(find.text('rodapé'), findsOneWidget);
  });

  group('recuo da barra de navegação do Android', () {
    const navegacao = 48.0;

    Future<void> montar(WidgetTester tester, {Widget? rodape}) async {
      tester.view.padding = const FakeViewPadding(bottom: navegacao);
      addTearDown(tester.view.resetPadding);
      await tester.pumpComTema(
        TelaBase(
          titulo: 'Ajustes',
          rodape: rodape,
          // Como nas telas: padding próprio, que tira o recuo automático.
          corpo: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              for (var i = 0; i < 40; i++) Text('linha $i'),
              OutlinedButton(onPressed: () {}, child: const Text('Sobre')),
            ],
          ),
        ),
      );
    }

    testWidgets('sem rodapé, o último botão fica acima da barra', (
      tester,
    ) async {
      await montar(tester);
      await tester.fling(find.byType(ListView), const Offset(0, -3000), 3000);
      await tester.pumpAndSettle();
      final botao = tester.getRect(find.byType(OutlinedButton));
      expect(botao.bottom, lessThanOrEqualTo(640 - navegacao));
    });

    testWidgets('com rodapé, o corpo não ganha recuo a mais', (tester) async {
      await montar(tester, rodape: const SizedBox(height: 80));
      final corpo = tester.getRect(find.byType(NestedScrollView));
      expect(corpo.bottom, 640 - 80);
    });
  });

  group('barra que rola (RNF-04)', () {
    Future<void> montar(WidgetTester tester, TamanhoTexto tamanho) =>
        tester.pumpComTema(
          TelaBase(
            titulo: 'Nova vaquinha',
            corpo: ListView(
              children: [for (var i = 0; i < 60; i++) Text('linha $i')],
            ),
          ),
          tamanho: tamanho,
          escalaSistema: tamanho == TamanhoTexto.normal ? 1 : 2,
        );

    bool barraVisivel(WidgetTester tester) =>
        find.text('Voltar').hitTestable().evaluate().isNotEmpty;

    testWidgets('sai ao rolar para baixo e volta ao rolar para cima', (
      tester,
    ) async {
      await montar(tester, TamanhoTexto.normal);
      await tester.pumpAndSettle();
      await tester.drag(find.text('linha 3'), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(barraVisivel(tester), isFalse);
      await tester.drag(find.byType(ListView), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(barraVisivel(tester), isTrue);
      expect(find.text('linha 0'), findsNothing);
    });

    testWidgets('alta demais, não flutua e nunca corta o Voltar', (
      tester,
    ) async {
      await montar(tester, TamanhoTexto.muitoGrande);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(BarraSuperior)).dy, 0);
      expect(find.byType(SliverFloatingHeader), findsNothing);
    });
  });

  testGolden(
    'barra_superior',
    () => Column(
      children: [
        const BarraSuperior(titulo: 'Nova vaquinha'),
        BarraSuperior(
          titulo: 'Minhas vaquinhas',
          voltar: false,
          acoes: [ajustes()],
        ),
      ],
    ),
  );
}
