import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';

part 'vaquinha_dao.g.dart';

/// Consultas da tabela `vaquinhas` (SDD 6.3).
@DriftAccessor(tables: [Vaquinhas, Participantes, Pagamentos])
class VaquinhaDao extends DatabaseAccessor<AppDatabase>
    with _$VaquinhaDaoMixin {
  /// Cria o DAO sobre o banco.
  new(super.attachedDatabase);

  /// Todas as vaquinhas.
  Stream<List<VaquinhaRow>> watchTodas() => select(vaquinhas).watch();

  /// Uma vaquinha.
  Stream<VaquinhaRow?> watchPorId(String id) =>
      (select(vaquinhas)..where((v) => v.id.equals(id))).watchSingleOrNull();

  /// Uma vaquinha.
  Future<VaquinhaRow?> porId(String id) =>
      (select(vaquinhas)..where((v) => v.id.equals(id))).getSingleOrNull();

  /// Cria ou substitui.
  Future<void> salvar(VaquinhasCompanion linha) =>
      into(vaquinhas).insertOnConflictUpdate(linha);

  /// Apaga; participantes e pagamentos vão junto pela cascata (RN-18).
  Future<void> excluir(String id) =>
      (delete(vaquinhas)..where((v) => v.id.equals(id))).go();

  /// Maior período pago entre os participantes da vaquinha.
  Future<int?> maiorPeriodoPago(String id) {
    final maior = pagamentos.numeroPeriodo.max();
    final consulta = selectOnly(pagamentos)
      ..addColumns([maior])
      ..join([
        innerJoin(
          participantes,
          participantes.id.equalsExp(pagamentos.participanteId),
          useColumns: false,
        ),
      ])
      ..where(participantes.vaquinhaId.equals(id));
    return consulta.map((r) => r.read(maior)).getSingle();
  }
}
