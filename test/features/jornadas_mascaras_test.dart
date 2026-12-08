import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/money/money.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

/// Máscaras do formulário de vaquinha: valor, limite e chave Pix.
void main() {
  late BancoFalso banco;

  setUp(() async => banco = await configurarComFakes());
  tearDown(() => banco.fechar());

  Future<void> abrir(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(412, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: '/vaquinhas/nova',
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Oferta da igreja');
    await tester.tap(find.textContaining('Mais opções'));
    await tester.pumpAndSettle();
  }

  Finder campo(String rotulo) => find.descendant(
    of: find
        .ancestor(of: find.text(rotulo), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );

  Future<String> digitar(
    WidgetTester tester,
    String rotulo,
    String texto,
  ) async {
    await tester.enterText(campo(rotulo), texto);
    await tester.pump();
    return tester.widget<TextField>(campo(rotulo)).controller!.text;
  }

  testWidgets('valor enche pelos centavos e o limite para em 3 dígitos', (
    tester,
  ) async {
    await abrir(tester);
    expect(
      await digitar(tester, 'Valor por pessoa (opcional)', '150000'),
      '1.500,00',
    );
    expect(find.text(r'R$ '), findsWidgets);
    expect(
      await digitar(tester, 'Limite de pessoas (opcional)', '12345'),
      '123',
    );
    await tester.tap(find.text('Salvar vaquinha'));
    await tester.pumpAndSettle();
    final v = banco.vaquinhas.values.single;
    expect(v.valorContribuicao, const Money(150000));
    expect(v.limiteParticipantes, 123);
  });

  testWidgets('chave Pix muda de máscara com o que se digita (RF-07)', (
    tester,
  ) async {
    await abrir(tester);
    const pix = 'Chave Pix (opcional)';
    expect(await digitar(tester, pix, '52998224725'), '529.982.247-25');
    expect(await digitar(tester, pix, '11987654321'), '(11) 98765-4321');
    expect(await digitar(tester, pix, '11222333000181'), '11.222.333/0001-81');
    expect(await digitar(tester, pix, 'lucia@igreja.org'), 'lucia@igreja.org');
    await tester.tap(find.text('Salvar vaquinha'));
    await tester.pumpAndSettle();
    expect(banco.vaquinhas.values.single.chavePix, 'lucia@igreja.org');
  });

  testWidgets('chave digitada com pontuação própria é gravada no formato do '
      'tipo', (tester) async {
    await abrir(tester);
    await digitar(tester, 'Chave Pix (opcional)', '529982247-25');
    await tester.tap(find.text('Salvar vaquinha'));
    await tester.pumpAndSettle();
    expect(banco.vaquinhas.values.single.chavePix, '529.982.247-25');
  });

  testWidgets('chave Pix inválida mostra o erro e não salva', (tester) async {
    await abrir(tester);
    await digitar(tester, 'Chave Pix (opcional)', 'pix da Lúcia');
    await tester.tap(find.text('Salvar vaquinha'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Digite uma chave Pix válida: CPF, CNPJ, celular, e-mail ou chave '
        'aleatória',
      ),
      findsOneWidget,
    );
    expect(banco.vaquinhas, isEmpty);
  });
}
