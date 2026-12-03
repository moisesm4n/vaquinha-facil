import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/shared/ui/campo_formulario.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

void main() {
  testWidgets('rótulo fixo acima do campo e texto digitado', (tester) async {
    String? digitado;
    await tester.pumpComTema(
      CampoFormulario(rotulo: 'Nome', onChanged: (t) => digitado = t),
    );
    final rotulo = tester.getRect(find.text('Nome'));
    final campo = tester.getRect(find.byType(TextField));
    expect(rotulo.bottom, lessThanOrEqualTo(campo.top));
    expect(campo.height, greaterThanOrEqualTo(56));

    await tester.enterText(find.byType(TextField), 'Maria');
    expect(digitado, 'Maria');
  });

  testWidgets('campo opcional diz "(opcional)" no rótulo', (tester) async {
    await tester.pumpComTema(
      const CampoFormulario(rotulo: 'Chave Pix', opcional: true),
    );
    expect(find.text('Chave Pix (opcional)'), findsOneWidget);
  });

  testWidgets('o TalkBack lê o rótulo como nome do campo', (tester) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpComTema(const CampoFormulario(rotulo: 'Telefone com DDD'));
    expect(find.bySemanticsLabel(RegExp('Telefone com DDD')), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('erro aparece abaixo com ícone e é lido como "Erro:"', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpComTema(
      const CampoFormulario(
        rotulo: 'Telefone com DDD',
        erro: 'Telefone incompleto. Inclua o DDD.',
      ),
    );
    final erro = tester.getRect(
      find.text('Telefone incompleto. Inclua o DDD.'),
    );
    expect(erro.top, greaterThan(tester.getRect(find.byType(TextField)).top));
    expect(find.byIcon(Icons.error_rounded), findsOneWidget);
    expect(
      find.bySemanticsLabel('Erro: Telefone incompleto. Inclua o DDD.'),
      findsOneWidget,
    );
    semantica.dispose();
  });

  testWidgets('a ajuda aparece abaixo do campo', (tester) async {
    await tester.pumpComTema(
      const CampoFormulario(
        rotulo: 'Data de fim',
        ajuda: 'Deixe em branco se não tiver fim.',
      ),
    );
    expect(find.text('Deixe em branco se não tiver fim.'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testGolden(
    'campo_formulario',
    () => const Column(
      children: [
        CampoFormulario(
          rotulo: 'Nome da vaquinha',
          dica: 'Ex.: Oferta da igreja',
        ),
        SizedBox(height: 16),
        CampoFormulario(
          rotulo: 'Telefone com DDD',
          erro: 'Telefone incompleto. Inclua o DDD.',
        ),
        SizedBox(height: 16),
        CampoFormulario(
          rotulo: 'Data de fim',
          opcional: true,
          ajuda: 'Deixe em branco se não tiver fim.',
        ),
      ],
    ),
  );
}
