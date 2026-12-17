import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/entities/mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/presentation/cubit/mensagem_cobranca_cubit.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/barra_acao_inferior.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/campo_formulario.dart';
import 'package:vaquinha_facil/shared/ui/confirmacao_dialog.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/falhas.dart';

/// Editor do modelo da mensagem de cobrança (RF-34, Design 5.9).
class MensagemCobrancaPage extends StatelessWidget {
  /// Cria a tela da [vaquinhaId].
  const new({required this.vaquinhaId, super.key});

  /// Vaquinha cujo modelo é editado.
  final String vaquinhaId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          MensagemCobrancaCubit(getIt(), getIt(), vaquinhaId: vaquinhaId)
            ..carregar().ignore(),
      child: const _Editor(),
    );
  }
}

class _Editor extends StatefulWidget {
  const new();

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final _texto = TextEditingController();
  var _previa = false;

  MensagemCobrancaCubit get _cubit => context.read<MensagemCobrancaCubit>();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  /// Põe o [campo] no lugar do cursor, ou no fim se o campo nunca teve foco.
  void _inserir(String campo) {
    final atual = _texto.value;
    final sel = atual.selection;
    final inicio = sel.isValid ? sel.start : atual.text.length;
    final fim = sel.isValid ? sel.end : atual.text.length;
    final novo = atual.text.replaceRange(inicio, fim, campo);
    _texto.value = TextEditingValue(
      text: novo,
      selection: TextSelection.collapsed(offset: inicio + campo.length),
    );
    _cubit.texto(novo);
  }

  Future<void> _voltarAoPadrao(String padrao) async {
    final textos = AppLocalizations.of(context);
    final ok = await confirmar(
      context,
      titulo: textos.confirmarTextoPadraoTitulo,
      texto: textos.confirmarTextoPadraoTexto,
      rotuloConfirmar: textos.voltarTextoPadrao,
    );
    if (!ok || !mounted) return;
    _texto.text = padrao;
    _cubit.texto(padrao);
  }

  Future<void> _salvar() async {
    final textos = AppLocalizations.of(context);
    final mensageiro = ScaffoldMessenger.of(context);
    final r = await _cubit.salvar();
    if (r == null || !mounted) return;
    if (r case Falha(:final failure)) {
      return await mostrarFalha(context, failure);
    }
    context.pop();
    mensageiro
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(textos.alteracoesSalvas)));
  }

  Future<void> _sair() async {
    final textos = AppLocalizations.of(context);
    final sair = await confirmar(
      context,
      titulo: textos.sairSemSalvarTitulo,
      texto: textos.sairSemSalvarTexto,
      rotuloConfirmar: textos.sairSemSalvar,
      rotuloCancelar: textos.continuarEditando,
    );
    if (sair && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    return BlocConsumer<MensagemCobrancaCubit, MensagemCobrancaState>(
      listenWhen: (a, b) => a.carga != b.carga,
      listener: (_, s) {
        if (s.carga == Carga.pronto) _texto.text = s.texto;
      },
      builder: (context, s) => PopScope(
        canPop: !s.alterado,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_sair());
        },
        child: TelaBase(
          titulo: textos.mensagemCobrancaTitulo,
          rodape: s.carga == Carga.pronto
              ? BarraAcaoInferior(
                  rotulo: textos.salvarMensagem,
                  icone: Icons.check_rounded,
                  onPressed: _salvar,
                )
              : null,
          corpo: EstadoCarga(
            carga: s.carga,
            onTentarDeNovo: _cubit.carregar,
            conteudo: (_) => _conteudo(context, s),
          ),
        ),
      ),
    );
  }

  Widget _conteudo(BuildContext context, MensagemCobrancaState s) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final d = s.dados!;
    final semanal = d.vaquinha.semanal;
    final campos = <String, String>{
      textos.campoNomeBotao: '{nome}',
      textos.campoVaquinhaBotao: '{vaquinha}',
      if (semanal) textos.campoSemanaBotao: '{inicio} a {fim}',
      if (!semanal) textos.campoPrazoBotao: '{fim}',
      textos.campoValorBotao: '{valor}',
      textos.campoPixBotao: '{chave}',
    };
    final nome = d.exemplo ?? textos.nomeExemplo;
    final padrao = s.padrao!;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        CampoFormulario(
          rotulo: textos.campoMensagem,
          controller: _texto,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          onChanged: _cubit.texto,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(textos.inserirCampo, style: tema.textTheme.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final MapEntry(key: rotulo, value: campo) in campos.entries)
              OutlinedButton.icon(
                onPressed: () => _inserir(campo),
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  rotulo,
                  semanticsLabel: textos.inserirCampoSemantica(rotulo),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: () => setState(() => _previa = !_previa),
          icon: Icon(
            _previa ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          ),
          label: Text(_previa ? textos.esconderPrevia : textos.verComoFica),
        ),
        if (_previa) ...[
          const SizedBox(height: AppSpacing.md),
          Text(textos.previaPara(nome), style: tema.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            liveRegion: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tema.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppSpacing.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  MensagemCobranca.preencher(
                    modelo: s.texto,
                    vaquinha: d.vaquinha,
                    nome: nome,
                    periodo: d.periodo,
                    valor: d.valor,
                  ),
                  style: tema.textTheme.bodyLarge,
                ),
              ),
            ),
          ),
        ],
        if (s.texto.trim() != padrao) ...[
          const SizedBox(height: AppSpacing.xl),
          TextButton.icon(
            onPressed: () => _voltarAoPadrao(padrao),
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(textos.voltarTextoPadrao),
          ),
        ],
      ],
    );
  }
}
