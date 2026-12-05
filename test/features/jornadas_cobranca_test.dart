import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/cobranca/domain/entities/mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Jornadas da fase 5 na cobrança: em sequência, resumo e modelo.
///
/// Hoje é quarta, 02/12/2026; a semana atual vai de 30/11 a 06/12.
void main() {
  late BancoFalso banco;
  late CobrancaGatewayFalso whatsapp;
  late CompartilhamentoGatewayFalso compartilhado;

  Future<void> preparar({CanalCobranca canal = CanalCobranca.whatsapp}) async {
    whatsapp = CobrancaGatewayFalso(canal: canal);
    compartilhado = CompartilhamentoGatewayFalso();
    banco =
        await configurarComFakes(
            cobranca: whatsapp,
            compartilhamento: compartilhado,
          )
          ..semear(
            v: [
              vaquinhaDeTeste(
                recorrencia: d(2026, 11, 23),
                valor: const Money(1000),
              ),
            ],
            p: [
              participanteDeTeste(),
              participanteDeTeste(
                id: 'p2',
                nome: 'João Lima',
                fone: '11912345678',
              ),
              participanteDeTeste(id: 'p3', nome: 'Ana', fone: '11955554444'),
            ],
          );
  }

  setUp(preparar);
  tearDown(() => banco.fechar());

  Future<void> abrir(WidgetTester tester, String local) async {
    tester.view
      ..physicalSize = const Size(412, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: local,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(VaquinhaFacilApp(router: router));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Finder texto(String t) => find.text(t).last;

  group('Cobrar todos (RF-33)', () {
    testWidgets('do Detalhe: abre, avança, pula e termina', (tester) async {
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, texto('Cobrar todos (3)'));
      expect(find.text('Cobrar quem falta'), findsOneWidget);
      expect(find.text('1 de 3'), findsOneWidget);
      expect(find.textContaining('Olá, Ana!'), findsOneWidget);

      await tocar(tester, texto('Abrir WhatsApp de Ana'));
      expect(whatsapp.enviados.single.$2, startsWith('Olá, Ana!'));
      expect(find.text('Próximo: João Lima'), findsOneWidget);
      await tocar(tester, texto('Abrir de novo'));
      expect(whatsapp.enviados, hasLength(2));

      await tocar(tester, texto('Próximo: João Lima'));
      expect(find.text('2 de 3'), findsOneWidget);
      await tocar(tester, texto('Pular João Lima'));
      expect(find.text('Pulado'), findsOneWidget);
      expect(find.text('Aberto'), findsOneWidget);

      await tocar(tester, texto('Abrir WhatsApp de Maria Souza'));
      await tocar(tester, texto('Terminar'));
      expect(
        find.text('Pronto! Você abriu a cobrança de 2 pessoas.'),
        findsOneWidget,
      );
      await tocar(tester, texto('Voltar para a vaquinha'));
      expect(find.text('Falta pagar (3)'), findsOneWidget);
    });

    testWidgets('sem WhatsApp, avisa e segue a sequência', (tester) async {
      await preparar(canal: CanalCobranca.compartilhamento);
      await abrir(tester, '/vaquinhas/v1/cobrar');
      await tocar(tester, texto('Abrir WhatsApp de Ana'));
      expect(
        find.text(
          'O WhatsApp não foi encontrado. Escolha outro app para enviar '
          'a mensagem.',
        ),
        findsOneWidget,
      );
      expect(find.text('Próximo: João Lima'), findsOneWidget);
    });

    testWidgets('a fila não muda se alguém pagar no meio', (tester) async {
      await abrir(tester, '/vaquinhas/v1/cobrar');
      banco.semear(g: [pagamentoDeTeste(participanteId: 'p2', numero: 2)]);
      await tester.pumpAndSettle();
      expect(find.text('1 de 3'), findsOneWidget);
    });

    testWidgets('só uma pessoa: frase no singular', (tester) async {
      banco.semear(
        g: [
          pagamentoDeTeste(participanteId: 'p2', numero: 2),
          pagamentoDeTeste(id: 'g2', participanteId: 'p3', numero: 2),
        ],
      );
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, texto('Cobrar todos (1)'));
      await tocar(tester, texto('Abrir WhatsApp de Maria Souza'));
      await tocar(tester, texto('Terminar'));
      expect(
        find.text('Pronto! Você abriu a cobrança de 1 pessoa.'),
        findsOneWidget,
      );
    });

    testWidgets('ninguém pendente: sem "Cobrar todos"', (tester) async {
      banco.semear(
        g: [
          pagamentoDeTeste(numero: 2),
          pagamentoDeTeste(id: 'g2', participanteId: 'p2', numero: 2),
          pagamentoDeTeste(id: 'g3', participanteId: 'p3', numero: 2),
        ],
      );
      await abrir(tester, '/vaquinhas/v1');
      expect(find.textContaining('Cobrar todos'), findsNothing);

      await abrir(tester, '/vaquinhas/v1/cobrar');
      expect(find.text('Ninguém falta pagar nesta semana.'), findsOneWidget);
    });
  });

  testWidgets('"Compartilhar resumo" manda o texto do período (RF-31)', (
    tester,
  ) async {
    banco.semear(g: [pagamentoDeTeste(numero: 2, data: d(2026, 12, 1))]);
    await abrir(tester, '/vaquinhas/v1');
    await tocar(tester, texto('Compartilhar resumo'));
    expect(
      compartilhado.textos.single,
      'Oferta da igreja\n'
      'Semana de 30/11 a 06/12\n'
      '\n'
      '1 de 3 pagaram\n'
      '\n'
      'Falta pagar:\n'
      'Ana\n'
      'João Lima\n'
      '\n'
      'Já pagaram:\n'
      'Maria Souza (01/12)',
    );
  });

  group('Mensagem de cobrança (RF-34)', () {
    testWidgets('insere campo, mostra a prévia e salva', (tester) async {
      await abrir(tester, '/vaquinhas/v1/mensagem');
      final campo = find.byType(TextField);
      expect(
        tester.widget<TextField>(campo).controller!.text,
        MensagemCobranca.padraoSemanal,
      );
      expect(find.text('Voltar ao texto padrão'), findsNothing);

      await tester.enterText(campo, 'Oi ');
      await tocar(tester, texto('Nome'));
      expect(tester.widget<TextField>(campo).controller!.text, 'Oi {nome}');

      await tocar(tester, texto('Ver como fica'));
      expect(find.text('Como Ana vai receber:'), findsOneWidget);
      expect(find.text('Oi Ana'), findsOneWidget);

      await tocar(tester, texto('Salvar mensagem'));
      expect(banco.vaquinhas['v1']!.modeloMensagem, 'Oi {nome}');
      expect(find.text('Alterações salvas.'), findsOneWidget);
    });

    testWidgets('voltar ao padrão pede confirmação', (tester) async {
      banco.semear(
        v: [
          vaquinhaDeTeste(recorrencia: d(2026, 11, 23))
              .copyWith(modeloMensagem: () => 'Oi {nome}'),
        ],
      );
      await abrir(tester, '/vaquinhas/v1/mensagem');
      await tocar(tester, texto('Voltar ao texto padrão'));
      expect(find.text('Voltar ao texto padrão?'), findsOneWidget);
      await tocar(tester, texto('Voltar ao texto padrão'));
      final campo = tester.widget<TextField>(find.byType(TextField));
      expect(campo.controller!.text, MensagemCobranca.padraoSemanal);

      await tocar(tester, texto('Salvar mensagem'));
      expect(banco.vaquinhas['v1']!.modeloMensagem, isNull);
    });

    testWidgets('período único troca "Semana" por "Prazo"', (tester) async {
      banco.semear(v: [vaquinhaDeTeste(id: 'v2')]);
      await abrir(tester, '/vaquinhas/v2/mensagem');
      expect(find.text('Prazo'), findsOneWidget);
      expect(find.text('Semana'), findsNothing);
      await tocar(tester, texto('Ver como fica'));
      expect(find.text('Como Maria vai receber:'), findsOneWidget);
    });

    testWidgets('sair com mudança pergunta antes', (tester) async {
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, find.text('Editar').first);
      await tocar(tester, texto('Mensagem de cobrança'));
      await tester.enterText(find.byType(TextField), 'Oi');
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Voltar').first);
      expect(find.text('Sair sem salvar?'), findsOneWidget);
      await tocar(tester, texto('Sair sem salvar'));
      expect(banco.vaquinhas['v1']!.modeloMensagem, isNull);
    });
  });
}
