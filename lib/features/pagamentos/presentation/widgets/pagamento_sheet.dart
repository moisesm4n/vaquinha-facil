import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/formulario_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/resultado_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/obter_pagamento_do_periodo.dart';
import 'package:vaquinha_facil/features/pagamentos/presentation/cubit/pagamento_sheet_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/aviso_card.dart';
import 'package:vaquinha_facil/shared/ui/campo_formulario.dart';
import 'package:vaquinha_facil/shared/ui/confirmacao_dialog.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/mascaras.dart';
import 'package:vaquinha_facil/shared/ui/seletor_data_pagamento.dart';
import 'package:vaquinha_facil/shared/ui/textos_periodo.dart';

/// Abre a folha de pagamento do participante (SDD 7.1).
///
/// Sem valor na vaquinha, se já houver pagamento no período, a folha abre
/// em edição (RN-08); com [pagamentoId], edita aquele pagamento.
/// Devolve como ela terminou, ou `null` se a pessoa cancelou.
Future<ResultadoPagamento?> showPagamentoSheet(
  BuildContext context, {
  required String participanteId,
  int? numeroPeriodo,
  String? pagamentoId,
}) {
  return showModalBottomSheet<ResultadoPagamento>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    enableDrag: false,
    builder: (_) => BlocProvider(
      create: (_) => PagamentoSheetCubit(
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        participanteId: participanteId,
        numeroPeriodo: numeroPeriodo,
        pagamentoId: pagamentoId,
      )..carregar().ignore(),
      child: const PagamentoSheet(),
    ),
  );
}

/// Frase de correção de um erro da folha de pagamento.
String? mensagemErroPagamento(AppLocalizations textos, ErroCampo? erro) {
  if (erro == null) return null;
  return switch (erro.codigo) {
    FormularioPagamento.dataFutura => textos.erroDataFutura,
    FormularioPagamento.naoPositivo => textos.erroValorZero,
    FormularioPagamento.valorObrigatorio => textos.erroValorPagoObrigatorio,
    FormularioPagamento.longa => textos.erroObservacaoLonga,
    FormularioPagamento.periodoFuturo => textos.erroPeriodoFuturo,
    FormularioPagamento.foraDoPeriodo => textos.erroForaDoPeriodo,
    PagamentoSheetState.valorInvalido => textos.erroValorInvalido,
    _ => textos.erroSalvar,
  };
}

/// Conteúdo da folha "Confirmar pagamento" (Design 5.5).
class PagamentoSheet extends StatelessWidget {
  /// Cria a folha; o cubit vem do contexto.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height * 0.9;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: altura),
      child: BlocBuilder<PagamentoSheetCubit, PagamentoSheetState>(
        builder: (context, s) => switch (s.carga) {
          Carga.pronto => _Formulario(s),
          // Sem altura fixa, o indicador ocuparia a folha inteira.
          Carga.carregando => const SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          ),
          _ => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: EstadoCarga(
              carga: s.carga,
              onTentarDeNovo: context.read<PagamentoSheetCubit>().carregar,
              conteudo: (_) => const SizedBox.shrink(),
            ),
          ),
        },
      ),
    );
  }
}

class _Formulario extends StatefulWidget {
  const new(this.s);

  final PagamentoSheetState s;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  late final _valor = TextEditingController(text: widget.s.valor);
  late final _observacao = TextEditingController(text: widget.s.observacao);
  final _detalhes = ExpansibleController();

  @override
  void didUpdateWidget(_Formulario antigo) {
    super.didUpdateWidget(antigo);
    // Ao virar edição (RN-08), os campos mostram o pagamento existente.
    if (antigo.s.edicao != widget.s.edicao) {
      _valor.text = widget.s.valor;
      _observacao.text = widget.s.observacao;
    }
    // Erro no valor ou na observação não pode ficar escondido no bloco fechado.
    if (_erroNosDetalhes(widget.s) && !_erroNosDetalhes(antigo.s)) {
      _detalhes.expand();
    }
  }

  // Com valor na vaquinha, o campo do valor fica fora do bloco (RN-21).
  static bool _erroNosDetalhes(PagamentoSheetState s) =>
      (s.erroDe(FormularioPagamento.campoValor) != null &&
          !(s.dados?.vaquinha.temValor ?? false)) ||
      s.erroDe(FormularioPagamento.campoObservacao) != null;

  @override
  void dispose() {
    _valor.dispose();
    _observacao.dispose();
    _detalhes.dispose();
    super.dispose();
  }

  PagamentoSheetCubit get _cubit => context.read<PagamentoSheetCubit>();

  Future<void> _confirmar() async {
    final r = await _cubit.confirmar();
    if (r != null && mounted) Navigator.of(context).pop(r);
  }

  Future<void> _desfazer(PagamentoDoPeriodo d) async {
    final textos = AppLocalizations.of(context);
    final nome = d.participante.nome;
    final periodo = d.vaquinha.temValor ? null : d.periodo;
    final fim = periodo?.fim;
    final ok = await confirmar(
      context,
      titulo: textos.confirmarDesfazerTitulo(nome),
      texto: switch (periodo) {
        final p? when d.vaquinha.semanal && fim != null =>
          textos.confirmarDesfazerTextoSemana(nome, p.inicio.ddMm, fim.ddMm),
        _ when d.vaquinha.temValor => textos.confirmarDesfazerSaldo(nome),
        _ => textos.confirmarDesfazerTexto(nome),
      },
      rotuloConfirmar: textos.desfazerPagamento,
      destrutivo: true,
    );
    if (!ok || !mounted) return;
    await _repetirDesfazer();
  }

  /// Desfaz sem perguntar de novo: a pessoa já confirmou antes.
  Future<void> _repetirDesfazer() async {
    final r = await _cubit.desfazer();
    if (r != null && mounted) Navigator.of(context).pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final s = widget.s;
    final d = s.dados!;
    final nome = d.participante.nome;
    final titulo = s.edicao
        ? textos.pagamentoDe(nome)
        : textos.confirmarPagamento;
    String? erro(String campo) =>
        mensagemErroPagamento(textos, s.erroDe(campo));
    final erroPeriodo = erro(FormularioPagamento.campoPeriodo);
    final inicio = d.periodo?.inicio ?? d.hoje;
    final primeira = (inicio.isBefore(d.hoje) ? inicio : d.hoje).addDays(-365);
    final comValor = d.vaquinha.temValor;
    final temDetalhes =
        s.forma != null ||
        s.observacao.isNotEmpty ||
        s.erroDe(FormularioPagamento.campoObservacao) != null ||
        (!comValor && s.erros.isNotEmpty);
    final campoValor = CampoFormulario(
      rotulo: textos.valorPago,
      controller: _valor,
      prefixo: r'R$ ',
      dica: '10,00',
      inputFormatters: const [MascaraDinheiro()],
      keyboardType: TextInputType.number,
      erro: erro(FormularioPagamento.campoValor),
      onChanged: _cubit.valor,
    );
    final atrasadas = d.atrasadas;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Semantics(
            header: true,
            focused: true,
            label: s.edicao ? titulo : '$titulo, $nome',
            excludeSemantics: true,
            child: Text(titulo, style: tema.textTheme.titleLarge),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!s.edicao) Text(nome, style: tema.textTheme.titleMedium),
              if (d.periodo case final periodo? when !comValor)
                Text(
                  textoDoPeriodo(textos, d.vaquinha, periodo),
                  style: tema.textTheme.bodyLarge,
                )
              else if (comValor)
                Text(textos.pagamentoNoSaldo, style: tema.textTheme.bodyLarge),
            ],
          ),
          if (atrasadas.isNotEmpty)
            AvisoCard(
              texto: textos.incluiAtrasadas(
                atrasadas.length,
                [for (final p in atrasadas) p.inicio.ddMm].join(', '),
              ),
            ),
          if (erroPeriodo != null)
            AvisoCard(texto: erroPeriodo, tipo: TipoAviso.erro),
          if (s.falhou case final operacao?)
            AvisoCard(
              texto: switch (operacao) {
                OperacaoFolha.salvar => textos.erroGravarPagamento,
                OperacaoFolha.desfazer => textos.erroDesfazerPagamento,
              },
              tipo: TipoAviso.erro,
              rotuloAcao: textos.tentarDeNovo,
              onAcao: switch (operacao) {
                OperacaoFolha.salvar => _confirmar,
                OperacaoFolha.desfazer => _repetirDesfazer,
              },
            ),
          if (comValor) campoValor,
          Text(textos.dataDoPagamento, style: tema.textTheme.labelMedium),
          SeletorDataPagamento(
            data: s.data!,
            hoje: d.hoje,
            primeiraData: primeira,
            onChanged: _cubit.dia,
            erro: erro(FormularioPagamento.campoData),
          ),
          Theme(
            data: tema.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              controller: _detalhes,
              initiallyExpanded: temDetalhes,
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: AppSpacing.md),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              title: Text(
                textos.maisDetalhes,
                style: tema.textTheme.titleSmall,
              ),
              children: [
                if (!comValor) ...[
                  campoValor,
                  const SizedBox(height: AppSpacing.lg),
                ],
                Text(
                  textos.formaDePagamento,
                  style: tema.textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                _EscolhaForma(forma: s.forma, onChanged: _cubit.forma),
                const SizedBox(height: AppSpacing.lg),
                CampoFormulario(
                  rotulo: textos.observacao,
                  controller: _observacao,
                  maxLines: null,
                  erro: erro(FormularioPagamento.campoObservacao),
                  onChanged: _cubit.observacao,
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: s.salvando ? null : _confirmar,
            icon: const Icon(Icons.check_rounded),
            label: Text(
              s.edicao ? textos.salvarAlteracao : textos.confirmarPagamento,
            ),
          ),
          if (s.edicao)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: tema.colorScheme.error,
                side: BorderSide(
                  color: tema.colorScheme.error,
                  width: AppSizes.borda,
                ),
              ),
              onPressed: s.salvando ? null : () => _desfazer(d),
              icon: const Icon(Icons.undo_rounded),
              label: Text(textos.desfazerPagamento),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(textos.cancelar),
          ),
        ],
      ),
    );
  }
}

/// Pix, Dinheiro ou Outro; tocar no escolhido tira a escolha (RF-26).
class _EscolhaForma extends StatelessWidget {
  const new({required this.forma, required this.onChanged});

  final FormaPagamento? forma;
  final ValueChanged<FormaPagamento?> onChanged;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final rotulos = {
      FormaPagamento.pix: textos.formaPix,
      FormaPagamento.dinheiro: textos.formaDinheiro,
      FormaPagamento.outro: textos.formaOutro,
    };
    // Botões de largura total: três lado a lado não cabem com fonte grande.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        for (final MapEntry(key: f, value: rotulo) in rotulos.entries)
          Semantics(
            selected: f == forma,
            inMutuallyExclusiveGroup: true,
            child: f == forma
                ? FilledButton.tonalIcon(
                    onPressed: () => onChanged(null),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(rotulo),
                  )
                : OutlinedButton(
                    onPressed: () => onChanged(f),
                    child: Text(rotulo),
                  ),
          ),
      ],
    );
  }
}
