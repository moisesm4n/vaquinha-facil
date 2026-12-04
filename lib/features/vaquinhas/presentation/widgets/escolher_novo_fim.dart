import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/theme/app_tokens.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// Pergunta o novo fim ao reabrir uma vaquinha cujo fim já passou (RN-14).
///
/// Devolve `null` se a pessoa cancelar.
Future<NovoFim?> escolherNovoFim(
  BuildContext context,
  CalendarDate hoje,
) async {
  final textos = AppLocalizations.of(context);
  final escolha = await showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      title: Text(textos.reabrirFimPassouTitulo),
      content: Text(textos.reabrirFimPassouTexto),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(1),
              child: Text(textos.escolherNovaData, textAlign: TextAlign.center),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(2),
              child: Text(textos.ficarSemFim, textAlign: TextAlign.center),
            ),
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(textos.cancelar),
            ),
          ],
        ),
      ],
    ),
  );
  if (escolha == 2) return const RemoverFim();
  if (escolha != 1 || !context.mounted) return null;
  final data = await showDatePicker(
    context: context,
    initialDate: DateTime(hoje.ano, hoje.mes, hoje.dia),
    firstDate: DateTime(hoje.ano, hoje.mes, hoje.dia),
    lastDate: DateTime(hoje.ano + 5, hoje.mes, hoje.dia),
  );
  return data == null ? null : TrocarFim(CalendarDate.fromDateTime(data));
}
