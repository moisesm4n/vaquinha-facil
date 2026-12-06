import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/app.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/preferencias_cubit.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/pages/ajustes_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/inicio_page.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

/// Jornadas de onboarding e Ajustes (RF-36, RF-37), como o `main` monta.
void main() {
  late BancoFalso banco;
  late PreferenciasRepositoryFalso repo;
  late ArquivoGatewayFalso arquivos;
  late BackupRepositoryFalso backup;

  setUp(() async {
    repo = PreferenciasRepositoryFalso(visto: false);
    arquivos = ArquivoGatewayFalso();
    backup = BackupRepositoryFalso();
    banco = await configurarComFakes(
      preferencias: repo,
      arquivos: arquivos,
      backup: backup,
    );
  });
  tearDown(() => banco.fechar());

  Future<PreferenciasCubit> abrir(
    WidgetTester tester, [
    String local = '/',
  ]) async {
    final prefs = PreferenciasCubit(getIt(), getIt());
    await prefs.carregar();
    final aviso = OnboardingListenable(prefs);
    final router = criarRouter(
      onboardingVisto: () => prefs.state.onboardingVisto,
      atualizar: aviso,
      localInicial: local,
    );
    addTearDown(() async {
      router.dispose();
      aviso.dispose();
      await prefs.close();
    });
    await tester.pumpWidget(
      VaquinhaFacilComPreferencias(preferencias: prefs, router: router),
    );
    await tester.pumpAndSettle();
    return prefs;
  }

  Future<void> tocar(WidgetTester tester, String texto) async {
    final alvo = find.text(texto).last;
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  group('Onboarding (RF-37)', () {
    testWidgets('primeira abertura: 3 passos e "Começar"', (tester) async {
      await abrir(tester, '/vaquinhas/v1');
      expect(find.text('1 de 3'), findsOneWidget);
      expect(find.text('Saiba quem já pagou'), findsOneWidget);
      await tocar(tester, 'Próximo');
      expect(find.text('2 de 3'), findsOneWidget);
      expect(find.text('Marque com um toque'), findsOneWidget);
      await tocar(tester, 'Próximo');
      expect(find.text('Lembre pelo WhatsApp'), findsOneWidget);
      expect(find.text('Pular'), findsNothing);
      await tocar(tester, 'Começar');
      expect(find.byType(InicioPage), findsOneWidget);
      expect(repo.visto, isTrue);
    });

    testWidgets('"Pular" vai direto ao Início e não volta mais', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, 'Pular');
      expect(find.byType(InicioPage), findsOneWidget);
      expect(repo.visto, isTrue);

      await abrir(tester);
      expect(find.byType(InicioPage), findsOneWidget);
    });

    testWidgets('com "Remover animações", a troca é imediata', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await abrir(tester);
      await tester.tap(find.text('Próximo'));
      await tester.pump();
      expect(find.text('2 de 3'), findsOneWidget);
    });

    testWidgets('deslizar também troca de passo', (tester) async {
      await abrir(tester);
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 de 3'), findsOneWidget);
    });
  });

  group('Ajustes', () {
    setUp(() => repo.visto = true);

    testWidgets('tamanho do texto muda o app na hora (RF-36)', (tester) async {
      await abrir(tester, '/ajustes');
      double escala() =>
          MediaQuery.textScalerOf(tester.element(find.byType(AjustesPage)))
              .scale(10);
      expect(escala(), 10);

      await tocar(tester, 'Muito grande');
      expect(repo.tamanho, TamanhoTexto.muitoGrande);
      expect(escala(), closeTo(13, 0.01));
      expect(find.text('Assim fica o texto'), findsOneWidget);
    });

    testWidgets('abre já com o tamanho guardado', (tester) async {
      repo.tamanho = TamanhoTexto.grande;
      await abrir(tester, '/ajustes');
      final grande = tester.widget<RadioListTile<TamanhoTexto>>(
        find.widgetWithText(RadioListTile<TamanhoTexto>, 'Grande'),
      );
      expect(grande.value, TamanhoTexto.grande);
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(AjustesPage)))
            .scale(10),
        closeTo(11.5, 0.01),
      );
    });

    testWidgets('"Ver a apresentação de novo" volta para Ajustes', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, 'Ajustes');
      await tocar(tester, 'Ver a apresentação de novo');
      expect(find.text('1 de 3'), findsOneWidget);
      await tocar(tester, 'Pular');
      expect(find.byType(AjustesPage), findsOneWidget);
    });
  });

  testWidgets('"Sobre o app" mostra o nome e a versão (Design 5.10)', (
    tester,
  ) async {
    repo.visto = true;
    await abrir(tester, '/ajustes');
    await tester.dragUntilVisible(
      find.text('Sobre o app'),
      find.byType(NestedScrollView),
      const Offset(0, -300),
    );
    await tocar(tester, 'Sobre o app');
    expect(find.text('Versão 1.0.0'), findsOneWidget);
    expect(
      find.textContaining('Seus dados ficam só neste celular'),
      findsOneWidget,
    );
  });

  group('Cópia de segurança (RF-35)', () {
    setUp(() => repo.visto = true);

    testWidgets('salvar mostra o nome do arquivo', (tester) async {
      await abrir(tester, '/ajustes');
      await tocar(tester, 'Salvar cópia');
      expect(
        arquivos.salvos.single.nome,
        'vaquinha-facil-backup-2026-12-02.json',
      );
      expect(
        find.text('Cópia salva: vaquinha-facil-backup-2026-12-02.json'),
        findsOneWidget,
      );
    });

    testWidgets('fechar a folha sem salvar não avisa nada', (tester) async {
      arquivos.aceitarSalvar = false;
      await abrir(tester, '/ajustes');
      await tocar(tester, 'Salvar cópia');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('restaurar mostra o resumo e pede confirmação', (tester) async {
      arquivos.aberto = (
        nome: 'b.json',
        conteudo: BackupRepositoryFalso.valida,
      );
      await abrir(tester, '/ajustes');
      await tocar(tester, 'Restaurar cópia');
      expect(find.text('Restaurar a cópia de 01/12/2026?'), findsOneWidget);
      expect(
        find.textContaining('2 vaquinha(s), 5 participante(s)'),
        findsOneWidget,
      );

      await tocar(tester, 'Cancelar');
      expect(backup.restaurados, isEmpty);

      await tocar(tester, 'Restaurar cópia');
      await tocar(tester, 'Restaurar');
      expect(backup.restaurados, [BackupRepositoryFalso.valida]);
      expect(find.text('Cópia restaurada.'), findsOneWidget);
    });

    testWidgets('arquivo que não é cópia avisa e não grava', (tester) async {
      arquivos.aberto = (nome: 'foto.json', conteudo: '{}');
      await abrir(tester, '/ajustes');
      await tocar(tester, 'Restaurar cópia');
      expect(
        find.text('Este arquivo não é uma cópia do Vaquinha Fácil.'),
        findsOneWidget,
      );
      expect(backup.restaurados, isEmpty);
    });
  });
}
