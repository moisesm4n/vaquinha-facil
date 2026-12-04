import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';

/// Remove o participante gravando a saída; pagamentos ficam (RF-18, RN-09).
final class RemoverParticipante {
  /// Cria o caso de uso.
  const new(this._participantes, this._clock);

  final ParticipanteRepository _participantes;
  final Clock _clock;

  /// Marca a saída do participante [id] hoje; já removido não muda.
  Future<Result<void>> call(String id) {
    return protegido(() async {
      final atual = await _participantes.porId(id);
      if (atual == null) return const Falha(NaoEncontrado());
      if (atual.ativo) {
        await _participantes.marcarSaida(id, CalendarDate.hoje(_clock));
      }
      return const Sucesso(null);
    });
  }
}
