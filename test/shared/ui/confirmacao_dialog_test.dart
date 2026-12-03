import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/shared/ui/confirmacao_dialog.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

Future<bool> abrirEResponder(
  WidgetTester tester,
  Future<void> Function() acao,
) async {
  bool? resultado;
  await tester.pumpComTema(
    Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          resultado = await confirmar(
            context,
            titulo: 'Remover Maria da vaquinha?',
            texto: 'Maria não será cobrada nas próximas semanas.',
            rotuloConfirmar: 'Remover',
            destrutivo: true,
          );
        },
        child: const Text('abrir'),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  await acao();
  await tester.pumpAndSettle();
  return resultado!;
}

void main() {
  testWidgets('a ação devolve true', (tester) async {
    final r = await abrirEResponder(
      tester,
      () => tester.tap(find.text('Remover')),
    );
    expect(r, isTrue);
  });

  testWidgets('"Cancelar" devolve false', (tester) async {
    final r = await abrirEResponder(
      tester,
      () => tester.tap(find.text('Cancelar')),
    );
    expect(r, isFalse);
  });

  testWidgets('tocar fora conta como cancelar', (tester) async {
    final r = await abrirEResponder(
      tester,
      () => tester.tapAt(const Offset(4, 4)),
    );
    expect(r, isFalse);
  });

  testWidgets('ação por cima, "Cancelar" embaixo, foco em "Cancelar"', (
    tester,
  ) async {
    await abrirEResponder(tester, () async {
      final acao = tester.getRect(find.text('Remover'));
      final cancelar = tester.getRect(find.text('Cancelar'));
      expect(acao.top, lessThan(cancelar.top));

      final botaoCancelar = find.ancestor(
        of: find.text('Cancelar'),
        matching: find.byType(TextButton),
      );
      expect(Focus.of(tester.element(find.text('Cancelar'))).hasFocus, isTrue);
      expect(tester.widget<TextButton>(botaoCancelar).autofocus, isTrue);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text('Cancelar'));
    });
  });

  testWidgets('a ação destrutiva fica vermelha', (tester) async {
    await abrirEResponder(tester, () async {
      final botao = tester.widget<FilledButton>(find.byType(FilledButton));
      final cor = botao.style?.backgroundColor?.resolve({});
      expect(cor, const Color(0xFFB3261E));
      await tester.tap(find.text('Cancelar'));
    });
  });

  testGolden(
    'confirmacao_dialog',
    () => const ConfirmacaoDialog(
      titulo: 'Apagar a vaquinha Oferta da igreja e todos os pagamentos?',
      texto: 'Isso não pode ser desfeito.',
      rotuloConfirmar: 'Apagar',
      destrutivo: true,
    ),
  );
}
