import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/presentation/pages/participante_historico_page.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/pages/relatorio_geral_page.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/pages/relatorios_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

Pagamento pago(String quem, int numero, {Money? valor}) => Pagamento(
  id: '$quem-$numero',
  participanteId: quem,
  numeroPeriodo: numero,
  dataPagamento: d(2026, 11, 2),
  registradoEm: DateTime.utc(2026, 11, 2, 12),
  valor: valor,
);

/// Relatório geral da vaquinha, aberto pelo Detalhe (RF-38, Design 5.11).
void main() {
  late BancoFalso banco;

  // Semanas a partir de 02/11/2026; hoje (02/12) está na 5ª.
  Future<void> preparar({Vaquinha? vaquinha}) async {
    banco = await configurarComFakes()
      ..semear(
        v: [
          vaquinha ??
              vaquinhaDeTeste(
                recorrencia: d(2026, 11, 2),
                valor: const Money(1000),
              ),
        ],
        p: [
          participanteDeTeste(nome: 'Maria'),
          participanteDeTeste(id: 'p2', nome: 'Ana', fone: '11912345678'),
          participanteDeTeste(
            id: 'p3',
            nome: 'Zé',
            fone: '11912345679',
            saida: d(2026, 11, 10),
          ),
        ],
        g: [
          pago('p1', 1, valor: const Money(1500)),
          pago('p1', 2),
          pago('p3', 1),
        ],
      );
  }

  tearDown(() => banco.fechar());

  Future<void> abrir(
    WidgetTester tester, {
    String local = '/vaquinhas/v1/relatorio',
    Size tela = const Size(412, 3000),
    TamanhoTexto tamanho = TamanhoTexto.normal,
  }) async {
    tester.view
      ..physicalSize = tela
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: local,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router, tamanho: tamanho));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('o Início abre Relatórios, que abre o da vaquinha', (
    tester,
  ) async {
    await preparar();
    banco.semear(
      v: [
        vaquinhaDeTeste(
          id: 'v2',
          titulo: 'Rifa antiga',
          encerradaEm: d(2026, 11, 20),
        ),
      ],
    );
    await abrir(tester, local: '/');
    await tocar(tester, find.text('Relatórios'));
    expect(find.byType(RelatoriosPage), findsOneWidget);
    expect(find.text('Ativas (1)'), findsOneWidget);
    expect(find.text('Encerradas (1)'), findsOneWidget);
    expect(find.text('Rifa antiga'), findsOneWidget);
    await tocar(tester, find.text('Oferta da igreja'));
    expect(find.byType(RelatorioGeralPage), findsOneWidget);
    expect(find.text(r'Arrecadado até hoje: R$ 35,00'), findsOneWidget);
    // Voltar leva de novo à escolha da vaquinha.
    await tocar(tester, find.text('Voltar'));
    expect(find.byType(RelatoriosPage), findsOneWidget);
  });

  testWidgets('o relatório saiu do Detalhe', (tester) async {
    await preparar();
    await abrir(tester, local: '/vaquinhas/v1');
    expect(find.text('Relatório geral'), findsNothing);
    expect(find.text('Compartilhar resumo'), findsOneWidget);
  });

  testWidgets('sem vaquinhas, o Início não mostra Relatórios', (tester) async {
    banco = await configurarComFakes();
    await abrir(tester, local: '/');
    expect(find.text('Relatórios'), findsNothing);
    await abrir(tester, local: '/relatorios');
    expect(find.text('Você ainda não tem vaquinhas'), findsOneWidget);
  });

  testWidgets('mostra o total da vaquinha e quanto falta', (tester) async {
    await preparar();
    await abrir(tester);
    expect(find.text('Oferta da igreja'), findsOneWidget);
    expect(find.text(r'Arrecadado até hoje: R$ 35,00'), findsOneWidget);
    // Maria deve R\$ 25,00, Ana R\$ 50,00 e Zé R\$ 10,00 (RN-21).
    expect(find.text(r'Falta: R$ 85,00'), findsOneWidget);
    expect(find.text('5 semanas até hoje'), findsOneWidget);
    expect(find.text('Quanto cada um pagou (3)'), findsOneWidget);
  });

  testWidgets('cada pessoa: total, semanas pagas e o que falta', (
    tester,
  ) async {
    await preparar();
    await abrir(tester);
    // Sem valor anotado, a semana 2 conta o valor por pessoa; os R\$ 5,00 a
    // mais da semana 1 abatem a semana 3 (RN-21).
    expect(find.text(r'Pagou R$ 25,00'), findsOneWidget);
    expect(find.text('2 de 5 semanas pagas'), findsOneWidget);
    expect(find.text(r'Falta: R$ 25,00'), findsOneWidget);
    // Quem saiu continua, com a data de saída.
    expect(find.text('1 de 2 semanas pagas'), findsOneWidget);
    expect(find.text('Saiu em 10/11/2026'), findsOneWidget);
    expect(find.text(r'Pagou R$ 0,00'), findsOneWidget);
  });

  testWidgets('quem pagou mais vem primeiro', (tester) async {
    await preparar();
    await abrir(tester);
    double y(String nome) => tester.getTopLeft(find.text(nome)).dy;
    expect(y('Maria'), lessThan(y('Zé')));
    expect(y('Zé'), lessThan(y('Ana')));
  });

  testWidgets('tocar na pessoa abre o histórico dela', (tester) async {
    await preparar();
    await abrir(tester);
    await tocar(tester, find.text('Ana'));
    final historico = tester.widget<ParticipanteHistoricoPage>(
      find.byType(ParticipanteHistoricoPage),
    );
    expect(historico.participanteId, 'p2');
  });

  testWidgets('sem valor nenhum, mostra só as semanas', (tester) async {
    await preparar(vaquinha: vaquinhaDeTeste(recorrencia: d(2026, 11, 2)));
    // O pagamento com valor anotado faria aparecer os valores.
    banco.pagamentos.remove('p1-1');
    await abrir(tester);
    expect(find.textContaining(r'R$'), findsNothing);
    expect(find.text('1 de 5 semanas pagas'), findsOneWidget);
  });

  testWidgets('sem valor por pessoa, avisa o que ficou sem valor', (
    tester,
  ) async {
    await preparar(vaquinha: vaquinhaDeTeste(recorrencia: d(2026, 11, 2)));
    await abrir(tester);
    expect(find.text(r'Arrecadado até hoje: R$ 15,00'), findsOneWidget);
    expect(find.text(r'Pagou R$ 15,00'), findsOneWidget);
    expect(find.text('1 pagamento sem valor anotado'), findsNWidgets(2));
    // Ordem por semanas pagas: Zé (R$ 0,00, 1 semana) vem antes de Ana.
    final nomes = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .where(['Maria', 'Ana', 'Zé'].contains)
        .toList();
    expect(nomes, ['Maria', 'Zé', 'Ana']);
  });

  testWidgets('período único: já pagou, não pagou ou entrou depois do fim', (
    tester,
  ) async {
    await preparar(
      vaquinha: vaquinhaDeTeste(
        valor: const Money(5000),
        finalizacao: d(2026, 11, 30),
      ),
    );
    // O período único só tem o período 1 (RN-01).
    banco
      ..pagamentos.remove('p1-2')
      ..semear(
        p: [
          participanteDeTeste(
            id: 'p4',
            nome: 'Beto',
            fone: '11912345670',
            entrada: d(2026, 12, 1),
          ),
        ],
      );
    await abrir(tester);
    expect(find.textContaining('semana'), findsNothing);
    expect(find.text(r'Pagou R$ 15,00'), findsOneWidget);
    expect(find.text(r'Pagou R$ 50,00'), findsOneWidget);
    expect(find.text('Já pagou'), findsOneWidget);
    expect(find.text('Pagou uma parte'), findsOneWidget);
    expect(find.text('Ainda não pagou'), findsOneWidget);
    expect(find.text('Entrou depois do fim'), findsOneWidget);
    expect(find.text(r'Falta: R$ 50,00'), findsOneWidget);
    expect(find.text(r'Falta: R$ 35,00'), findsOneWidget);
  });

  testWidgets('cada linha é lida inteira e é um botão (RNF-10)', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await preparar();
    await abrir(tester);
    expect(
      find.bySemanticsLabel(
        r'Maria. Pagou R$ 25,00. 2 de 5 semanas pagas. Falta: R$ 25,00',
      ),
      findsOneWidget,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantica.dispose();
  });

  testWidgets('com fonte 2,0 em tela estreita, nada corta (RNF-04)', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await preparar();
    await abrir(
      tester,
      tela: const Size(320, 3000),
      tamanho: TamanhoTexto.muitoGrande,
    );
    expect(tester.takeException(), isNull);
  });
}
