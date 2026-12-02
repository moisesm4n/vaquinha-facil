import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/shared/ui/secao_cabecalho.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

void main() {
  testWidgets('o título é lido como cabeçalho', (tester) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpComTema(const SecaoCabecalho(titulo: 'Falta pagar (5)'));
    expect(
      tester.getSemantics(find.text('Falta pagar (5)')),
      matchesSemantics(label: 'Falta pagar (5)', isHeader: true),
    );
    semantica.dispose();
  });

  testWidgets('a ação desce de linha quando não cabe ao lado', (tester) async {
    await tester.pumpComTema(
      SecaoCabecalho(
        titulo: 'Falta pagar (12)',
        acao: OutlinedButton(
          onPressed: () {},
          child: const Text('Cobrar todos (12)'),
        ),
      ),
      escalaSistema: 2,
    );
    final titulo = tester.getRect(find.text('Falta pagar (12)'));
    final acao = tester.getRect(find.byType(OutlinedButton));
    expect(acao.top, greaterThanOrEqualTo(titulo.bottom));
  });

  testGolden(
    'secao_cabecalho',
    () => SecaoCabecalho(
      titulo: 'Falta pagar (5)',
      acao: OutlinedButton(
        onPressed: () {},
        child: const Text('Cobrar todos (5)'),
      ),
    ),
  );
}
