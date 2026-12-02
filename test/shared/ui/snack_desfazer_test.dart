import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/shared/ui/snack_desfazer.dart';

import '../../helpers/pump_app.dart';

Future<void> mostrar(WidgetTester tester, String mensagem) async {
  await tester.tap(find.text('mostrar $mensagem'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

Widget botoes(Map<String, VoidCallback> acoes) => Builder(
  builder: (context) => Column(
    children: [
      for (final MapEntry(key: mensagem, value: acao) in acoes.entries)
        TextButton(
          onPressed: () => mostrarSnackDesfazer(
            context,
            mensagem: mensagem,
            onDesfazer: acao,
          ),
          child: Text('mostrar $mensagem'),
        ),
    ],
  ),
);

void main() {
  testWidgets('mostra a mensagem e "Desfazer" chama a ação', (tester) async {
    var desfez = false;
    await tester.pumpComTema(
      botoes({'Pagamento de Maria marcado.': () => desfez = true}),
    );
    await mostrar(tester, 'Pagamento de Maria marcado.');
    expect(find.text('Pagamento de Maria marcado.'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(desfez, isTrue);
  });

  testWidgets('fica 10 s na tela e some depois', (tester) async {
    await tester.pumpComTema(botoes({'Vaquinha salva.': () {}}));
    await mostrar(tester, 'Vaquinha salva.');
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.duration, const Duration(seconds: 10));

    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Vaquinha salva.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Vaquinha salva.'), findsNothing);
  });

  testWidgets('a nova snackbar substitui a anterior', (tester) async {
    await tester.pumpComTema(botoes({'Primeira.': () {}, 'Segunda.': () {}}));
    await mostrar(tester, 'Primeira.');
    await mostrar(tester, 'Segunda.');
    await tester.pumpAndSettle();
    expect(find.text('Primeira.'), findsNothing);
    expect(find.text('Segunda.'), findsOneWidget);
  });
}
