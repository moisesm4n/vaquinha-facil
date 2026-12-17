import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/di.dart';
import 'package:vaquinha_facil/app/rotas.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/participantes/presentation/cubit/historico_cubit.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/historico_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/aviso_card.dart';
import 'package:vaquinha_facil/shared/ui/avisos_pagamento.dart';
import 'package:vaquinha_facil/shared/ui/barra_superior.dart';
import 'package:vaquinha_facil/shared/ui/estado_carga.dart';
import 'package:vaquinha_facil/shared/ui/estado_vazio.dart';
import 'package:vaquinha_facil/shared/ui/status_chip.dart';
import 'package:vaquinha_facil/shared/ui/textos_periodo.dart';

/// Histórico do participante (RF-27, Design 5.7).
///
/// Marca semanas antigas (RF-23), abre pagamentos e cobra a pessoa.
class ParticipanteHistoricoPage extends StatelessWidget {
  /// Cria a tela do [participanteId] na [vaquinhaId].
  const new({
    required this.vaquinhaId,
    required this.participanteId,
    required this.abrirPagamento,
    super.key,
  });

  /// Vaquinha do participante.
  final String vaquinhaId;

  /// Participante exibido.
  final String participanteId;

  /// Abre a folha de pagamento, entregue pelo router.
  final AbrirPagamento abrirPagamento;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HistoricoCubit(
        getIt(),
        getIt(),
        getIt(),
        participanteId: participanteId,
      )..carregar().ignore(),
      child: BlocBuilder<HistoricoCubit, HistoricoState>(
        builder: (context, s) {
          final textos = AppLocalizations.of(context);
          final cubit = context.read<HistoricoCubit>();
          final h = s.historico;
          return TelaBase(
            titulo: h?.participante.nome ?? textos.participanteHistoricoTitulo,
            acoes: [
              if (h != null)
                AcaoBarra(
                  rotulo: textos.editar,
                  icone: Icons.edit_rounded,
                  onPressed: () async {
                    await context.pushNamed(
                      Rotas.participanteEditar,
                      pathParameters: {
                        ParametrosRota.vaquinhaId: vaquinhaId,
                        ParametrosRota.participanteId: participanteId,
                      },
                    );
                    await cubit.carregar();
                  },
                ),
            ],
            corpo: EstadoCarga(
              carga: s.carga,
              onTentarDeNovo: cubit.carregar,
              conteudo: (_) => _Historico(h!, abrirPagamento),
            ),
          );
        },
      ),
    );
  }
}

class _Historico extends StatelessWidget {
  const new(this.h, this.abrirPagamento);

  final HistoricoParticipante h;
  final AbrirPagamento abrirPagamento;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final cubit = context.read<HistoricoCubit>();
    final p = h.participante;
    final saida = p.saidaEm;
    // Cobra só quem deve a semana atual (RF-32).
    final atual = h.atual;
    final podeCobrar =
        saida == null &&
        atual != null &&
        atual.situacao != SituacaoPagamento.pago;
    final comValor = h.vaquinha.temValor;

    Future<void> pagamento(PeriodoDoHistorico item) async {
      final r = await abrirPagamento(
        context,
        participanteId: p.id,
        numeroPeriodo: item.periodo.numero,
        // Com valor, a semana paga abre o pagamento que a quitou (RN-21).
        pagamentoId: comValor ? item.pagamento?.id : null,
      );
      // O histórico não observa o banco: relê depois da folha.
      await cubit.carregar();
      if (r != null && context.mounted) {
        avisarPagamento(context, r, desfazer: cubit.desfazer);
      }
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (saida != null) ...[
          AvisoCard(
            texto: textos.avisoParticipanteRemovido(saida.ddMmAaaa),
            tipo: TipoAviso.atencao,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(p.telefone.formatado, style: tema.textTheme.bodyLarge),
        Text(
          textos.participaDesde(p.entradaEm.ddMmAaaa),
          style: tema.textTheme.bodyLarge,
        ),
        if (saida != null)
          Text(textos.saiuEm(saida.ddMmAaaa), style: tema.textTheme.bodyLarge),
        if (h.saldo case final saldo?) ...[
          const SizedBox(height: AppSpacing.md),
          _CartaoSaldo(saldo),
        ],
        if (podeCobrar) ...[
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => cobrarComAviso(context, cubit.cobrar),
              icon: const Icon(Icons.chat_rounded),
              label: Text(
                textos.cobrar,
                semanticsLabel: textos.cobrarSemantica(p.nome),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (h.periodos.isEmpty)
          EstadoVazio(
            icone: Icons.event_rounded,
            titulo: textos.historicoVazio,
            texto: '',
          ),
        for (final item in h.periodos)
          Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Text(
                    textoDoPeriodo(textos, h.vaquinha, item.periodo),
                    style: tema.textTheme.titleMedium,
                  ),
                  StatusChip(item.situacao),
                  if (comValor ? _detalheSaldo(textos, item) : null
                      case final texto?)
                    Text(texto, style: tema.textTheme.bodyMedium),
                  if (item.pagamento case final g?) ...[
                    Text(
                      textos.pagoEm(g.dataPagamento.ddMmAaaa),
                      style: tema.textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () => pagamento(item),
                      child: Text(
                        textos.verPagamento,
                        semanticsLabel: textos.verPagamentoSemantica(p.nome),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: AppSpacing.xs),
                    FilledButton.icon(
                      onPressed: () => pagamento(item),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(
                        textos.marcarComoPago,
                        semanticsLabel: textos.marcarComoPagoSemantica(p.nome),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// "Coberta pelo crédito", "A pagar R\$ X" ou "Falta R\$ X" (RN-21).
String? _detalheSaldo(AppLocalizations textos, PeriodoDoHistorico item) {
  final falta = item.falta;
  if (item.futuro && item.situacao == SituacaoPagamento.pago) {
    return item.pagamento == null ? null : textos.cobertaPeloCredito;
  }
  if (falta == null) return null;
  return item.futuro
      ? textos.aPagarValor(falta.formatado)
      : textos.faltaValor(falta.formatado);
}

/// Quanto a pessoa pagou e o crédito ou o que está em aberto (RN-21).
class _CartaoSaldo extends StatelessWidget {
  const new(this.saldo);

  final ResumoSaldo saldo;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final (:pago, :credito, :emAberto) = saldo;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(
              textos.pagouAteAgora(pago.formatado),
              style: tema.textTheme.titleMedium,
            ),
            if (emAberto.positivo)
              Text(
                textos.emAbertoValor(emAberto.formatado),
                style: tema.textTheme.bodyLarge,
              )
            else if (credito.positivo)
              Text(
                textos.creditoValor(credito.formatado),
                style: tema.textTheme.bodyLarge,
              )
            else
              Text(textos.emDia, style: tema.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
