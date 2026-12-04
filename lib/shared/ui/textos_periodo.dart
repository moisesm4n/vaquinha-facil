import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/l10n/gen/app_localizations.dart';

/// "Semana de dd/mm a dd/mm", "Até dd/mm/aaaa" ou "Período único" (RN-17).
String textoDoPeriodo(
  AppLocalizations textos,
  Vaquinha vaquinha,
  Periodo periodo,
) {
  final fim = periodo.fim;
  if (vaquinha.semanal) return textos.semanaDe(periodo.inicio.ddMm, fim!.ddMm);
  return fim == null ? textos.periodoUnico : textos.ateData(fim.ddMmAaaa);
}
