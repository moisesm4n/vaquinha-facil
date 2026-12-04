import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Diz se a vaquinha aceita mais uma pessoa, antes de abrir o formulário.
///
/// Limite atingido: o formulário nem abre (HU-03, RF-16, RN-14).
final class VerificarAdicaoParticipante {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._participantes, this._clock);

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final Clock _clock;

  /// Devolve a vaquinha se aceita; senão [LimiteAtingido] ou
  /// [VaquinhaEncerrada].
  Future<Result<Vaquinha>> call(String vaquinhaId) {
    return protegido(() async {
      final vaquinha = await _vaquinhas.porId(vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());
      if (vaquinha.encerradaEmDia(CalendarDate.hoje(_clock))) {
        return const Falha(VaquinhaEncerrada());
      }
      final limite = vaquinha.limiteParticipantes;
      if (limite != null &&
          await _participantes.contarAtivos(vaquinhaId) >= limite) {
        return Falha(LimiteAtingido(limite));
      }
      return Sucesso(vaquinha);
    });
  }
}
