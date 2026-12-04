import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Início do último período com pagamento: o menor fim aceito (RN-19).
///
/// Usa só a recorrência, porque o fim gravado é o que está sendo trocado.
Future<CalendarDate?> inicioDaUltimaSemanaPaga(
  VaquinhaRepository repositorio,
  Vaquinha vaquinha,
) async {
  final maior = await repositorio.maiorPeriodoPago(vaquinha.id);
  if (maior == null) return null;
  final semFim = vaquinha.copyWith(
    dataFinalizacao: () => null,
    encerradaEm: () => null,
  );
  return CalendarioVaquinha(semFim).periodo(maior).inicio;
}
