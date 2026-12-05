import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/app/theme/status_colors.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Resumo do período: quantos pagaram, progresso e valores (RF-30).
///
/// É relido pelo TalkBack quando muda (`liveRegion`).
class ResumoPeriodoCard extends StatelessWidget {
  /// Cria o cartão do [resumo].
  const new({required this.resumo, super.key, this.foco});

  /// Totais do período.
  final ResumoPeriodo resumo;

  /// Recebe o foco quando não sobra ninguém para marcar (Design 7.2).
  final FocusNode? foco;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final cores = context.statusColors;
    final todos = resumo.faltam == 0 && resumo.total > 0;
    final arrecadado = resumo.arrecadado;
    final pendente = resumo.pendente;
    final valores = [
      if (arrecadado != null) textos.arrecadado(arrecadado.semSimbolo),
      if (pendente != null && pendente.positivo)
        textos.falta(pendente.semSimbolo),
    ];
    return Focus(
      focusNode: foco,
      canRequestFocus: foco != null,
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  textos.pagaram(resumo.pagos, resumo.total),
                  style: tema.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    minHeight: 12,
                    value: resumo.total == 0 ? 0 : resumo.pagos / resumo.total,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (todos)
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: cores.pago),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          textos.todosPagaramSemana,
                          style: tema.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    textos.faltamPessoas(resumo.faltam),
                    style: tema.textTheme.bodyLarge,
                  ),
                if (valores.isNotEmpty)
                  Text(valores.join(' · '), style: tema.textTheme.bodyLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
