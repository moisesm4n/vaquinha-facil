import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

/// Auditoria automática do Design 7.3, tela por tela.
///
/// Escala efetiva 2,0 (sistema 200%) e 2,6 (200% × Muito grande), em 320 e
/// 480 dp: nenhum overflow. Em 1,0: alvos, rótulos e contraste do Android.
void main() {
  late BancoFalso banco;

  setUp(() async {
    banco = await configurarComFakes()
      ..semear(
        v: [
          vaquinhaDeTeste(
            titulo: 'Oferta da igreja de São Sebastião do bairro',
            recorrencia: CalendarDate(2026, 11, 23),
            valor: const Money(1000),
            pix: 'tesouraria.paroquia@email.com',
          ),
        ],
        p: [
          participanteDeTeste(nome: 'Maria Aparecida dos Santos Oliveira'),
          participanteDeTeste(id: 'p2', nome: 'João Lima', fone: '11912345678'),
          participanteDeTeste(id: 'p3', nome: 'Ana', fone: '11955554444'),
        ],
        g: [
          pagamentoDeTeste(participanteId: 'p2', numero: 2),
          pagamentoDeTeste(id: 'g2'),
        ],
      );
  });
  tearDown(() => banco.fechar());

  /// Rota e, se preciso, o que tocar para chegar à tela.
  final telas = <String, (String, String?)>{
    'Início': ('/', null),
    'Nova vaquinha': ('/vaquinhas/nova', null),
    'Editar vaquinha': ('/vaquinhas/v1/editar', null),
    'Detalhe': ('/vaquinhas/v1', null),
    'Folha de pagamento': ('/vaquinhas/v1', 'Marcar como pago'),
    'Adicionar participante': ('/vaquinhas/v1/participantes/novo', null),
    'Editar participante': ('/vaquinhas/v1/participantes/p1/editar', null),
    'Histórico': ('/vaquinhas/v1/participantes/p1', null),
    'Cobrar todos': ('/vaquinhas/v1/cobrar', null),
    'Relatórios': ('/relatorios', null),
    'Relatório geral': ('/vaquinhas/v1/relatorio', null),
    'Mensagem de cobrança': ('/vaquinhas/v1/mensagem', null),
    'Ajustes': ('/ajustes', null),
    'Onboarding': ('/boas-vindas', null),
  };

  Future<void> abrir(
    WidgetTester tester,
    (String, String?) tela, {
    required double largura,
    double sistema = 1,
    TamanhoTexto tamanho = TamanhoTexto.normal,
  }) async {
    tester.view
      ..physicalSize = Size(largura, 720)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = sistema;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final original = FlutterError.onError;
    FlutterError.onError = (d) {
      if (const bool.fromEnvironment('DBG')) debugPrint(d.toString());
      original?.call(d);
    };
    addTearDown(() => FlutterError.onError = original);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: tela.$1,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router, tamanho: tamanho));
    await tester.pumpAndSettle();
    if (tela.$2 case final toque?) {
      final alvo = find.text(toque).first;
      await tester.dragUntilVisible(
        find.text(toque),
        find.byType(NestedScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }
  }

  for (final MapEntry(key: nome, value: tela) in telas.entries) {
    group(nome, () {
      for (final largura in [320.0, 480.0]) {
        for (final (rotulo, tamanho) in [
          ('2,0', TamanhoTexto.normal),
          ('2,6', TamanhoTexto.muitoGrande),
        ]) {
          testWidgets('sem overflow em $largura dp, escala $rotulo', (
            tester,
          ) async {
            await abrir(
              tester,
              tela,
              largura: largura,
              sistema: 2,
              tamanho: tamanho,
            );
            expect(tester.takeException(), isNull);
          });
        }
      }

      testWidgets('alvos, rótulos e contraste (RNF-02, RNF-03, RNF-05)', (
        tester,
      ) async {
        final semantica = tester.ensureSemantics();
        await abrir(tester, tela, largura: 412);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    });
  }
}
