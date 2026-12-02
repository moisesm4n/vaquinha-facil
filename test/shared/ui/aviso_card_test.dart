import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/shared/ui/aviso_card.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

void main() {
  testWidgets('mostra o texto e o botão opcional', (tester) async {
    var tocou = false;
    await tester.pumpComTema(
      AvisoCard(
        texto: 'Esta vaquinha foi encerrada em 30/11/2026.',
        tipo: TipoAviso.atencao,
        rotuloAcao: 'Reabrir vaquinha',
        onAcao: () => tocou = true,
      ),
    );
    expect(
      find.text('Esta vaquinha foi encerrada em 30/11/2026.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.warning_rounded), findsOneWidget);

    await tester.tap(find.text('Reabrir vaquinha'));
    expect(tocou, isTrue);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('sem ação não mostra botão; ícone segue o tipo', (tester) async {
    await tester.pumpComTema(
      const AvisoCard(texto: 'Limite atingido.', tipo: TipoAviso.erro),
    );
    expect(find.byType(TextButton), findsNothing);
    expect(find.byIcon(Icons.error_rounded), findsOneWidget);
  });

  testGolden(
    'aviso_card',
    () => Column(
      children: [
        const AvisoCard(
          texto:
              'Não dá para mudar a data de início porque já há '
              'pagamentos marcados.',
          icone: Icons.lock_rounded,
        ),
        const SizedBox(height: 16),
        AvisoCard(
          texto: 'Esta vaquinha foi encerrada em 30/11/2026.',
          tipo: TipoAviso.atencao,
          rotuloAcao: 'Reabrir vaquinha',
          onAcao: () {},
        ),
        const SizedBox(height: 16),
        const AvisoCard(
          texto: 'Esta vaquinha já tem 20 participantes, o limite máximo.',
          tipo: TipoAviso.erro,
        ),
      ],
    ),
  );
}
