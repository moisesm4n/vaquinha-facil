import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';

/// Acesso aos participantes guardados (SDD 6.3).
abstract interface class ParticipanteRepository {
  /// Participantes da vaquinha, inclusive os que saíram.
  Stream<List<Participante>> watchDaVaquinha(String vaquinhaId);

  /// Um participante, ou `null` se não existe.
  Future<Participante?> porId(String id);

  /// Participantes ativos da vaquinha (RN-07).
  Future<int> contarAtivos(String vaquinhaId);

  /// Participante ativo da vaquinha com o [telefone], fora [excetoId] (RF-19).
  Future<Participante?> ativoComTelefone(
    String vaquinhaId,
    PhoneNumber telefone, {
    String? excetoId,
  });

  /// Cria ou atualiza.
  Future<void> salvar(Participante participante);

  /// Grava a saída sem apagar pagamentos (RN-09).
  Future<void> marcarSaida(String id, CalendarDate data);
}
