import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/app/theme/status_colors.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/situacao_pagamento.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Selo de situação: ícone e palavra, nunca só cor (RNF-06).
///
/// Não é tocável. O TalkBack lê só a palavra.
class StatusChip extends StatelessWidget {
  /// Selo da [situacao] de pagamento.
  const new(SituacaoPagamento this.situacao, {super.key});

  /// Selo neutro de vaquinha encerrada.
  const new encerrada({super.key}) : situacao = null;

  /// Situação exibida; nula no selo "Encerrada".
  final SituacaoPagamento? situacao;

  @override
  Widget build(BuildContext context) {
    final cores = context.statusColors;
    final textos = AppLocalizations.of(context);
    final (icone, texto, fundo, frente) = switch (situacao) {
      SituacaoPagamento.pago => (
        Icons.check_circle_rounded,
        textos.seloPago,
        cores.pagoContainer,
        cores.onPagoContainer,
      ),
      SituacaoPagamento.pendente => (
        Icons.schedule_rounded,
        textos.seloPendente,
        cores.pendenteContainer,
        cores.onPendenteContainer,
      ),
      SituacaoPagamento.atrasado => (
        Icons.error_rounded,
        textos.seloAtrasado,
        cores.atrasadoContainer,
        cores.onAtrasadoContainer,
      ),
      null => (
        Icons.lock_rounded,
        textos.seloEncerrada,
        cores.encerradaContainer,
        cores.onEncerradaContainer,
      ),
    };
    final estilo = Theme.of(context).textTheme.labelMedium;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.chipMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.chipHorizontal,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: AppSizes.chipIcon, color: frente),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(texto, style: estilo?.copyWith(color: frente)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
