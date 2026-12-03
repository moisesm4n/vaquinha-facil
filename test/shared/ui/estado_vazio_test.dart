import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

EstadoVazio vazio({VoidCallback? onAcao}) => EstadoVazio(
  icone: Icons.savings_rounded,
  titulo: 'Você ainda não tem vaquinhas',
  texto: 'Crie a primeira para começar a marcar quem pagou.',
  rotuloAcao: 'Criar minha primeira vaquinha',
  onAcao: onAcao ?? () {},
);

void main() {
  testWidgets('título é cabeçalho e o botão chama a ação', (tester) async {
    final semantica = tester.ensureSemantics();
    var tocou = false;
    await tester.pumpComTema(vazio(onAcao: () => tocou = true));
    expect(
      tester.getSemantics(find.text('Você ainda não tem vaquinhas')),
      matchesSemantics(label: 'Você ainda não tem vaquinhas', isHeader: true),
    );

    await tester.tap(find.text('Criar minha primeira vaquinha'));
    expect(tocou, isTrue);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantica.dispose();
  });

  testWidgets('sem ação não mostra botão', (tester) async {
    await tester.pumpComTema(
      const EstadoVazio(
        icone: Icons.group_rounded,
        titulo: 'Ninguém na vaquinha ainda',
        texto: 'Adicione as pessoas que vão contribuir.',
      ),
    );
    expect(find.byType(FilledButton), findsNothing);
  });

  testGolden('estado_vazio', vazio);
}
