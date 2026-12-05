import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// O que a folha de pagamento mostra ao abrir (Design 5.5).
typedef PagamentoDoPeriodo = ({
  Vaquinha vaquinha,
  Participante participante,
  Periodo periodo,
  Pagamento? pagamento,
  CalendarDate hoje,
});

/// Lê pessoa, período e o pagamento que já houver nele (SDD 7.1, RN-08).
final class ObterPagamentoDoPeriodo {
  /// Cria o caso de uso.
  const new(
    this._vaquinhas,
    this._participantes,
    this._pagamentos,
    this._clock,
  );

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Dados da folha do participante [participanteId] no período [numero].
  Future<Result<PagamentoDoPeriodo>> call(String participanteId, int numero) {
    return protegido(() async {
      final participante = await _participantes.porId(participanteId);
      if (participante == null) return const Falha(NaoEncontrado());
      final vaquinha = await _vaquinhas.porId(participante.vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());
      return Sucesso((
        vaquinha: vaquinha,
        participante: participante,
        periodo: CalendarioVaquinha(vaquinha).periodo(numero),
        pagamento: await _pagamentos.doPeriodo(participanteId, numero),
        hoje: CalendarDate.hoje(_clock),
      ));
    });
  }
}
