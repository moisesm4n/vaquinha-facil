import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/shared/ui/barra_periodo.dart';
import 'package:vaquinha_facil/shared/ui/participante_tile.dart';
import 'package:vaquinha_facil/shared/ui/resumo_periodo_card.dart';
import 'package:vaquinha_facil/shared/ui/vaquinha_card.dart';

import '../../helpers/fakes.dart';
import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

final Vaquinha semanal = vaquinhaDeTeste(recorrencia: d(2026, 11, 2));
final semana5 = Periodo(5, d(2026, 11, 30), d(2026, 12, 6));

VaquinhaResumo resumo({
  int pagos = 15,
  int participantes = 20,
  bool encerrada = false,
  bool comecaDepois = false,
}) => VaquinhaResumo(
  vaquinha: encerrada
      ? vaquinhaDeTeste(
          recorrencia: d(2026, 11, 2),
          encerradaEm: d(2026, 12, 1),
        )
      : semanal,
  periodo: semana5,
  encerrada: encerrada,
  pagos: pagos,
  participantes: participantes,
  comecaDepois: comecaDepois,
  ultimaAtividade: DateTime.utc(2026, 12),
);

void main() {
  group('VaquinhaCard', () {
    testWidgets('título, semana, X de Y e faltam; o cartão é o alvo', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      var abriu = false;
      await tester.pumpComTema(
        VaquinhaCard(resumo: resumo(), onTap: () => abriu = true),
      );
      expect(find.text('Oferta da igreja'), findsOneWidget);
      expect(find.text('Semana de 30/11 a 06/12'), findsOneWidget);
      expect(find.text('15 de 20 pagaram'), findsOneWidget);
      expect(find.text('Faltam 5'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Oferta da igreja. Semana de 30/11 a 06/12. 15 de 20 pagaram, faltam 5.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(VaquinhaCard));
      expect(abriu, isTrue);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantica.dispose();
    });

    testWidgets('todos pagaram, começa depois, encerrada e sem gente', (
      tester,
    ) async {
      await tester.pumpComTema(
        Column(
          children: [
            VaquinhaCard(resumo: resumo(pagos: 20), onTap: () {}),
            VaquinhaCard(resumo: resumo(comecaDepois: true), onTap: () {}),
            VaquinhaCard(resumo: resumo(encerrada: true), onTap: () {}),
            VaquinhaCard(
              resumo: resumo(pagos: 0, participantes: 0),
              onTap: () {},
            ),
          ],
        ),
        tela: const Size(412, 2000),
      );
      expect(find.text('Todos pagaram'), findsOneWidget);
      expect(find.text('Começa em 30/11'), findsOneWidget);
      expect(find.text('Encerrada'), findsOneWidget);
      expect(find.text('Encerrada em 01/12/2026'), findsOneWidget);
      expect(find.text('0 de 0 pagaram'), findsOneWidget);
    });

    testGolden(
      'vaquinha_card',
      () => VaquinhaCard(resumo: resumo(), onTap: () {}),
    );
  });

  group('BarraPeriodo', () {
    Future<List<int>> montar(
      WidgetTester tester, {
      required Periodo periodo,
      int atual = 5,
      int? maximo,
      bool semanalV = true,
      bool comecaDepois = false,
      TamanhoTexto tamanho = TamanhoTexto.normal,
      double escala = 1,
      double largura = 412,
    }) async {
      final pedidos = <int>[];
      await tester.pumpComTema(
        BarraPeriodo(
          vaquinha: semanalV ? semanal : vaquinhaDeTeste(),
          periodo: periodo,
          numeroAtual: atual,
          numeroMaximo: maximo ?? atual,
          comecaDepois: comecaDepois,
          onIrPara: pedidos.add,
        ),
        tamanho: tamanho,
        escalaSistema: escala,
        tela: Size(largura, 1400),
      );
      return pedidos;
    }

    testWidgets('semana atual: só "Semana anterior" (RF-29)', (tester) async {
      final pedidos = await montar(tester, periodo: semana5);
      expect(find.text('Semana de 30/11 a 06/12'), findsOneWidget);
      expect(find.text('Semana atual'), findsOneWidget);
      expect(find.text('Próxima semana'), findsNothing);
      expect(find.text('Voltar para esta semana'), findsNothing);
      await tester.tap(find.text('Semana anterior'));
      expect(pedidos, [4]);
    });

    testWidgets('semana passada: os dois botões e voltar para esta', (
      tester,
    ) async {
      final pedidos = await montar(
        tester,
        periodo: Periodo(4, d(2026, 11, 23), d(2026, 11, 29)),
      );
      expect(find.text('Semana passada'), findsOneWidget);
      await tester.tap(find.text('Próxima semana'));
      await tester.tap(find.text('Voltar para esta semana'));
      expect(pedidos, [5, 5]);
    });

    testWidgets('primeira semana: sem "Semana anterior"', (tester) async {
      await montar(tester, periodo: Periodo(1, d(2026, 11, 2), d(2026, 11, 8)));
      expect(find.text('Semana anterior'), findsNothing);
      expect(find.text('Próxima semana'), findsOneWidget);
      expect(find.text('Semana atual'), findsNothing);
    });

    testWidgets('período único sem botões (HU-02) e começa depois (RN-04)', (
      tester,
    ) async {
      await montar(
        tester,
        periodo: Periodo(1, d(2026, 11, 1), null),
        atual: 1,
        semanalV: false,
      );
      expect(find.text('Período único'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);

      await montar(
        tester,
        periodo: Periodo(1, d(2027, 1, 5), d(2027, 1, 11)),
        atual: 1,
        comecaDepois: true,
      );
      expect(find.text('Começa em 05/01'), findsOneWidget);
    });

    testWidgets('lê a semana dos botões e empilha com texto grande', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await montar(
        tester,
        periodo: Periodo(4, d(2026, 11, 23), d(2026, 11, 29)),
        largura: 800,
      );
      expect(
        find.bySemanticsLabel('Semana anterior, de 16/11 a 22/11'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Próxima semana, de 30/11 a 06/12'),
        findsOneWidget,
      );
      final lado = tester.getRect(find.byType(OutlinedButton).first);
      final outro = tester.getRect(find.byType(OutlinedButton).last);
      expect(lado.top, outro.top);

      await montar(
        tester,
        periodo: Periodo(4, d(2026, 11, 23), d(2026, 11, 29)),
        tamanho: TamanhoTexto.muitoGrande,
        escala: 2,
      );
      final cima = tester.getRect(find.byType(OutlinedButton).first);
      final baixo = tester.getRect(find.byType(OutlinedButton).last);
      expect(baixo.top, greaterThan(cima.bottom));
      semantica.dispose();
    });

    testGolden(
      'barra_periodo',
      () => BarraPeriodo(
        vaquinha: semanal,
        periodo: Periodo(4, d(2026, 11, 23), d(2026, 11, 29)),
        numeroAtual: 5,
        numeroMaximo: 8,
        comecaDepois: false,
        onIrPara: (_) {},
      ),
    );
  });

  group('ResumoPeriodoCard', () {
    testWidgets('pagaram, faltam e valores (RF-30)', (tester) async {
      await tester.pumpComTema(
        const ResumoPeriodoCard(
          resumo: ResumoPeriodo(
            pagos: 15,
            faltam: 5,
            arrecadado: Money(15000),
            pendente: Money(5000),
          ),
        ),
      );
      expect(find.text('15 de 20 pagaram'), findsOneWidget);
      expect(find.text('Faltam 5 pessoas'), findsOneWidget);
      expect(
        find.text(r'Arrecadado: R$ 150,00 · Falta: R$ 50,00'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    testWidgets('todos pagaram e sem valores', (tester) async {
      await tester.pumpComTema(
        const ResumoPeriodoCard(resumo: ResumoPeriodo(pagos: 3, faltam: 0)),
      );
      expect(find.text('Todos pagaram esta semana'), findsOneWidget);
      expect(find.textContaining('Arrecadado'), findsNothing);
    });

    testGolden(
      'resumo_periodo_card',
      () => const ResumoPeriodoCard(
        resumo: ResumoPeriodo(
          pagos: 15,
          faltam: 5,
          arrecadado: Money(15000),
          pendente: Money(5000),
        ),
      ),
    );
  });

  group('ParticipanteTile', () {
    final maria = participanteDeTeste();
    final pendente = LinhaRelatorio(maria, null, SituacaoPagamento.atrasado);
    final pago = LinhaRelatorio(
      maria,
      pagamentoDeTeste(data: d(2026, 11, 28)),
      SituacaoPagamento.pago,
    );

    testWidgets('pendente: telefone e selo; TalkBack lê a frase (Design 7.1)', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      var tocou = false;
      await tester.pumpComTema(
        ParticipanteTile(
          linha: pendente,
          periodoTexto: 'semana de 24/11 a 30/11',
          onTapNome: () => tocou = true,
        ),
      );
      expect(find.text('(11) 98765-4321'), findsOneWidget);
      expect(find.text('Atrasado'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Maria Souza, telefone (11) 98765-4321, Atrasado, semana de 24/11 a 30/11.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Maria Souza'));
      expect(tocou, isTrue);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantica.dispose();
    });

    testWidgets('pago: "Pago em" no lugar do telefone', (tester) async {
      await tester.pumpComTema(
        ParticipanteTile(linha: pago, periodoTexto: '', onTapNome: () {}),
      );
      expect(find.text('Pago em 28/11/2026'), findsOneWidget);
      expect(find.text('(11) 98765-4321'), findsNothing);
    });

    testWidgets('botões leem o nome da pessoa (Design 7.1)', (tester) async {
      final semantica = tester.ensureSemantics();
      final tocados = <String>[];
      await tester.pumpComTema(
        Column(
          children: [
            ParticipanteTile(
              linha: pendente,
              periodoTexto: '',
              onTapNome: () {},
              onMarcarPago: () => tocados.add('marcar'),
              onCobrar: () => tocados.add('cobrar'),
            ),
            ParticipanteTile(
              linha: pago,
              periodoTexto: '',
              onTapNome: () {},
              onVerPagamento: () => tocados.add('ver'),
            ),
          ],
        ),
      );
      for (final rotulo in [
        'Marcar Maria Souza como pago',
        'Cobrar Maria Souza pelo WhatsApp',
        'Ver pagamento de Maria Souza',
      ]) {
        expect(find.bySemanticsLabel(rotulo), findsOneWidget);
      }
      await tester.tap(find.text('Marcar como pago'));
      await tester.tap(find.text('Cobrar'));
      await tester.tap(find.text('Ver pagamento'));
      expect(tocados, ['marcar', 'cobrar', 'ver']);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantica.dispose();
    });

    testWidgets('lado a lado com espaço e empilhados com fonte grande', (
      tester,
    ) async {
      Future<double> distancia({
        required double escala,
        TamanhoTexto tamanho = TamanhoTexto.normal,
      }) async {
        await tester.pumpComTema(
          ParticipanteTile(
            linha: pendente,
            periodoTexto: '',
            onTapNome: () {},
            onMarcarPago: () {},
            onCobrar: () {},
          ),
          escalaSistema: escala,
          tamanho: tamanho,
          tela: const Size(800, 900),
        );
        final marcar = tester.getRect(find.byType(FilledButton));
        final cobrar = tester.getRect(find.byType(OutlinedButton));
        return cobrar.top - marcar.top;
      }

      expect(await distancia(escala: 1), 0);
      expect(
        await distancia(escala: 2, tamanho: TamanhoTexto.muitoGrande),
        greaterThan(0),
      );
    });

    testWidgets('sem ação, a linha pendente não mostra botões', (tester) async {
      await tester.pumpComTema(
        ParticipanteTile(
          linha: pendente,
          periodoTexto: '',
          onTapNome: () {},
          onCobrar: () {},
        ),
      );
      expect(find.text('Marcar como pago'), findsNothing);
      expect(find.text('Cobrar'), findsOneWidget);
    });

    testGolden(
      'participante_tile',
      () => Column(
        children: [
          ParticipanteTile(
            linha: pendente,
            periodoTexto: '',
            onTapNome: () {},
            onMarcarPago: () {},
            onCobrar: () {},
          ),
          ParticipanteTile(
            linha: pago,
            periodoTexto: '',
            onTapNome: () {},
            onVerPagamento: () {},
          ),
        ],
      ),
    );
  });
}
