import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/text/ordenacao.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/resultado_pagamento.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/cubit/vaquinha_detalhe_cubit.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/widgets/escolher_novo_fim.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/aviso_card.dart';
import 'package:vaquinha_facil/shared/ui/avisos_pagamento.dart';
import 'package:vaquinha_facil/shared/ui/barra_acao_inferior.dart';
import 'package:vaquinha_facil/shared/ui/barra_periodo.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/campo_formulario.dart';
import 'package:vaquinha_facil/shared/ui/confirmacao_dialog.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';
import 'package:vaquinha_facil/shared/ui/falhas.dart';
import 'package:vaquinha_facil/shared/ui/participante_tile.dart';
import 'package:vaquinha_facil/shared/ui/resumo_periodo_card.dart';
import 'package:vaquinha_facil/shared/ui/secao_cabecalho.dart';
import 'package:vaquinha_facil/shared/ui/textos_periodo.dart';

/// Relatório da semana de uma vaquinha (RF-12, RF-28 a RF-30, Design 5.4).
class VaquinhaDetalhePage extends StatelessWidget {
  /// Cria a tela da [vaquinhaId] na [semana] dada, ou na atual.
  const new({
    required this.vaquinhaId,
    required this.abrirPagamento,
    super.key,
    this.semana,
  });

  /// Vaquinha exibida.
  final String vaquinhaId;

  /// Número do período (RN-02); nulo = período atual.
  final int? semana;

  /// Abre a folha de pagamento, entregue pelo router.
  final AbrirPagamento abrirPagamento;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VaquinhaDetalheCubit(
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        vaquinhaId: vaquinhaId,
        numero: semana,
      )..iniciar(),
      child: _DetalheView(semana: semana, abrirPagamento: abrirPagamento),
    );
  }
}

class _DetalheView extends StatefulWidget {
  const new({required this.semana, required this.abrirPagamento});

  final int? semana;
  final AbrirPagamento abrirPagamento;

  @override
  State<_DetalheView> createState() => _DetalheViewState();
}

class _DetalheViewState extends State<_DetalheView> {
  late final AppLifecycleListener _ciclo;

  /// Foco de cada "Marcar como pago", por participante (Design 7.2).
  final _focos = <String, FocusNode>{};

  /// Foco do resumo, quando não sobra ninguém para marcar.
  final _focoResumo = FocusNode();

  /// Texto e foco de "Buscar pelo nome" (RF-20).
  final _busca = TextEditingController();
  final _focoBusca = FocusNode();

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(
      onResume: () => context.read<VaquinhaDetalheCubit>().iniciar(),
    );
  }

  @override
  void didUpdateWidget(_DetalheView antigo) {
    super.didUpdateWidget(antigo);
    // A semana vive no parâmetro da rota (SDD 7.1).
    context.read<VaquinhaDetalheCubit>().irPara(widget.semana);
  }

  @override
  void dispose() {
    _ciclo.dispose();
    _focoResumo.dispose();
    _busca.dispose();
    _focoBusca.dispose();
    for (final f in _focos.values) {
      f.dispose();
    }
    super.dispose();
  }

  VaquinhaDetalheCubit get _cubit => context.read<VaquinhaDetalheCubit>();

  void _irPara(int numero, int atual) => context.goNamed(
    Rotas.vaquinhaDetalhe,
    pathParameters: {ParametrosRota.vaquinhaId: _cubit.vaquinhaId},
    queryParameters: numero == atual
        ? const {}
        : {ParametrosRota.semana: '$numero'},
  );

  Future<void> _adicionar() async {
    final textos = AppLocalizations.of(context);
    final r = await _cubit.verificarAdicao();
    if (!mounted) return;
    switch (r) {
      case Sucesso():
        unawaited(
          context.pushNamed(
            Rotas.participanteNovo,
            pathParameters: {ParametrosRota.vaquinhaId: _cubit.vaquinhaId},
          ),
        );
      case Falha(failure: LimiteAtingido(:final limite)):
        final mudar = await confirmar(
          context,
          titulo: textos.limiteAtingido(limite),
          rotuloConfirmar: textos.mudarLimite,
          rotuloCancelar: textos.entendi,
        );
        if (mudar && mounted) {
          unawaited(
            context.pushNamed(
              Rotas.vaquinhaEditar,
              pathParameters: {ParametrosRota.vaquinhaId: _cubit.vaquinhaId},
            ),
          );
        }
      case Falha(:final failure):
        await mostrarFalha(context, failure);
    }
  }

  /// Abre a folha; ao registrar, o foco vai para a próxima pessoa que falta.
  ///
  /// [visiveis] é a lista "Falta pagar" na tela, já filtrada pela busca.
  Future<void> _pagamento(
    RelatorioPeriodo r,
    LinhaRelatorio l, {
    required List<LinhaRelatorio> visiveis,
  }) async {
    final i = visiveis.indexOf(l);
    final proxima = i < 0
        ? null
        : (visiveis.skip(i + 1).firstOrNull ?? visiveis.take(i).firstOrNull);
    final resultado = await widget.abrirPagamento(
      context,
      participanteId: l.participante.id,
      numeroPeriodo: r.periodo.numero,
    );
    if (resultado == null || !mounted) return;
    // A snackbar dura mais que a tela: sem ela, não há foco a mover.
    void focar(FocusNode? no) => WidgetsBinding.instance.addPostFrameCallback(
      (_) => mounted ? no?.requestFocus() : null,
    );
    avisarPagamento(
      context,
      resultado,
      desfazer: _cubit.desfazer,
      // A pessoa volta para "Falta pagar"; o foco volta para a linha dela.
      depoisDeDesfazer: () => focar(_focos[l.participante.id]),
    );
    if (resultado is PagamentoRegistrado) {
      focar(proxima == null ? _focoResumo : _focos[proxima.participante.id]);
    }
  }

  Future<void> _compartilhar() async {
    final r = await _cubit.compartilhar();
    if (!mounted) return;
    if (r case Falha(:final failure)) await mostrarFalha(context, failure);
  }

  void _cobrarTodos(RelatorioPeriodo r) => context.pushNamed(
    Rotas.cobrarTodos,
    pathParameters: {ParametrosRota.vaquinhaId: _cubit.vaquinhaId},
    queryParameters: {ParametrosRota.semana: '${r.periodo.numero}'},
  );

  Future<void> _reabrir([NovoFim novoFim = const ManterFim()]) async {
    final textos = AppLocalizations.of(context);
    final r = await _cubit.reabrir(novoFim);
    if (!mounted) return;
    switch (r) {
      case Sucesso():
        mostrarAviso(context, textos.vaquinhaReaberta);
      case Falha(failure: Validacao(:final erros))
          when erros.any(
            (e) => e.codigo == FormularioVaquinha.fimObrigatorioAoReabrir,
          ):
        final hoje = erros.first.dataMinima!;
        final novo = await escolherNovoFim(context, hoje);
        if (novo != null) await _reabrir(novo);
      case Falha(:final failure):
        await mostrarFalha(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return BlocConsumer<VaquinhaDetalheCubit, VaquinhaDetalheState>(
      // O cubit apaga a busca quando o campo some; o campo acompanha.
      listenWhen: (antes, agora) => antes.busca != agora.busca,
      listener: (_, s) {
        if (s.busca != _busca.text) _busca.text = s.busca;
      },
      builder: (context, s) {
        final r = s.relatorio;
        return TelaBase(
          titulo: r?.vaquinha.titulo ?? textos.vaquinhaDetalheTitulo,
          acoes: [
            if (r != null)
              AcaoBarra(
                rotulo: textos.editar,
                icone: Icons.edit_rounded,
                onPressed: () => context.pushNamed(
                  Rotas.vaquinhaEditar,
                  pathParameters: {
                    ParametrosRota.vaquinhaId: _cubit.vaquinhaId,
                  },
                ),
              ),
          ],
          rodape: r == null
              ? null
              : r.encerrada
              ? BarraAcaoInferior(
                  rotulo: textos.reabrirVaquinha,
                  icone: Icons.lock_open_rounded,
                  onPressed: _reabrir,
                )
              : BarraAcaoInferior(
                  rotulo: textos.adicionarParticipante,
                  icone: Icons.person_add_rounded,
                  onPressed: _adicionar,
                ),
          corpo: EstadoCarga(
            carga: r != null && s.carga == Carga.erro ? Carga.pronto : s.carga,
            onTentarDeNovo: _cubit.iniciar,
            conteudo: (_) => _conteudo(context, s, r!),
          ),
        );
      },
    );
  }

  /// Apaga a busca e devolve o foco ao campo: o botão some da tela.
  void _limparBusca() {
    _busca.clear();
    _cubit.buscar('');
    _focoBusca.requestFocus();
  }

  Widget _conteudo(
    BuildContext context,
    VaquinhaDetalheState s,
    RelatorioPeriodo r,
  ) {
    final textos = AppLocalizations.of(context);
    final v = r.vaquinha;
    final fim = v.fimEfetivo;
    final periodoTexto = textoDoPeriodo(textos, v, r.periodo);
    final faltam = s.filtrar(r.faltam);
    final pagaram = [...s.filtrar(r.pagaram)]
      ..sort((a, b) {
        final d = b.pagamento!.dataPagamento.compareTo(
          a.pagamento!.dataPagamento,
        );
        return d != 0
            ? d
            : compararNomes(a.participante.nome, b.participante.nome);
      });
    final ninguem = r.resumo.total == 0;
    final cobraveis = r.cobraveis;

    void historico(LinhaRelatorio l) => context.pushNamed(
      Rotas.participanteHistorico,
      pathParameters: {
        ParametrosRota.vaquinhaId: v.id,
        ParametrosRota.participanteId: l.participante.id,
      },
    );

    return ListView(
      children: [
        if (r.encerrada && fim != null)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: AvisoCard(
              texto: textos.vaquinhaEncerradaAviso(fim.ddMmAaaa),
              tipo: TipoAviso.atencao,
              icone: Icons.lock_rounded,
            ),
          ),
        BarraPeriodo(
          vaquinha: v,
          periodo: r.periodo,
          numeroAtual: r.numeroAtual,
          comecaDepois: r.comecaDepois,
          onIrPara: (n) => _irPara(n, r.numeroAtual),
        ),
        if (ninguem)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: EstadoVazio(
              icone: Icons.group_add_rounded,
              titulo: textos.semParticipantesTitulo,
              texto: textos.semParticipantesTexto,
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ResumoPeriodoCard(resumo: r.resumo, foco: _focoResumo),
          ),
          if (s.mostraBusca) ..._campoBusca(context, s, faltam, pagaram),
          // A busca só esconde linhas: os cabeçalhos e "Cobrar todos" ficam.
          if (r.faltam.isNotEmpty) ...[
            SecaoCabecalho(
              titulo: textos.secaoComContagem(
                textos.faltaPagar,
                r.faltam.length,
              ),
              acao: cobraveis.isEmpty
                  ? null
                  : OutlinedButton.icon(
                      onPressed: () => _cobrarTodos(r),
                      icon: const Icon(Icons.campaign_rounded),
                      label: Text(textos.cobrarTodos(cobraveis.length)),
                    ),
            ),
            for (final l in faltam)
              ParticipanteTile(
                linha: l,
                periodoTexto: periodoTexto,
                onTapNome: () => historico(l),
                focoMarcar: _focos.putIfAbsent(
                  l.participante.id,
                  FocusNode.new,
                ),
                // Semana que ainda não começou aceita pagamento antecipado
                // (RN-04), mas não cobrança (`cobraveis`).
                onMarcarPago: () => _pagamento(r, l, visiveis: faltam),
                onCobrar: !cobraveis.contains(l)
                    ? null
                    : () => cobrarComAviso(
                        context,
                        () => _cubit.cobrar(l.participante.id),
                      ),
              ),
          ],
          if (r.pagaram.isNotEmpty) ...[
            SecaoCabecalho(
              titulo: textos.secaoComContagem(
                textos.jaPagaram,
                r.pagaram.length,
              ),
            ),
            for (final l in pagaram)
              ParticipanteTile(
                linha: l,
                periodoTexto: periodoTexto,
                onTapNome: () => historico(l),
                onVerPagamento: () => _pagamento(r, l, visiveis: const []),
              ),
          ],
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                OutlinedButton.icon(
                  onPressed: _compartilhar,
                  icon: const Icon(Icons.share_rounded),
                  label: Text(textos.compartilharResumo),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.pushNamed(
                    Rotas.relatorioGeral,
                    pathParameters: {
                      ParametrosRota.vaquinhaId: _cubit.vaquinhaId,
                    },
                  ),
                  icon: const Icon(Icons.summarize_rounded),
                  label: Text(textos.relatorioGeral),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// "Buscar pelo nome", com "Limpar busca" e o aviso quando ninguém bate.
  List<Widget> _campoBusca(
    BuildContext context,
    VaquinhaDetalheState s,
    List<LinhaRelatorio> faltam,
    List<LinhaRelatorio> pagaram,
  ) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: CampoFormulario(
          rotulo: textos.buscarPeloNome,
          controller: _busca,
          focusNode: _focoBusca,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.search,
          onChanged: _cubit.buscar,
        ),
      ),
      if (s.buscando) ...[
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: TextButton.icon(
              onPressed: _limparBusca,
              icon: const Icon(Icons.clear_rounded),
              label: Text(textos.limparBusca),
            ),
          ),
        ),
        if (faltam.isEmpty && pagaram.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            // O TalkBack avisa quando a busca zera a lista (Design 7.1).
            child: Semantics(
              liveRegion: true,
              child: Text(
                textos.buscaSemResultado,
                style: tema.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    ];
  }
}
