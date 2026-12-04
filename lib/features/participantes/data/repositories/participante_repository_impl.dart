import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/participantes/data/datasources/participante_dao.dart';
import 'package:vaquinha_facil/features/participantes/data/models/participante_model.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';

/// [ParticipanteRepository] sobre o Drift.
final class ParticipanteRepositoryImpl implements ParticipanteRepository {
  /// Cria o repositório.
  const new(this._dao);

  final ParticipanteDao _dao;

  @override
  Stream<List<Participante>> watchDaVaquinha(String vaquinhaId) => _dao
      .watchDaVaquinha(vaquinhaId)
      .map((linhas) => [for (final l in linhas) l.paraEntidade()]);

  @override
  Future<Participante?> porId(String id) async =>
      (await _dao.porId(id))?.paraEntidade();

  @override
  Future<int> contarAtivos(String vaquinhaId) => _dao.contarAtivos(vaquinhaId);

  @override
  Future<Participante?> ativoComTelefone(
    String vaquinhaId,
    PhoneNumber telefone, {
    String? excetoId,
  }) async {
    final linha = await _dao.ativoComTelefone(
      vaquinhaId,
      telefone.e164,
      excetoId: excetoId,
    );
    return linha?.paraEntidade();
  }

  @override
  Future<void> salvar(Participante participante) =>
      _dao.salvar(participante.paraLinha());

  @override
  Future<void> marcarSaida(String id, CalendarDate data) =>
      _dao.marcarSaida(id, data.toIso());
}
