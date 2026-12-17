import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/layout_botoes.dart';
import 'package:vaquinha_facil/shared/ui/textos_periodo.dart';

/// Faixa com a semana exibida e a navegação entre semanas (Design 4.4).
///
/// Sem recorrência, mostra só "Período único" ou o prazo (HU-02).
class BarraPeriodo extends StatelessWidget {
  /// Cria a barra.
  const new({
    required this.vaquinha,
    required this.periodo,
    required this.numeroAtual,
    required this.numeroMaximo,
    required this.comecaDepois,
    required this.onIrPara,
    super.key,
  });

  /// Vaquinha exibida.
  final Vaquinha vaquinha;

  /// Período exibido.
  final Periodo periodo;

  /// Período atual.
  final int numeroAtual;

  /// Último período navegável: o atual mais 3 semanas (RF-29).
  final int numeroMaximo;

  /// O período exibido ainda não começou (RN-04, RF-29).
  final bool comecaDepois;

  /// Troca para o período de número dado.
  final ValueChanged<int> onIrPara;

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final n = periodo.numero;
    final semanal = vaquinha.semanal;
    final calendario = CalendarioVaquinha(vaquinha);
    final selo = !semanal
        ? null
        : comecaDepois
        ? textos.comecaEm(periodo.inicio.ddMm)
        : n == numeroAtual
        ? textos.semanaAtual
        : n == numeroAtual - 1
        ? textos.semanaPassada
        : null;

    Widget botao(int alvo, String rotulo, IconData icone, String leitura) {
      return Semantics(
        button: true,
        label: leitura,
        excludeSemantics: true,
        child: OutlinedButton.icon(
          onPressed: () => onIrPara(alvo),
          icon: Icon(icone),
          label: Text(rotulo, textAlign: TextAlign.center),
        ),
      );
    }

    return ColoredBox(
      color: tema.colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(
                textoDoPeriodo(textos, vaquinha, periodo),
                style: tema.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
            ),
            if (selo != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Center(child: _Selo(selo)),
            ],
            if (semanal && (n > 1 || n < numeroMaximo)) ...[
              const SizedBox(height: AppSpacing.md),
              LayoutBuilder(
                builder: (context, c) {
                  final anterior = n > 1
                      ? botao(
                          n - 1,
                          textos.semanaAnterior,
                          Icons.chevron_left_rounded,
                          _leitura(
                            textos.semanaAnteriorSemantica,
                            calendario,
                            n - 1,
                          ),
                        )
                      : null;
                  final proxima = n < numeroMaximo
                      ? botao(
                          n + 1,
                          textos.proximaSemana,
                          Icons.chevron_right_rounded,
                          _leitura(
                            textos.proximaSemanaSemantica,
                            calendario,
                            n + 1,
                          ),
                        )
                      : null;
                  final ladoALado = cabemLadoALado(context, c.maxWidth, [
                    textos.semanaAnterior,
                    textos.proximaSemana,
                  ]);
                  if (!ladoALado) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.md,
                      children: [?anterior, ?proxima],
                    );
                  }
                  // Cada botão tem sua metade fixa: o outro não muda de lugar.
                  return Row(
                    spacing: AppSpacing.md,
                    children: [
                      Expanded(child: anterior ?? const SizedBox.shrink()),
                      Expanded(child: proxima ?? const SizedBox.shrink()),
                    ],
                  );
                },
              ),
            ],
            if (semanal && n != numeroAtual) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => onIrPara(numeroAtual),
                child: Text(textos.voltarParaEstaSemana),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _leitura(
    String Function(String, String) frase,
    CalendarioVaquinha calendario,
    int numero,
  ) {
    final p = calendario.periodo(numero);
    return frase(p.inicio.ddMm, p.fim!.ddMm);
  }
}

class _Selo extends StatelessWidget {
  const new(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.chipHorizontal,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          texto,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: scheme.onPrimaryContainer),
        ),
      ),
    );
  }
}
