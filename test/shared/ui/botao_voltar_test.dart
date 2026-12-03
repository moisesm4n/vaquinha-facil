import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/shared/ui/botao_voltar.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

void main() {
  testWidgets('mostra seta e "Voltar" e chama a ação', (tester) async {
    var tocou = false;
    await tester.pumpComTema(BotaoVoltar(onPressed: () => tocou = true));
    expect(find.text('Voltar'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    await tester.tap(find.byType(BotaoVoltar));
    expect(tocou, isTrue);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('sem ação, fecha a tela atual', (tester) async {
    await tester.pumpComTema(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(
                body: Column(children: [BotaoVoltar(), Text('segunda')]),
              ),
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('segunda'), findsOneWidget);

    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('segunda'), findsNothing);
  });

  testGolden('botao_voltar', () => BotaoVoltar(onPressed: () {}));
}
