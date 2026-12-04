import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/shared/ui/campo_data.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

void main() {
  testWidgets('mostra a data e escolhe outra no calendário', (tester) async {
    CalendarDate? escolhida;
    await tester.pumpComTema(
      CampoData(
        rotulo: 'Data de fim',
        valor: d(2026, 12, 10),
        primeiraData: d(2026, 12, 1),
        ultimaData: d(2026, 12, 31),
        onChanged: (v) => escolhida = v,
      ),
      tela: const Size(412, 800),
    );
    expect(find.text('10/12/2026'), findsOneWidget);
    await tester.tap(find.text('10/12/2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(escolhida, d(2026, 12, 15));
  });

  testWidgets('opcional: "Escolher data" e "Tirar data"', (tester) async {
    CalendarDate? valor = d(2026, 12, 10);
    var chamado = false;
    await tester.pumpComTema(
      CampoData(
        rotulo: 'Data de fim',
        valor: valor,
        opcional: true,
        primeiraData: d(2026, 12, 1),
        ultimaData: d(2026, 12, 31),
        onChanged: (v) {
          chamado = true;
          valor = v;
        },
      ),
    );
    expect(find.text('Data de fim (opcional)'), findsOneWidget);
    await tester.tap(find.text('Tirar data'));
    expect(chamado, isTrue);
    expect(valor, isNull);

    await tester.pumpComTema(
      CampoData(
        rotulo: 'Data de fim',
        valor: null,
        opcional: true,
        primeiraData: d(2026, 12, 1),
        ultimaData: d(2026, 12, 31),
        onChanged: (_) {},
      ),
    );
    expect(find.text('Escolher data'), findsOneWidget);
    expect(find.text('Tirar data'), findsNothing);
  });

  testWidgets('bloqueado: cadeado, aviso e não abre o calendário (RN-05)', (
    tester,
  ) async {
    await tester.pumpComTema(
      CampoData(
        rotulo: 'Primeira semana começa em',
        valor: d(2026, 11, 2),
        primeiraData: d(2026, 1, 1),
        ultimaData: d(2027, 1, 1),
        bloqueado: true,
        aviso: 'Não dá para mudar a data de início.',
        onChanged: (_) {},
      ),
    );
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    expect(find.text('Não dá para mudar a data de início.'), findsOneWidget);
    await tester.tap(find.text('02/11/2026'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
  });

  testWidgets('erro abaixo do campo', (tester) async {
    await tester.pumpComTema(
      CampoData(
        rotulo: 'Data de fim',
        valor: d(2026, 12, 2),
        primeiraData: d(2026, 1, 1),
        ultimaData: d(2027, 1, 1),
        erro: 'A data de fim deve ser depois do início',
        onChanged: (_) {},
      ),
    );
    expect(
      find.text('A data de fim deve ser depois do início'),
      findsOneWidget,
    );
  });

  testGolden(
    'campo_data',
    () => CampoData(
      rotulo: 'Data de fim',
      valor: d(2026, 12, 24),
      opcional: true,
      ajuda: 'Deixe em branco se não tiver fim.',
      primeiraData: d(2026, 1, 1),
      ultimaData: d(2027, 1, 1),
      onChanged: (_) {},
    ),
  );
}
