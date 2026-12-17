import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/cubit/vaquinha_form_cubit.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/widgets/erros_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/widgets/escolher_novo_fim.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/widgets/mascara_chave_pix.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/aviso_card.dart';
import 'package:vaquinha_facil/shared/ui/barra_acao_inferior.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/campo_data.dart';
import 'package:vaquinha_facil/shared/ui/campo_formulario.dart';
import 'package:vaquinha_facil/shared/ui/confirmacao_dialog.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/falhas.dart';
import 'package:vaquinha_facil/shared/ui/mascaras.dart';

/// Formulário de vaquinha nova ou em edição (RF-01 a RF-10, Design 5.3).
class VaquinhaFormPage extends StatelessWidget {
  /// Cria a tela; com [vaquinhaId], edita a vaquinha existente.
  const new({super.key, this.vaquinhaId});

  /// Vaquinha em edição; nulo ao criar.
  final String? vaquinhaId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VaquinhaFormCubit(
        criar: getIt(),
        editar: getIt(),
        obter: getIt(),
        encerrar: getIt(),
        reabrir: getIt(),
        excluir: getIt(),
        clock: getIt(),
        vaquinhaId: vaquinhaId,
      )..carregar().ignore(),
      child: const _FormView(),
    );
  }
}

class _FormView extends StatefulWidget {
  const new();

  @override
  State<_FormView> createState() => _FormViewState();
}

class _FormViewState extends State<_FormView> {
  final _titulo = TextEditingController();
  final _limite = TextEditingController();
  final _valor = TextEditingController();
  final _pix = TextEditingController();
  final Map<String, GlobalKey<State<StatefulWidget>>> _chaves = {
    for (final campo in _ordemDosCampos) campo: GlobalKey(),
  };

  static const List<String> _ordemDosCampos = [
    FormularioVaquinha.campoTitulo,
    FormularioVaquinha.campoRecorrencia,
    FormularioVaquinha.campoFinalizacao,
    FormularioVaquinha.campoLimite,
    FormularioVaquinha.campoValor,
    FormularioVaquinha.campoPix,
  ];

  @override
  void dispose() {
    _titulo.dispose();
    _limite.dispose();
    _valor.dispose();
    _pix.dispose();
    super.dispose();
  }

  void _preencher(VaquinhaFormState s) {
    _titulo.text = s.titulo;
    _limite.text = s.limite;
    _valor.text = s.valor;
    _pix.text = s.chavePix;
  }

  /// Rola até o primeiro campo com erro (Design 5.3).
  void _irParaPrimeiroErro(VaquinhaFormState s) {
    for (final campo in _ordemDosCampos) {
      final contexto = _chaves[campo]?.currentContext;
      if (s.erros.containsKey(campo) && contexto != null) {
        Scrollable.ensureVisible(contexto, alignment: 0.1);
        return;
      }
    }
  }

  Future<void> _tratar(
    BuildContext context,
    EventoVaquinhaForm evento,
    VaquinhaFormState s,
  ) async {
    final textos = AppLocalizations.of(context);
    final cubit = context.read<VaquinhaFormCubit>();
    switch (evento) {
      case VaquinhaSalva(:final nova):
        mostrarAviso(
          context,
          nova ? textos.vaquinhaSalva : textos.alteracoesSalvas,
        );
        context.pop();
      case VaquinhaApagada():
        mostrarAviso(context, textos.vaquinhaApagada);
        context.goNamed(Rotas.inicio);
      case VaquinhaEncerramentoMudou(:final encerrada):
        if (!encerrada) mostrarAviso(context, textos.vaquinhaReaberta);
      case ReabrirPedeNovoFim():
        final novoFim = await escolherNovoFim(context, s.hoje);
        if (novoFim != null) await cubit.reabrir(novoFim);
      case FalhaVaquinhaForm(:final failure):
        await mostrarFalha(context, failure);
    }
  }

  Future<void> _sair(BuildContext context) async {
    final textos = AppLocalizations.of(context);
    final sair = await confirmar(
      context,
      titulo: textos.sairSemSalvarTitulo,
      texto: textos.sairSemSalvarTexto,
      rotuloConfirmar: textos.sairSemSalvar,
      rotuloCancelar: textos.continuarEditando,
    );
    if (sair && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return BlocConsumer<VaquinhaFormCubit, VaquinhaFormState>(
      listenWhen: (a, b) =>
          a.evento != b.evento || a.carga != b.carga || a.erros != b.erros,
      listener: (context, s) {
        if (s.carga == Carga.pronto &&
            s.original != null &&
            _titulo.text.isEmpty) {
          _preencher(s);
        }
        if (s.erros.isNotEmpty) _irParaPrimeiroErro(s);
        final evento = s.evento;
        if (evento != null) unawaited(_tratar(context, evento, s));
      },
      builder: (context, s) {
        return PopScope(
          canPop: !s.alterado,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_sair(context));
          },
          child: TelaBase(
            titulo: context.read<VaquinhaFormCubit>().vaquinhaId == null
                ? textos.vaquinhaNovaTitulo
                : textos.vaquinhaEditarTitulo,
            rodape: s.carga == Carga.pronto
                ? BarraAcaoInferior(
                    rotulo: textos.salvarVaquinha,
                    icone: Icons.check_rounded,
                    onPressed: context.read<VaquinhaFormCubit>().salvar,
                  )
                : null,
            corpo: EstadoCarga(
              carga: s.carga,
              onTentarDeNovo: context.read<VaquinhaFormCubit>().carregar,
              conteudo: (_) => _campos(context, s),
            ),
          ),
        );
      },
    );
  }

  Widget _campos(BuildContext context, VaquinhaFormState s) {
    final textos = AppLocalizations.of(context);
    final cubit = context.read<VaquinhaFormCubit>();
    String? erro(String campo) => mensagemErroVaquinha(textos, s.erros[campo]);
    final original = s.original;
    final fimMinimo = original?.dataCriacao ?? s.hoje;
    final fimEfetivo = original?.fimEfetivo;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (s.encerrada && fimEfetivo != null) ...[
          AvisoCard(
            texto: textos.vaquinhaEncerradaAviso(fimEfetivo.ddMmAaaa),
            tipo: TipoAviso.atencao,
            icone: Icons.lock_rounded,
            rotuloAcao: textos.reabrirVaquinha,
            onAcao: cubit.reabrir,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        KeyedSubtree(
          key: _chaves[FormularioVaquinha.campoTitulo],
          child: CampoFormulario(
            rotulo: textos.campoNomeVaquinha,
            controller: _titulo,
            dica: textos.dicaNomeVaquinha,
            erro: erro(FormularioVaquinha.campoTitulo),
            textInputAction: TextInputAction.next,
            onChanged: cubit.titulo,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          textos.comoECobranca,
          style: Theme.of(context).textTheme.labelMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: true, label: Text(textos.todaSemana)),
            ButtonSegment(value: false, label: Text(textos.umaVezSo)),
          ],
          selected: {s.semanal},
          onSelectionChanged: s.recorrenciaBloqueada
              ? null
              : (v) => cubit.semanal(valor: v.first),
        ),
        if (s.semanal) ...[
          const SizedBox(height: AppSpacing.lg),
          KeyedSubtree(
            key: _chaves[FormularioVaquinha.campoRecorrencia],
            child: CampoData(
              rotulo: textos.primeiraSemanaComecaEm,
              valor: s.recorrenciaEfetiva,
              primeiraData: s.hoje.addDays(-366),
              ultimaData: s.hoje.addDays(366),
              ajuda: s.diasPorSemana == 5
                  ? textos.ajudaRecorrencia5Dias
                  : textos.ajudaRecorrencia,
              bloqueado: s.recorrenciaBloqueada,
              aviso: textos.avisoDataBloqueada,
              erro: erro(FormularioVaquinha.campoRecorrencia),
              onChanged: (d) {
                if (d != null) cubit.recorrencia(d);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            textos.diasDaSemana,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          // Muda só o fim de cada semana: fica livre mesmo com pagamentos.
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: 7, label: Text(textos.semana7Dias)),
              ButtonSegment(value: 5, label: Text(textos.semana5Dias)),
            ],
            selected: {s.diasPorSemana},
            onSelectionChanged: (v) => cubit.diasPorSemana(v.first),
          ),
        ] else if (s.recorrenciaBloqueada) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(textos.avisoDataBloqueada),
        ],
        const SizedBox(height: AppSpacing.lg),
        ExpansionTile(
          initiallyExpanded: s.edicao || _temErroEscondido(s),
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          title: Text(
            textos.maisOpcoes,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          children: [
            KeyedSubtree(
              key: _chaves[FormularioVaquinha.campoFinalizacao],
              child: CampoData(
                rotulo: textos.dataDeFim,
                valor: s.fim,
                opcional: true,
                primeiraData: fimMinimo,
                ultimaData: s.hoje.addDays(5 * 366),
                ajuda: textos.ajudaDataFim,
                erro: erro(FormularioVaquinha.campoFinalizacao),
                onChanged: cubit.fim,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            KeyedSubtree(
              key: _chaves[FormularioVaquinha.campoLimite],
              child: CampoFormulario(
                rotulo: textos.limitePessoas,
                opcional: true,
                controller: _limite,
                keyboardType: TextInputType.number,
                // O limite vai de 1 a 500 (RN-06): três dígitos bastam.
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                erro: erro(FormularioVaquinha.campoLimite),
                onChanged: cubit.limite,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              textos.comoEOValor,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<ModoValor>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ModoValor.porPessoa,
                  label: Text(textos.modoPorPessoa),
                ),
                ButtonSegment(
                  value: ModoValor.total,
                  label: Text(textos.modoTotal),
                ),
              ],
              selected: {s.modoValor},
              onSelectionChanged: (v) => cubit.modoValor(v.first),
            ),
            const SizedBox(height: AppSpacing.md),
            KeyedSubtree(
              key: _chaves[FormularioVaquinha.campoValor],
              child: CampoFormulario(
                rotulo: switch (s.modoValor) {
                  ModoValor.porPessoa => textos.valorPorPessoa,
                  ModoValor.total when s.semanal => textos.valorTotalSemana,
                  ModoValor.total => textos.valorTotal,
                },
                ajuda: _ajudaValor(textos, s),
                opcional: true,
                controller: _valor,
                prefixo: r'R$ ',
                dica: '10,00',
                inputFormatters: const [MascaraDinheiro()],
                keyboardType: TextInputType.number,
                erro: erro(FormularioVaquinha.campoValor),
                onChanged: cubit.valor,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            KeyedSubtree(
              key: _chaves[FormularioVaquinha.campoPix],
              child: CampoFormulario(
                rotulo: textos.chavePix,
                opcional: true,
                controller: _pix,
                ajuda: textos.ajudaChavePix,
                keyboardType: TextInputType.emailAddress,
                inputFormatters: const [MascaraChavePix()],
                erro: erro(FormularioVaquinha.campoPix),
                onChanged: cubit.chavePix,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
        if (s.edicao) ..._acoesDeEdicao(context, s),
      ],
    );
  }

  /// Divisão do total e, ao mudar o valor, a semana em que ele vale (RN-20).
  String? _ajudaValor(AppLocalizations textos, VaquinhaFormState s) {
    final partes = [
      if (s.modoValor == ModoValor.total && s.semanal)
        textos.ajudaTotalSemanal
      else if (s.modoValor == ModoValor.total)
        textos.ajudaTotalUnico,
      if (s.inicioDoValorNovo case final p?)
        textos.ajudaValorNovo(p.inicio.ddMm),
    ];
    return partes.isEmpty ? null : partes.join(' ');
  }

  bool _temErroEscondido(VaquinhaFormState s) =>
      s.erros.containsKey(FormularioVaquinha.campoFinalizacao) ||
      s.erros.containsKey(FormularioVaquinha.campoLimite) ||
      s.erros.containsKey(FormularioVaquinha.campoValor) ||
      s.erros.containsKey(FormularioVaquinha.campoPix);

  List<Widget> _acoesDeEdicao(BuildContext context, VaquinhaFormState s) {
    final textos = AppLocalizations.of(context);
    final cubit = context.read<VaquinhaFormCubit>();
    final erro = Theme.of(context).colorScheme.error;
    final destrutivo = OutlinedButton.styleFrom(
      foregroundColor: erro,
      side: BorderSide(color: erro, width: AppSizes.borda),
    );
    final titulo = s.original!.titulo;
    return [
      const SizedBox(height: AppSpacing.md),
      OutlinedButton.icon(
        onPressed: () => context.pushNamed(
          Rotas.mensagemCobranca,
          pathParameters: {ParametrosRota.vaquinhaId: s.original!.id},
        ),
        icon: const Icon(Icons.chat_rounded),
        label: Text(textos.mensagemCobrancaBotao),
      ),
      const SizedBox(height: AppSpacing.xxl),
      if (!s.encerrada) ...[
        OutlinedButton.icon(
          style: destrutivo,
          onPressed: () async {
            final ok = await confirmar(
              context,
              titulo: textos.confirmarEncerrarTitulo(titulo),
              texto: textos.confirmarEncerrarTexto,
              rotuloConfirmar: textos.botaoEncerrar,
              destrutivo: true,
            );
            if (ok) await cubit.encerrar();
          },
          icon: const Icon(Icons.lock_rounded),
          label: Text(textos.encerrarVaquinha),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      OutlinedButton.icon(
        style: destrutivo,
        onPressed: () async {
          final ok = await confirmar(
            context,
            titulo: textos.confirmarApagarTitulo(titulo),
            texto: textos.confirmarApagarTexto,
            rotuloConfirmar: textos.botaoApagar,
            destrutivo: true,
          );
          if (ok) await cubit.apagar();
        },
        icon: const Icon(Icons.delete_rounded),
        label: Text(textos.apagarVaquinha),
      ),
    ];
  }
}
