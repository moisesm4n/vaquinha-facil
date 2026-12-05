import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/app/theme/app_text_scaler.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/montar_fila_cobranca.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/preferencias.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/pages/ajustes_page.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/editar_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/registrar_pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/adicionar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/editar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/remover_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/obter_historico_participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/criar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/editar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/encerrar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/excluir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/inicio_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/vaquinha_form_page.dart';

import '../helpers/banco_memoria.dart';
import '../helpers/di_falso.dart';

Future<void> abrirApp(
  WidgetTester tester, {
  TamanhoTexto tamanho = TamanhoTexto.normal,
  String local = '/',
}) async {
  final router = criarRouter(onboardingVisto: () => true, localInicial: local);
  addTearDown(router.dispose);
  await tester.pumpWidget(appDeTeste(router, tamanho: tamanho));
  await tester.pumpAndSettle();
}

void main() {
  group('configurarDependencias', () {
    tearDown(getIt.reset);

    test('registra o relógio do sistema por padrão', () async {
      await configurarDependencias();
      expect(getIt<Clock>(), isA<SystemClock>());
    });

    test('resolve todos os casos de uso com banco em memória', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await configurarDependencias(banco: bancoEmMemoria);
      expect(getIt<CriarVaquinha>(), isA<CriarVaquinha>());
      expect(getIt<EditarVaquinha>(), isA<EditarVaquinha>());
      expect(getIt<EncerrarVaquinha>(), isA<EncerrarVaquinha>());
      expect(getIt<ReabrirVaquinha>(), isA<ReabrirVaquinha>());
      expect(getIt<ExcluirVaquinha>(), isA<ExcluirVaquinha>());
      expect(getIt<ObservarVaquinhas>(), isA<ObservarVaquinhas>());
      expect(getIt<AdicionarParticipante>(), isA<AdicionarParticipante>());
      expect(getIt<EditarParticipante>(), isA<EditarParticipante>());
      expect(getIt<RemoverParticipante>(), isA<RemoverParticipante>());
      expect(getIt<RegistrarPagamento>(), isA<RegistrarPagamento>());
      expect(getIt<EditarPagamento>(), isA<EditarPagamento>());
      expect(getIt<DesfazerPagamento>(), isA<DesfazerPagamento>());
      expect(
        getIt<ObservarRelatorioPeriodo>(),
        isA<ObservarRelatorioPeriodo>(),
      );
      expect(
        getIt<ObterHistoricoParticipante>(),
        isA<ObterHistoricoParticipante>(),
      );
      expect(getIt<GerarMensagemCobranca>(), isA<GerarMensagemCobranca>());
      expect(getIt<MontarFilaCobranca>(), isA<MontarFilaCobranca>());
      expect(
        (await getIt<ObterPreferencias>()()).valorOuNulo!.tamanhoTexto,
        TamanhoTexto.normal,
      );
      await getIt<SalvarPreferencias>()(onboardingVisto: true);
      expect(
        await getIt<AppDatabase>().select(getIt<AppDatabase>().vaquinhas).get(),
        isEmpty,
      );
    });

    test('aceita um relógio fixo nos testes', () async {
      final clock = FixedClock(DateTime(2026, 12, 2));
      await configurarDependencias(clock: clock);
      expect(getIt<Clock>(), same(clock));
    });
  });

  group('VaquinhaFacilApp', () {
    setUp(configurarComFakes);

    testWidgets('abre no Início com textos em pt-BR', (tester) async {
      await abrirApp(tester);
      expect(find.text('Minhas vaquinhas'), findsOneWidget);
      expect(find.text('Criar minha primeira vaquinha'), findsOneWidget);
    });

    testWidgets('navega para Nova vaquinha e volta pelo botão Voltar', (
      tester,
    ) async {
      await abrirApp(tester);
      await tester.tap(find.text('Criar minha primeira vaquinha'));
      await tester.pumpAndSettle();
      expect(find.byType(VaquinhaFormPage), findsOneWidget);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(find.byType(InicioPage), findsOneWidget);
    });

    testWidgets('abre Ajustes pela barra superior', (tester) async {
      await abrirApp(tester);
      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      expect(find.byType(AjustesPage), findsOneWidget);
    });

    testWidgets('"Começar" no onboarding leva ao Início', (tester) async {
      await abrirApp(tester, local: caminhoBoasVindas);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Próximo'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();
      expect(find.byType(InicioPage), findsOneWidget);
    });

    testWidgets('aplica o tamanho de texto do app sobre o do sistema', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrirApp(tester, tamanho: TamanhoTexto.muitoGrande);

      final contexto = tester.element(find.byType(InicioPage));
      final scaler = MediaQuery.textScalerOf(contexto);
      expect(scaler, isA<AppTextScaler>());
      expect(scaler.scale(18), closeTo(46.8, 1e-9));
    });

    testWidgets('Início cabe em 320 dp com o texto no máximo (RNF-04)', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrirApp(tester, tamanho: TamanhoTexto.muitoGrande);
      expect(tester.takeException(), isNull);
    });
  });
}
