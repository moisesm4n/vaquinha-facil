import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show NavigatorObserver;
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/pages/cobrar_todos_page.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/pages/mensagem_cobranca_page.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/pages/ajustes_page.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/pages/boas_vindas_page.dart';
import 'package:vaquinha_facil/features/pagamentos/presentation/widgets/pagamento_sheet.dart';
import 'package:vaquinha_facil/features/participantes/presentation/pages/participante_form_page.dart';
import 'package:vaquinha_facil/features/participantes/presentation/pages/participante_historico_page.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/pages/relatorio_geral_page.dart';
import 'package:vaquinha_facil/features/relatorio/presentation/pages/relatorios_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/inicio_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/vaquinha_detalhe_page.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/pages/vaquinha_form_page.dart';

/// Caminho do onboarding, alvo do redirect.
const caminhoBoasVindas = '/boas-vindas';

/// Monta as rotas do SDD 7.1.
///
/// Enquanto [onboardingVisto] for falso, toda navegação vai para
/// `/boas-vindas`. [atualizar] reavalia o redirect quando a flag muda.
GoRouter criarRouter({
  required bool Function() onboardingVisto,
  Listenable? atualizar,
  String localInicial = '/',
  List<NavigatorObserver>? observers,
}) {
  return GoRouter(
    initialLocation: localInicial,
    observers: observers,
    refreshListenable: atualizar,
    redirect: (context, state) {
      final naBoasVindas = state.matchedLocation == caminhoBoasVindas;
      if (!onboardingVisto() && !naBoasVindas) return caminhoBoasVindas;
      return null;
    },
    routes: [
      GoRoute(
        path: caminhoBoasVindas,
        name: Rotas.boasVindas,
        builder: (_, _) => const BoasVindasPage(),
      ),
      GoRoute(
        path: '/',
        name: Rotas.inicio,
        builder: (_, _) => const InicioPage(),
        routes: [
          // "nova" vem antes de ":vaquinhaId" para não ser lida como id.
          GoRoute(
            path: 'vaquinhas/nova',
            name: Rotas.vaquinhaNova,
            builder: (_, _) => const VaquinhaFormPage(),
          ),
          GoRoute(
            path: 'vaquinhas/:${ParametrosRota.vaquinhaId}',
            name: Rotas.vaquinhaDetalhe,
            builder: (_, state) => VaquinhaDetalhePage(
              vaquinhaId: _vaquinhaId(state),
              semana: _semana(state),
              abrirPagamento: showPagamentoSheet,
            ),
            routes: _rotasDaVaquinha,
          ),
          GoRoute(
            path: 'relatorios',
            name: Rotas.relatorios,
            builder: (_, _) => const RelatoriosPage(),
          ),
          GoRoute(
            path: 'ajustes',
            name: Rotas.ajustes,
            builder: (_, _) => const AjustesPage(),
          ),
        ],
      ),
    ],
  );
}

final _rotasDaVaquinha = <RouteBase>[
  GoRoute(
    path: 'editar',
    name: Rotas.vaquinhaEditar,
    builder: (_, state) => VaquinhaFormPage(vaquinhaId: _vaquinhaId(state)),
  ),
  GoRoute(
    path: 'mensagem',
    name: Rotas.mensagemCobranca,
    builder: (_, state) => MensagemCobrancaPage(vaquinhaId: _vaquinhaId(state)),
  ),
  GoRoute(
    path: 'participantes/novo',
    name: Rotas.participanteNovo,
    builder: (_, state) => ParticipanteFormPage(vaquinhaId: _vaquinhaId(state)),
  ),
  GoRoute(
    path: 'participantes/:${ParametrosRota.participanteId}',
    name: Rotas.participanteHistorico,
    builder: (_, state) => ParticipanteHistoricoPage(
      vaquinhaId: _vaquinhaId(state),
      participanteId: _participanteId(state),
      abrirPagamento: showPagamentoSheet,
    ),
    routes: [
      GoRoute(
        path: 'editar',
        name: Rotas.participanteEditar,
        builder: (_, state) => ParticipanteFormPage(
          vaquinhaId: _vaquinhaId(state),
          participanteId: _participanteId(state),
          abrirPagamento: showPagamentoSheet,
        ),
      ),
    ],
  ),
  GoRoute(
    path: 'cobrar',
    name: Rotas.cobrarTodos,
    builder: (_, state) =>
        CobrarTodosPage(vaquinhaId: _vaquinhaId(state), semana: _semana(state)),
  ),
  GoRoute(
    path: 'relatorio',
    name: Rotas.relatorioGeral,
    builder: (_, state) => RelatorioGeralPage(vaquinhaId: _vaquinhaId(state)),
  ),
];

String _vaquinhaId(GoRouterState state) =>
    state.pathParameters[ParametrosRota.vaquinhaId]!;

String _participanteId(GoRouterState state) =>
    state.pathParameters[ParametrosRota.participanteId]!;

/// Lê `?semana=n`; ausente ou inválido vira nulo, que abre a semana atual.
int? _semana(GoRouterState state) {
  final valor = state.uri.queryParameters[ParametrosRota.semana];
  final numero = valor == null ? null : int.tryParse(valor);
  return numero != null && numero >= 1 ? numero : null;
}
