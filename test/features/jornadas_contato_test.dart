import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

/// "Escolher da agenda" no formulário de participante (RF-15, RNF-22).
void main() {
  late BancoFalso banco;
  late ContatosGatewayFalso agenda;

  setUp(() async {
    agenda = ContatosGatewayFalso(
      contato: (
        nome: 'Ana Lima',
        telefones: [(numero: '+55 11 98765-4321', celular: true)],
      ),
    );
    banco = await configurarComFakes(contatos: agenda)
      ..semear(v: [vaquinhaDeTeste(recorrencia: CalendarDate(2026, 11, 23))]);
  });
  tearDown(() => banco.fechar());

  Future<void> abrir(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(412, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: '/vaquinhas/v1/participantes/novo',
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.tap(find.text(texto).last);
    await tester.pumpAndSettle();
  }

  String campo(WidgetTester tester, int i) =>
      tester.widget<TextField>(find.byType(TextField).at(i)).controller!.text;

  testWidgets('explica, pede a permissão e preenche nome e telefone', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, 'Escolher da agenda');
    expect(
      find.textContaining('o Android vai pedir permissão'),
      findsOneWidget,
    );
    await tocar(tester, 'Continuar');
    expect(agenda.pedidos, 1);
    expect(campo(tester, 0), 'Ana Lima');
    expect(campo(tester, 1), '(11) 98765-4321');

    await tocar(tester, 'Salvar participante');
    expect(banco.participantes.values.single.nome, 'Ana Lima');
  });

  testWidgets('contato sem nome não apaga o nome digitado', (tester) async {
    agenda
      ..acesso = true
      ..contato = (
        nome: '',
        telefones: [(numero: '11912345678', celular: true)],
      );
    await abrir(tester);
    await tester.enterText(find.byType(TextField).first, 'Ana');
    await tocar(tester, 'Escolher da agenda');
    expect(campo(tester, 0), 'Ana');
    expect(campo(tester, 1), '(11) 91234-5678');
  });

  testWidgets('"Agora não" não pede nada', (tester) async {
    await abrir(tester);
    await tocar(tester, 'Escolher da agenda');
    await tocar(tester, 'Agora não');
    expect(agenda.pedidos, 0);
    expect(campo(tester, 0), isEmpty);
  });

  testWidgets('com acesso dado, abre a agenda direto', (tester) async {
    agenda.acesso = true;
    await abrir(tester);
    await tocar(tester, 'Escolher da agenda');
    expect(find.text('Continuar'), findsNothing);
    expect(campo(tester, 0), 'Ana Lima');
  });

  testWidgets('permissão negada: aviso e o formulário segue manual', (
    tester,
  ) async {
    agenda.negar = true;
    await abrir(tester);
    await tocar(tester, 'Escolher da agenda');
    await tocar(tester, 'Continuar');
    expect(
      find.text('Sem acesso à agenda. Digite o nome e o telefone.'),
      findsOneWidget,
    );
    expect(campo(tester, 0), isEmpty);
  });
}
