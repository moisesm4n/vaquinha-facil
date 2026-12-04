import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/shared/ui/seletor_data_pagamento.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  final hoje = d(2026, 12, 1);
  final primeira = d(2026, 11, 1);

  Widget seletor(CalendarDate data, ValueChanged<CalendarDate> onChanged) =>
      SeletorDataPagamento(
        data: data,
        hoje: hoje,
        primeiraData: primeira,
        onChanged: onChanged,
      );

  testWidgets('hoje: sem "Dia seguinte" e leitura por extenso (Design 7.1)', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    CalendarDate? escolhida;
    await tester.pumpComTema(seletor(hoje, (x) => escolhida = x));
    expect(find.text('Hoje, terça, 01/12/2026'), findsOneWidget);
    expect(find.text('Dia seguinte'), findsNothing);
    expect(
      find.bySemanticsLabel(
        'Data do pagamento: hoje, terça-feira, 1 de dezembro de 2026',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Dia anterior'));
    expect(escolhida, d(2026, 11, 30));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantica.dispose();
  });

  testWidgets('outro dia: nome do dia e "Dia seguinte"', (tester) async {
    CalendarDate? escolhida;
    await tester.pumpComTema(seletor(d(2026, 11, 30), (x) => escolhida = x));
    expect(find.text('Segunda, 30/11/2026'), findsOneWidget);
    await tester.tap(find.text('Dia seguinte'));
    expect(escolhida, hoje);
  });

  testWidgets('no primeiro dia aceito, "Dia anterior" fica desligado', (
    tester,
  ) async {
    await tester.pumpComTema(seletor(primeira, (_) => fail('não muda')));
    final anterior = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Dia anterior'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    expect(anterior.onPressed, isNull);
  });

  testWidgets('o calendário termina em hoje (RN-11)', (tester) async {
    CalendarDate? escolhida;
    await tester.pumpComTema(
      seletor(hoje, (x) => escolhida = x),
      tela: const Size(800, 1200),
    );
    await tester.tap(find.text('Escolher no calendário'));
    await tester.pumpAndSettle();
    final picker = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(picker.lastDate, DateTime(2026, 12));
    // 25/12 fica desligado por ser futuro; volta a novembro.
    await tester.tap(find.text('25'));
    await tester.pump();
    expect(find.text('OK'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25'));
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(escolhida, d(2026, 11, 25));
  });

  testWidgets('erro aparece abaixo da data', (tester) async {
    await tester.pumpComTema(
      SeletorDataPagamento(
        data: hoje,
        hoje: hoje,
        primeiraData: primeira,
        onChanged: (_) {},
        erro: 'Escolha hoje ou um dia que já passou',
      ),
    );
    expect(find.text('Escolha hoje ou um dia que já passou'), findsOneWidget);
  });

  testGolden(
    'seletor_data_pagamento',
    () => Column(
      spacing: 16,
      children: [seletor(hoje, (_) {}), seletor(d(2026, 11, 30), (_) {})],
    ),
  );
}
