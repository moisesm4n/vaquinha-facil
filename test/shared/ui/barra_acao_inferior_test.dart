import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/shared/ui/barra_acao_inferior.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

void main() {
  testWidgets('botão em largura total que chama a ação', (tester) async {
    var tocou = false;
    await tester.pumpComTema(
      Align(
        alignment: Alignment.bottomCenter,
        child: BarraAcaoInferior(
          rotulo: 'Nova vaquinha',
          icone: Icons.add_rounded,
          onPressed: () => tocou = true,
        ),
      ),
    );
    final botao = tester.getSize(find.byType(FilledButton));
    expect(botao.width, larguraMinima - 32);
    expect(botao.height, greaterThanOrEqualTo(56));

    await tester.tap(find.text('Nova vaquinha'));
    expect(tocou, isTrue);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('funciona sem ícone', (tester) async {
    await tester.pumpComTema(
      BarraAcaoInferior(rotulo: 'Salvar vaquinha', onPressed: () {}),
    );
    expect(find.text('Salvar vaquinha'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testGolden(
    'barra_acao_inferior',
    () => BarraAcaoInferior(
      rotulo: 'Criar minha primeira vaquinha',
      icone: Icons.add_rounded,
      onPressed: () {},
    ),
  );
}
