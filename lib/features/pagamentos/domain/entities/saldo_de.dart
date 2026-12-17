import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Saldo de uma pessoa da [vaquinha] até o período [ate] (RN-21).
///
/// [todos] são os participantes da vaquinha, quem saiu inclusive: o total a
/// dividir depende de quantos participam (RN-22). Nulo se a pessoa
/// [participanteId] não está entre eles.
SaldoParticipante? saldoDe(
  Vaquinha vaquinha,
  String participanteId,
  List<ParticipanteComPagamentos> todos, {
  required CalendarDate hoje,
  required int ate,
}) {
  final dele = todos
      .where((p) => p.participante.id == participanteId)
      .firstOrNull;
  if (dele == null) return null;
  return SaldoParticipante.calcular(
    devidos: TabelaDevidos(vaquinha, [for (final p in todos) p.participante]),
    participante: dele.participante,
    pagamentos: dele.pagamentos,
    hoje: hoje,
    ate: ate,
  );
}

/// Saldo lido do repositório, para quem não observa os pagamentos.
extension SaldoDoRepositorio on PagamentoRepository {
  /// Como [saldoDe], com os pagamentos de agora da [vaquinha].
  Future<SaldoParticipante?> lerSaldo(
    Vaquinha vaquinha,
    String participanteId, {
    required CalendarDate hoje,
    required int ate,
  }) async => saldoDe(
    vaquinha,
    participanteId,
    await watchPorParticipante(vaquinha.id).primeiro(),
    hoje: hoje,
    ate: ate,
  );
}
