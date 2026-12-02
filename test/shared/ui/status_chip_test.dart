import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/shared/ui/status_chip.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

void main() {
  final casos = {
    SituacaoPagamento.pago: ('Pago', Icons.check_circle_rounded),
    SituacaoPagamento.pendente: ('Pendente', Icons.schedule_rounded),
    SituacaoPagamento.atrasado: ('Atrasado', Icons.error_rounded),
  };

  for (final MapEntry(key: situacao, value: (palavra, icone))
      in casos.entries) {
    testWidgets('$situacao mostra ícone e "$palavra"', (tester) async {
      await tester.pumpComTema(StatusChip(situacao));
      expect(find.text(palavra), findsOneWidget);
      expect(find.byIcon(icone), findsOneWidget);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }

  testWidgets('"Encerrada" usa o cadeado', (tester) async {
    await tester.pumpComTema(const StatusChip.encerrada());
    expect(find.text('Encerrada'), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
  });

  testWidgets('o TalkBack lê só a palavra e o selo não é tocável', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpComTema(
      const MergeSemantics(child: StatusChip(SituacaoPagamento.atrasado)),
    );
    expect(
      tester.getSemantics(find.byType(StatusChip)),
      matchesSemantics(label: 'Atrasado'),
    );
    semantica.dispose();
  });

  testGolden(
    'status_chip',
    () => const Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        StatusChip(SituacaoPagamento.pago),
        StatusChip(SituacaoPagamento.pendente),
        StatusChip(SituacaoPagamento.atrasado),
        StatusChip.encerrada(),
      ],
    ),
  );
}
