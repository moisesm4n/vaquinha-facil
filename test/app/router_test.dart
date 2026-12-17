import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/pages/cobrar_todos_page.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/pages/mensagem_cobranca_page.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/pages/ajustes_page.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/pages/boas_vindas_page.dart';
import 'package:vaquinha_facil/features/participantes/presentation/pages/participante_form_page.dart';
import 'package:vaquinha_facil/features/participantes/presentation/pages/participante_historico_page.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/pages/relatorio_geral_page.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/pages/relatorios_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/inicio_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/vaquinha_detalhe_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/vaquinha_form_page.dart';

import '../helpers/di_falso.dart';

Future<GoRouter> abrir(
  WidgetTester tester,
  String local, {
  bool onboardingVisto = true,
}) async {
  final router = criarRouter(
    onboardingVisto: () => onboardingVisto,
    localInicial: local,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(appDeTeste(router));
  await tester.pumpAndSettle();
  return router;
}

T pagina<T extends Widget>(WidgetTester tester) =>
    tester.widget<T>(find.byType(T));

void main() {
  setUp(configurarComFakes);

  group('caminhos do SDD 7.1', () {
    testWidgets('/ abre o Início', (tester) async {
      await abrir(tester, '/');
      expect(find.byType(InicioPage), findsOneWidget);
    });

    testWidgets('/boas-vindas abre o onboarding', (tester) async {
      await abrir(tester, '/boas-vindas');
      expect(find.byType(BoasVindasPage), findsOneWidget);
    });

    testWidgets('/vaquinhas/nova abre o formulário vazio, não um detalhe', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/nova');
      expect(find.byType(VaquinhaDetalhePage), findsNothing);
      expect(pagina<VaquinhaFormPage>(tester).vaquinhaId, isNull);
    });

    testWidgets('/vaquinhas/:id abre o detalhe na semana atual', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1');
      final detalhe = pagina<VaquinhaDetalhePage>(tester);
      expect(detalhe.vaquinhaId, 'v1');
      expect(detalhe.semana, isNull);
    });

    testWidgets('/vaquinhas/:id/relatorio abre o relatório geral', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1/relatorio');
      expect(pagina<RelatorioGeralPage>(tester).vaquinhaId, 'v1');
    });

    testWidgets('/relatorios abre a escolha da vaquinha', (tester) async {
      await abrir(tester, '/relatorios');
      expect(find.byType(RelatoriosPage), findsOneWidget);
    });

    testWidgets('?semana=n escolhe o período', (tester) async {
      await abrir(tester, '/vaquinhas/v1?semana=3');
      expect(pagina<VaquinhaDetalhePage>(tester).semana, 3);
    });

    testWidgets('semana inválida volta para a semana atual', (tester) async {
      for (final valor in ['abc', '0', '-2']) {
        await abrir(tester, '/vaquinhas/v1?semana=$valor');
        expect(
          pagina<VaquinhaDetalhePage>(tester).semana,
          isNull,
          reason: valor,
        );
      }
    });

    testWidgets('/vaquinhas/:id/editar edita a vaquinha', (tester) async {
      await abrir(tester, '/vaquinhas/v1/editar');
      expect(pagina<VaquinhaFormPage>(tester).vaquinhaId, 'v1');
    });

    testWidgets('/vaquinhas/:id/mensagem abre o modelo da mensagem', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1/mensagem');
      expect(pagina<MensagemCobrancaPage>(tester).vaquinhaId, 'v1');
    });

    testWidgets('/participantes/novo abre o formulário vazio', (tester) async {
      await abrir(tester, '/vaquinhas/v1/participantes/novo');
      final form = pagina<ParticipanteFormPage>(tester);
      expect(form.vaquinhaId, 'v1');
      expect(form.participanteId, isNull);
      expect(find.byType(ParticipanteHistoricoPage), findsNothing);
    });

    testWidgets('/participantes/:id abre o histórico', (tester) async {
      await abrir(tester, '/vaquinhas/v1/participantes/p1');
      final historico = pagina<ParticipanteHistoricoPage>(tester);
      expect(historico.vaquinhaId, 'v1');
      expect(historico.participanteId, 'p1');
    });

    testWidgets('/participantes/:id/editar edita o participante', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1/participantes/p1/editar');
      final form = pagina<ParticipanteFormPage>(tester);
      expect(form.vaquinhaId, 'v1');
      expect(form.participanteId, 'p1');
    });

    testWidgets('/cobrar abre a cobrança em sequência na semana dada', (
      tester,
    ) async {
      await abrir(tester, '/vaquinhas/v1/cobrar?semana=2');
      final cobrar = pagina<CobrarTodosPage>(tester);
      expect(cobrar.vaquinhaId, 'v1');
      expect(cobrar.semana, 2);
    });

    testWidgets('/ajustes abre Ajustes', (tester) async {
      await abrir(tester, '/ajustes');
      expect(find.byType(AjustesPage), findsOneWidget);
    });
  });

  group('nomes das rotas', () {
    testWidgets('cada nome monta o caminho do SDD 7.1', (tester) async {
      final router = await abrir(tester, '/');
      const ids = {'vaquinhaId': 'v1'};
      const idsParticipante = {'vaquinhaId': 'v1', 'participanteId': 'p1'};
      final esperados = {
        router.namedLocation(Rotas.boasVindas): '/boas-vindas',
        router.namedLocation(Rotas.inicio): '/',
        router.namedLocation(Rotas.vaquinhaNova): '/vaquinhas/nova',
        router.namedLocation(
          Rotas.vaquinhaDetalhe,
          pathParameters: ids,
          queryParameters: {'semana': '2'},
        ): '/vaquinhas/v1?semana=2',
        router.namedLocation(Rotas.vaquinhaEditar, pathParameters: ids):
            '/vaquinhas/v1/editar',
        router.namedLocation(Rotas.mensagemCobranca, pathParameters: ids):
            '/vaquinhas/v1/mensagem',
        router.namedLocation(Rotas.participanteNovo, pathParameters: ids):
            '/vaquinhas/v1/participantes/novo',
        router.namedLocation(
          Rotas.participanteHistorico,
          pathParameters: idsParticipante,
        ): '/vaquinhas/v1/participantes/p1',
        router.namedLocation(
          Rotas.participanteEditar,
          pathParameters: idsParticipante,
        ): '/vaquinhas/v1/participantes/p1/editar',
        router.namedLocation(Rotas.cobrarTodos, pathParameters: ids):
            '/vaquinhas/v1/cobrar',
        router.namedLocation(Rotas.relatorioGeral, pathParameters: ids):
            '/vaquinhas/v1/relatorio',
        router.namedLocation(Rotas.relatorios): '/relatorios',
        router.namedLocation(Rotas.ajustes): '/ajustes',
      };
      for (final MapEntry(:key, :value) in esperados.entries) {
        expect(key, value);
      }
    });
  });

  group('redirect do onboarding (RF-37)', () {
    testWidgets('sem onboarding visto, qualquer rota vai para /boas-vindas', (
      tester,
    ) async {
      final router = await abrir(
        tester,
        '/vaquinhas/v1',
        onboardingVisto: false,
      );
      expect(find.byType(BoasVindasPage), findsOneWidget);
      expect(router.state.matchedLocation, '/boas-vindas');
    });

    testWidgets('com onboarding visto, /boas-vindas continua acessível', (
      tester,
    ) async {
      await abrir(tester, '/boas-vindas');
      expect(find.byType(BoasVindasPage), findsOneWidget);
    });

    testWidgets('a mudança da flag reavalia o redirect', (tester) async {
      var visto = false;
      final aviso = ValueNotifier(0);
      addTearDown(aviso.dispose);
      final router = criarRouter(
        onboardingVisto: () => visto,
        atualizar: aviso,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(appDeTeste(router));
      await tester.pumpAndSettle();
      expect(find.byType(BoasVindasPage), findsOneWidget);

      visto = true;
      aviso.value++;
      router.goNamed(Rotas.inicio);
      await tester.pumpAndSettle();
      expect(find.byType(InicioPage), findsOneWidget);
    });
  });
}
