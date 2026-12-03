import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';

part 'pagamento_dao.g.dart';

/// Participante do período com o pagamento dele, como vem do banco.
typedef LinhaDoPeriodoRow = ({
  ParticipanteRow participante,
  PagamentoRow? pagamento,
});

/// Consultas da tabela `pagamentos` e do relatório (SDD 6.2 e 6.3).
@DriftAccessor(tables: [Participantes, Pagamentos])
class PagamentoDao extends DatabaseAccessor<AppDatabase>
    with _$PagamentoDaoMixin {
  /// Cria o DAO sobre o banco.
  new(super.attachedDatabase);

  /// Participantes do período e seus pagamentos nele (SDD 6.2).
  ///
  /// [inicio] e [fim] vêm do domínio; sem ORDER BY, o domínio ordena (SDD 6.1).
  JoinedSelectStatement<HasResultSet, dynamic> _relatorio(
    String vaquinhaId,
    int numero,
    String inicio,
    String? fim,
  ) {
    return select(participantes).join([
      leftOuterJoin(
        pagamentos,
        pagamentos.participanteId.equalsExp(participantes.id) &
            pagamentos.numeroPeriodo.equals(numero),
      ),
    ])..where(
      participantes.vaquinhaId.equals(vaquinhaId) &
          (fim == null
              ? const Constant(true)
              : participantes.entradaEm.isSmallerOrEqualValue(fim)) &
          (participantes.saidaEm.isNull() |
              participantes.saidaEm.isBiggerOrEqualValue(inicio)),
    );
  }

  List<LinhaDoPeriodoRow> _linhas(List<TypedResult> resultado) => [
    for (final r in resultado)
      (
        participante: r.readTable(participantes),
        pagamento: r.readTableOrNull(pagamentos),
      ),
  ];

  /// Relatório do período, atualizado a cada mudança.
  Stream<List<LinhaDoPeriodoRow>> watchRelatorio(
    String vaquinhaId,
    int numero,
    String inicio,
    String? fim,
  ) => _relatorio(vaquinhaId, numero, inicio, fim).watch().map(_linhas);

  /// Relatório do período, lido uma vez.
  Future<List<LinhaDoPeriodoRow>> relatorio(
    String vaquinhaId,
    int numero,
    String inicio,
    String? fim,
  ) async => _linhas(await _relatorio(vaquinhaId, numero, inicio, fim).get());

  /// Pagamentos de um participante.
  Future<List<PagamentoRow>> doParticipante(String participanteId) =>
      (select(pagamentos)
            ..where((p) => p.participanteId.equals(participanteId))
            ..orderBy([(p) => OrderingTerm.desc(p.numeroPeriodo)]))
          .get();

  /// Um pagamento.
  Future<PagamentoRow?> porId(String id) =>
      (select(pagamentos)..where((p) => p.id.equals(id))).getSingleOrNull();

  /// Pagamento do participante no período.
  Future<PagamentoRow?> doPeriodo(String participanteId, int numero) =>
      (select(pagamentos)..where(
            (p) =>
                p.participanteId.equals(participanteId) &
                p.numeroPeriodo.equals(numero),
          ))
          .getSingleOrNull();

  /// Grava um novo; a UNIQUE recusa o segundo do mesmo período (RN-08).
  Future<void> inserir(PagamentosCompanion linha) =>
      into(pagamentos).insert(linha);

  /// Atualiza um existente.
  Future<void> atualizar(PagamentosCompanion linha) => (update(
    pagamentos,
  )..where((p) => p.id.equals(linha.id.value))).write(linha);

  /// Apaga.
  Future<void> remover(String id) =>
      (delete(pagamentos)..where((p) => p.id.equals(id))).go();
}
