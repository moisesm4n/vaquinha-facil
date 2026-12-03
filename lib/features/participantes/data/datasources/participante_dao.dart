import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';

part 'participante_dao.g.dart';

/// Consultas da tabela `participantes` (SDD 6.3).
@DriftAccessor(tables: [Participantes])
class ParticipanteDao extends DatabaseAccessor<AppDatabase>
    with _$ParticipanteDaoMixin {
  /// Cria o DAO sobre o banco.
  new(super.attachedDatabase);

  /// Participantes da vaquinha, inclusive os que saíram.
  Stream<List<ParticipanteRow>> watchDaVaquinha(String vaquinhaId) => (select(
    participantes,
  )..where((p) => p.vaquinhaId.equals(vaquinhaId))).watch();

  /// Um participante.
  Future<ParticipanteRow?> porId(String id) =>
      (select(participantes)..where((p) => p.id.equals(id))).getSingleOrNull();

  /// Ativos da vaquinha (RN-07).
  Future<int> contarAtivos(String vaquinhaId) {
    final total = participantes.id.count();
    final consulta = selectOnly(participantes)
      ..addColumns([total])
      ..where(
        participantes.vaquinhaId.equals(vaquinhaId) &
            participantes.saidaEm.isNull(),
      );
    return consulta.map((r) => r.read(total)!).getSingle();
  }

  /// Primeiro ativo da vaquinha com o telefone, fora [excetoId].
  Future<ParticipanteRow?> ativoComTelefone(
    String vaquinhaId,
    String e164, {
    String? excetoId,
  }) {
    final consulta = select(participantes)
      ..where(
        (p) =>
            p.vaquinhaId.equals(vaquinhaId) &
            p.telefone.equals(e164) &
            p.saidaEm.isNull() &
            (excetoId == null
                ? const Constant(true)
                : p.id.equals(excetoId).not()),
      )
      ..limit(1);
    return consulta.getSingleOrNull();
  }

  /// Cria ou substitui.
  Future<void> salvar(ParticipantesCompanion linha) =>
      into(participantes).insertOnConflictUpdate(linha);

  /// Grava a data de saída (RN-09).
  Future<void> marcarSaida(String id, String dataIso) =>
      (update(participantes)..where((p) => p.id.equals(id))).write(
        ParticipantesCompanion(saidaEm: Value(dataIso)),
      );
}
