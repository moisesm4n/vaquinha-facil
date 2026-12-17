import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/limites_entrada.dart';
import 'package:vaquinha_facil/features/participantes/presentation/cubit/participante_form_cubit.dart';
import 'package:vaquinha_facil/features/participantes/presentation/widgets/erros_participante.dart';
import 'package:vaquinha_facil/features/participantes/presentation/widgets/secao_contribuicoes.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';
import 'package:vaquinha_facil/shared/ui/avisos_pagamento.dart';
import 'package:vaquinha_facil/shared/ui/barra_acao_inferior.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/campo_data.dart';
import 'package:vaquinha_facil/shared/ui/campo_formulario.dart';
import 'package:vaquinha_facil/shared/ui/confirmacao_dialog.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/falhas.dart';
import 'package:vaquinha_facil/shared/ui/mascaras.dart';

/// Adicionar ou editar participante (RF-13 a RF-19, Design 5.6).
class ParticipanteFormPage extends StatelessWidget {
  /// Cria a tela; com [participanteId], edita o participante existente.
  const new({
    required this.vaquinhaId,
    super.key,
    this.participanteId,
    this.abrirPagamento,
  });

  /// Vaquinha do participante.
  final String vaquinhaId;

  /// Participante em edição; nulo ao adicionar.
  final String? participanteId;

  /// Abre a folha de pagamento das contribuições, na edição (RF-25).
  final AbrirPagamento? abrirPagamento;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ParticipanteFormCubit(
        adicionar: getIt(),
        editar: getIt(),
        obter: getIt(),
        remover: getIt(),
        verificar: getIt(),
        contatos: getIt(),
        clock: getIt(),
        vaquinhaId: vaquinhaId,
        participanteId: participanteId,
      )..carregar().ignore(),
      child: _FormView(abrirPagamento),
    );
  }
}

class _FormView extends StatefulWidget {
  const new(this.abrirPagamento);

  final AbrirPagamento? abrirPagamento;

  @override
  State<_FormView> createState() => _FormViewState();
}

class _FormViewState extends State<_FormView> {
  final _nome = TextEditingController();
  final _telefone = TextEditingController();

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  ParticipanteFormCubit get _cubit => context.read<ParticipanteFormCubit>();

  Future<void> _tratar(EventoParticipanteForm evento) async {
    final textos = AppLocalizations.of(context);
    switch (evento) {
      case ParticipanteSalvo(:final novo):
        mostrarAviso(
          context,
          novo ? textos.participanteAdicionado : textos.alteracoesSalvas,
        );
        context.pop();
      case TelefoneRepetido(:final nome):
        final continuar = await confirmar(
          context,
          titulo: textos.telefoneDuplicadoTitulo,
          texto: textos.telefoneDuplicadoTexto(nome),
          rotuloConfirmar: textos.cadastrarMesmoAssim,
        );
        if (continuar) await _cubit.salvar(confirmarDuplicado: true);
      case ParticipanteRemovido(:final nome):
        mostrarAviso(context, textos.participanteRemovido(nome));
        context.pop();
      case FalhaParticipanteForm(:final failure):
        await mostrarFalha(context, failure);
        // Limite ou vaquinha encerrada ao abrir: o formulário não fica (HU-03).
        if (mounted &&
            _cubit.state.carga == Carga.pronto &&
            !_cubit.state.edicao &&
            !_cubit.state.alterado) {
          context.pop();
        }
    }
  }

  /// Explica antes do pedido do Android e preenche com o contato (RF-15).
  Future<void> _agenda() async {
    final textos = AppLocalizations.of(context);
    if (!await _cubit.temAcessoContatos()) {
      if (!mounted) return;
      final ok = await confirmar(
        context,
        titulo: textos.pedidoContatosTitulo,
        texto: textos.pedidoContatosTexto,
        rotuloConfirmar: textos.continuar,
        rotuloCancelar: textos.agoraNao,
      );
      if (!ok || !mounted) return;
    }
    final r = await _cubit.escolherContato();
    if (!mounted) return;
    switch (r) {
      case Sucesso(valor: final c?):
        if (c.nome.isNotEmpty) _nome.text = c.nome;
        if (c.telefone case final t?) _telefone.text = t;
      case Sucesso():
        break;
      case Falha(failure: ContatosNegado()):
        mostrarAviso(context, textos.semAcessoAgenda);
      case Falha(:final failure):
        await mostrarFalha(context, failure);
    }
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
    return BlocConsumer<ParticipanteFormCubit, ParticipanteFormState>(
      listenWhen: (a, b) => a.evento != b.evento || a.carga != b.carga,
      listener: (context, s) {
        if (s.carga == Carga.pronto &&
            s.original != null &&
            _nome.text.isEmpty) {
          _nome.text = s.nome;
          _telefone.text = s.telefone;
        }
        final evento = s.evento;
        if (evento != null) unawaited(_tratar(evento));
      },
      builder: (context, s) => PopScope(
        canPop: !s.alterado,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_sair());
        },
        child: TelaBase(
          titulo: _cubit.participanteId == null
              ? textos.participanteNovoTitulo
              : textos.participanteEditarTitulo,
          rodape: s.carga == Carga.pronto
              ? BarraAcaoInferior(
                  rotulo: textos.salvarParticipante,
                  icone: Icons.check_rounded,
                  onPressed: _cubit.salvar,
                )
              : null,
          corpo: EstadoCarga(
            carga: s.carga,
            onTentarDeNovo: _cubit.carregar,
            conteudo: (_) => _campos(context, s),
          ),
        ),
      ),
    );
  }

  /// Explica a data máxima de "Participa desde" quando ela não é hoje.
  String _ajudaEntrada(
    AppLocalizations textos,
    LimitesEntrada limites, {
    required bool edicao,
  }) {
    final maxima = limites.maxima;
    if (limites.primeiroPago case final pago?
        when maxima == limites.ultimoDiaPago) {
      return limites.semanal
          ? textos.ajudaEntradaAtePagamento(
              pago.inicio.ddMmAaaa,
              maxima.ddMmAaaa,
            )
          : textos.ajudaEntradaAtePagamentoUnico(maxima.ddMmAaaa);
    }
    if (maxima == limites.saida) {
      return textos.ajudaEntradaAteSaida(maxima.ddMmAaaa);
    }
    return edicao
        ? textos.ajudaParticipaDesdeEdicao
        : textos.ajudaParticipaDesde;
  }

  Widget _campos(BuildContext context, ParticipanteFormState s) {
    final textos = AppLocalizations.of(context);
    String? erro(String campo) =>
        mensagemErroParticipante(textos, s.erros[campo]);
    final limites = s.limites;
    final original = s.original;
    final cor = Theme.of(context).colorScheme.error;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        OutlinedButton.icon(
          onPressed: _agenda,
          icon: const Icon(Icons.contacts_rounded),
          label: Text(textos.escolherDaAgenda),
        ),
        const SizedBox(height: AppSpacing.lg),
        CampoFormulario(
          rotulo: textos.campoNome,
          controller: _nome,
          textInputAction: TextInputAction.next,
          erro: erro(FormularioParticipante.campoNome),
          onChanged: _cubit.nome,
        ),
        const SizedBox(height: AppSpacing.lg),
        CampoFormulario(
          rotulo: textos.campoTelefone,
          controller: _telefone,
          dica: '(11) 98765-4321',
          keyboardType: TextInputType.phone,
          inputFormatters: const [MascaraTelefone()],
          erro: erro(FormularioParticipante.campoTelefone),
          onChanged: _cubit.telefone,
        ),
        if (limites != null) ...[
          const SizedBox(height: AppSpacing.lg),
          CampoData(
            rotulo: textos.participaDesdeCampo,
            valor: s.entrada ?? s.hoje,
            primeiraData: limites.minima,
            ultimaData: limites.maxima,
            ajuda: _ajudaEntrada(textos, limites, edicao: original != null),
            erro: erro(FormularioParticipante.campoEntrada),
            onChanged: _cubit.entrada,
          ),
        ],
        if (original != null)
          if (widget.abrirPagamento case final abrir?)
            SecaoContribuicoes(
              vaquinhaId: original.vaquinhaId,
              participanteId: original.id,
              abrirPagamento: abrir,
            ),
        if (original != null && original.ativo) ...[
          const SizedBox(height: AppSpacing.xxl),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: cor,
              side: BorderSide(color: cor, width: AppSizes.borda),
            ),
            onPressed: () async {
              final ok = await confirmar(
                context,
                titulo: textos.confirmarRemoverTitulo(original.nome),
                texto: textos.confirmarRemoverTexto(original.nome),
                rotuloConfirmar: textos.botaoRemover,
                destrutivo: true,
              );
              if (ok) await _cubit.remover();
            },
            icon: const Icon(Icons.person_remove_rounded),
            label: Text(textos.removerDaVaquinha),
          ),
        ],
      ],
    );
  }
}
