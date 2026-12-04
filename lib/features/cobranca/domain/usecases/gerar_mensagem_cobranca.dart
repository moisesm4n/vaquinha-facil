import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/entities/mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Mensagem pronta para um participante num período (RF-34, RN-16).
typedef MensagemPronta = ({Participante participante, String texto});

/// Monta a mensagem de cobrança de um participante (RF-34, RN-16).
final class GerarMensagemCobranca {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._participantes, this._clock);

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final Clock _clock;

  /// Mensagem do participante [participanteId] no período [numero].
  ///
  /// Número nulo ou que não existe usa o período atual.
  Future<Result<MensagemPronta>> call(String participanteId, {int? numero}) {
    return protegido(() async {
      final participante = await _participantes.porId(participanteId);
      if (participante == null) return const Falha(NaoEncontrado());
      final vaquinha = await _vaquinhas.porId(participante.vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());

      final calendario = CalendarioVaquinha(vaquinha);
      final hoje = CalendarDate.hoje(_clock);
      final periodo = calendario.periodo(calendario.numeroValido(numero, hoje));
      return Sucesso((
        participante: participante,
        texto: MensagemCobranca.gerar(
          vaquinha: vaquinha,
          participante: participante,
          periodo: periodo,
        ),
      ));
    });
  }
}
