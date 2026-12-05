import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/shared/ui/resumo_periodo_card.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

/// Foco depois de marcar e de desfazer pagamento (Design 7.2).
void main() {
  late BancoFalso banco;

  setUp(() async {
    banco = await configurarComFakes()
      ..semear(
        v: [vaquinhaDeTeste(recorrencia: CalendarDate(2026, 11, 23))],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', nome: 'Ana', fone: '11912345678'),
        ],
      );
  });
  tearDown(() => banco.fechar());

  Future<void> abrir(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(412, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: '/vaquinhas/v1',
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router));
    await tester.pumpAndSettle();
  }

  Future<void> marcar(WidgetTester tester, String nome) async {
    await tester.tap(find.bySemanticsLabel(RegExp('Marcar .*$nome')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar pagamento').last);
    await tester.pumpAndSettle();
  }

  bool focado(WidgetTester tester, Finder alvo) =>
      Focus.of(tester.element(alvo)).hasPrimaryFocus;

  testWidgets('sem ninguém faltando, o foco vai para o resumo', (tester) async {
    await abrir(tester);
    await marcar(tester, 'Ana');
    expect(focado(tester, find.text('Marcar como pago')), isTrue);
    await marcar(tester, 'Maria Souza');
    final resumo = find.descendant(
      of: find.byType(ResumoPeriodoCard),
      matching: find.byType(Card),
    );
    expect(focado(tester, resumo), isTrue);
  });

  testWidgets('ao desfazer, o foco volta para a pessoa', (tester) async {
    await abrir(tester);
    await marcar(tester, 'Ana');
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    final botao = find.descendant(
      of: find.ancestor(
        of: find.text('Ana'),
        matching: find.byWidgetPredicate(
          (w) => w is Padding && w.padding == const EdgeInsets.only(bottom: 8),
        ),
      ),
      matching: find.text('Marcar como pago'),
    );
    expect(focado(tester, botao), isTrue);
  });
}
