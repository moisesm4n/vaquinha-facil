import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';
import 'package:vaquinha_facil/shared/ui/layout_botoes.dart';

/// Data do pagamento com "Dia anterior", "Dia seguinte" e calendário.
///
/// Design 4.4: "Dia seguinte" some quando a data é hoje e o calendário
/// termina em hoje, porque o pagamento nunca é futuro (RN-11).
class SeletorDataPagamento extends StatelessWidget {
  /// Cria o seletor da [data], limitado a [primeiraData] e [hoje].
  const new({
    required this.data,
    required this.hoje,
    required this.primeiraData,
    required this.onChanged,
    super.key,
    this.erro,
  });

  /// Dia escolhido.
  final CalendarDate data;

  /// Último dia aceito.
  final CalendarDate hoje;

  /// Primeiro dia aceito.
  final CalendarDate primeiraData;

  /// Chamado com o novo dia.
  final ValueChanged<CalendarDate> onChanged;

  /// Frase de correção, se houver.
  final String? erro;

  static DateTime _dt(CalendarDate d) => DateTime(d.ano, d.mes, d.dia);

  Future<void> _calendario(BuildContext context) async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _dt(data),
      firstDate: _dt(primeiraData),
      lastDate: _dt(hoje),
    );
    if (escolhida != null) onChanged(CalendarDate.fromDateTime(escolhida));
  }

  @override
  Widget build(BuildContext context) {
    final textos = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final local = Localizations.localeOf(context).toLanguageTag();
    final dia = _dt(data);
    final semana = DateFormat.EEEE(local).format(dia);
    final curta = semana.replaceAll('-feira', '');
    final ehHoje = data == hoje;
    final visivel = ehHoje
        ? textos.dataHoje(curta, data.ddMmAaaa)
        : '${curta[0].toUpperCase()}${curta.substring(1)}, ${data.ddMmAaaa}';
    final extenso = DateFormat("EEEE, d 'de' MMMM 'de' y", local).format(dia);
    final leitura = textos.dataDoPagamentoSemantica(
      ehHoje ? textos.dataHojeSemantica(extenso) : extenso,
    );
    final anterior = data.isAfter(primeiraData);
    final erro = this.erro;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Semantics(
          liveRegion: true,
          label: leitura,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tema.colorScheme.surfaceContainer,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.control),
              ),
              border: erro == null
                  ? null
                  : Border.all(
                      color: tema.colorScheme.error,
                      width: AppSizes.bordaErro,
                    ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(visivel, style: tema.textTheme.titleMedium),
            ),
          ),
        ),
        if (erro != null)
          Text(
            erro,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.error,
            ),
          ),
        LayoutBuilder(
          builder: (context, c) {
            final botoes = [
              OutlinedButton.icon(
                onPressed: anterior ? () => onChanged(data.addDays(-1)) : null,
                icon: const Icon(Icons.chevron_left_rounded),
                label: Text(textos.diaAnterior),
              ),
              if (!ehHoje)
                OutlinedButton.icon(
                  onPressed: () => onChanged(data.addDays(1)),
                  icon: const Icon(Icons.chevron_right_rounded),
                  label: Text(textos.diaSeguinte),
                ),
            ];
            final ladoALado =
                botoes.length == 2 &&
                cabemLadoALado(context, c.maxWidth, [
                  textos.diaAnterior,
                  textos.diaSeguinte,
                ]);
            if (ladoALado) {
              return Row(
                spacing: AppSpacing.md,
                children: [for (final b in botoes) Expanded(child: b)],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: botoes,
            );
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => _calendario(context),
            icon: const Icon(Icons.calendar_month_rounded),
            label: Text(textos.escolherNoCalendario),
          ),
        ),
      ],
    );
  }
}
