import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/layout_botoes.dart';
import 'package:vaquinha_facil/shared/ui/status_chip.dart';

/// Linha de participante no relatório do período (Design 4.4).
///
/// Não usa `ListTile`, que limita a altura. Sem pagamento: "Marcar como
/// pago" e "Cobrar"; paga: "Ver pagamento". Botão sem ação não aparece.
class ParticipanteTile extends StatelessWidget {
  /// Cria a linha da [linha] do relatório.
  const new({
    required this.linha,
    required this.periodoTexto,
    required this.onTapNome,
    super.key,
    this.onMarcarPago,
    this.onCobrar,
    this.onVerPagamento,
    this.focoMarcar,
  });

  /// Pessoa, pagamento e situação.
  final LinhaRelatorio linha;

  /// "semana de dd/mm a dd/mm", lido pelo TalkBack.
  final String periodoTexto;

  /// Abre o histórico da pessoa.
  final VoidCallback onTapNome;

  /// Abre a folha de pagamento (RF-21).
  final VoidCallback? onMarcarPago;

  /// Abre a cobrança no WhatsApp (RF-32).
  final VoidCallback? onCobrar;

  /// Abre o pagamento em edição (RF-22).
  final VoidCallback? onVerPagamento;

  /// Foco do "Marcar como pago", para a tela movê-lo (Design 7.2).
  final FocusNode? focoMarcar;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final p = linha.participante;
    final pagamento = linha.pagamento;
    final situacao = switch (linha.situacao) {
      SituacaoPagamento.pago => textos.seloPago,
      SituacaoPagamento.pendente => textos.seloPendente,
      SituacaoPagamento.atrasado => textos.seloAtrasado,
    };
    final falta = linha.falta;
    final faltaTexto = falta == null
        ? null
        : textos.faltaValor(falta.formatado);
    final leitura = pagamento == null
        ? textos.linhaParticipanteSemantica(
                p.nome,
                p.telefone.formatado,
                situacao,
                periodoTexto,
              ) +
              (faltaTexto == null ? '' : ' $faltaTexto.')
        : '${p.nome}, ${textos.pagoEm(pagamento.dataPagamento.ddMmAaaa)}.';
    final verPagamento = onVerPagamento;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: leitura,
            excludeSemantics: true,
            child: InkWell(
              onTap: onTapNome,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.touch),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(p.nome, style: tema.textTheme.titleMedium),
                      if (pagamento == null) ...[
                        Text(
                          p.telefone.formatado,
                          style: tema.textTheme.bodyMedium,
                        ),
                        // Com valor, quanto falta na semana (RN-21).
                        if (faltaTexto != null)
                          Text(faltaTexto, style: tema.textTheme.bodyMedium),
                      ] else
                        Text(
                          textos.pagoEm(pagamento.dataPagamento.ddMmAaaa),
                          style: tema.textTheme.bodyMedium,
                        ),
                      StatusChip(linha.situacao),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: pagamento == null
                ? _BotoesPendente(
                    nome: p.nome,
                    onMarcarPago: onMarcarPago,
                    onCobrar: onCobrar,
                    focoMarcar: focoMarcar,
                  )
                : verPagamento == null
                ? const SizedBox.shrink()
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: verPagamento,
                      child: Text(
                        textos.verPagamento,
                        semanticsLabel: textos.verPagamentoSemantica(p.nome),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// "Marcar como pago" (flex 3) e "Cobrar" (flex 2), ou empilhados.
class _BotoesPendente extends StatelessWidget {
  const new({
    required this.nome,
    required this.onMarcarPago,
    required this.onCobrar,
    required this.focoMarcar,
  });

  final String nome;
  final VoidCallback? onMarcarPago;
  final VoidCallback? onCobrar;
  final FocusNode? focoMarcar;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final marcar = onMarcarPago == null
        ? null
        : FilledButton.icon(
            focusNode: focoMarcar,
            onPressed: onMarcarPago,
            icon: const Icon(Icons.check_rounded),
            label: Text(
              textos.marcarComoPago,
              semanticsLabel: textos.marcarComoPagoSemantica(nome),
            ),
          );
    final cobrar = onCobrar == null
        ? null
        : OutlinedButton.icon(
            onPressed: onCobrar,
            icon: const Icon(Icons.chat_rounded),
            label: Text(
              textos.cobrar,
              semanticsLabel: textos.cobrarSemantica(nome),
            ),
          );
    if (marcar == null && cobrar == null) return const SizedBox.shrink();
    if (marcar == null || cobrar == null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: marcar ?? cobrar,
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        final ladoALado = cabemLadoALado(
          context,
          c.maxWidth,
          [textos.marcarComoPago, textos.cobrar],
          proporcoes: const [3, 2],
        );
        if (ladoALado) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              Expanded(flex: 3, child: marcar),
              Expanded(flex: 2, child: cobrar),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [marcar, cobrar],
        );
      },
    );
  }
}
