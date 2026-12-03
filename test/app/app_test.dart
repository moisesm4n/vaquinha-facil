import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/app/theme/app_text_scaler.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/pages/ajustes_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/inicio_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/vaquinha_form_page.dart';

Future<void> abrirApp(
  WidgetTester tester, {
  TamanhoTexto tamanho = TamanhoTexto.normal,
  String local = '/',
}) async {
  final router = criarRouter(onboardingVisto: () => true, localInicial: local);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    VaquinhaFacilApp(router: router, tamanhoTexto: tamanho),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('configurarDependencias', () {
    tearDown(getIt.reset);

    test('registra o relógio do sistema por padrão', () async {
      await configurarDependencias();
      expect(getIt<Clock>(), isA<SystemClock>());
    });

    test('aceita um relógio fixo nos testes', () async {
      final clock = FixedClock(DateTime(2026, 12, 2));
      await configurarDependencias(clock: clock);
      expect(getIt<Clock>(), same(clock));
    });
  });

  group('VaquinhaFacilApp', () {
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
