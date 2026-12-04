import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/app/theme/status_colors.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/status_chip.dart';
import 'package:vaquinha_facil/shared/ui/textos_periodo.dart';

/// Cartão de vaquinha do Início; o cartão inteiro é o alvo (Design 4.4).
class VaquinhaCard extends StatelessWidget {
  /// Cria o cartão do [resumo].
  const new({required this.resumo, required this.onTap, super.key});

  /// Vaquinha e totais do período atual.
  final VaquinhaResumo resumo;

  /// Abre o Detalhe.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final cores = context.statusColors;
    final v = resumo.vaquinha;
    final periodo = resumo.comecaDepois
        ? textos.comecaEm(resumo.periodo.inicio.ddMm)
        : textoDoPeriodo(textos, v, resumo.periodo);
    final temGente = resumo.participantes > 0;
    final pagaram = textos.pagaram(resumo.pagos, resumo.participantes);
    final situacao = resumo.faltam == 0
        ? textos.todosPagaram
        : textos.faltamCartao(resumo.faltam);
    final fim = v.fimEfetivo;

    return Semantics(
      button: true,
      label: textos.cartaoSemantica(
        v.titulo,
        resumo.encerrada && fim != null
            ? textos.encerradaEm(fim.ddMmAaaa)
            : periodo,
        temGente ? '$pagaram, ${situacao.toLowerCase()}' : pagaram,
      ),
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 120),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.titulo, style: tema.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  if (resumo.encerrada) ...[
                    const StatusChip.encerrada(),
                    if (fim != null)
                      Text(
                        textos.encerradaEm(fim.ddMmAaaa),
                        style: tema.textTheme.bodyMedium,
                      ),
                  ] else
                    Text(periodo, style: tema.textTheme.bodyMedium),
                  if (temGente) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpacing.xs),
                      child: LinearProgressIndicator(
                        value: resumo.pagos / resumo.participantes,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Text(pagaram, style: tema.textTheme.titleSmall),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.md,
                    children: [
                      if (temGente)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              resumo.faltam == 0
                                  ? Icons.check_circle_rounded
                                  : Icons.schedule_rounded,
                              color: resumo.faltam == 0
                                  ? cores.pago
                                  : cores.pendente,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                situacao,
                                style: tema.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              textos.abrir,
                              style: tema.textTheme.labelLarge?.copyWith(
                                color: tema.colorScheme.primary,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: tema.colorScheme.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
