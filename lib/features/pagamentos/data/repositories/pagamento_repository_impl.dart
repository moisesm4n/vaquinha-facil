import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/data/datasources/pagamento_dao.dart';
import 'package:vaquinha_facil/features/pagamentos/data/models/pagamento_model.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

/// [PagamentoRepository] sobre o Drift.
final class PagamentoRepositoryImpl implements PagamentoRepository {
  /// Cria o repositório.
  const new(this._db, this._dao);

  final AppDatabase _db;
  final PagamentoDao _dao;

  List<LinhaDoPeriodo> _paraEntidades(List<LinhaDoPeriodoRow> linhas) => [
    for (final l in linhas)
      (
        participante: l.participante.paraEntidade(),
        pagamento: l.pagamento?.paraEntidade(),
      ),
  ];

  @override
  Stream<List<LinhaDoPeriodo>> watchRelatorio(
    String vaquinhaId,
    Periodo periodo,
  ) => _dao
      .watchRelatorio(
        vaquinhaId,
        periodo.numero,
        periodo.inicio.toIso(),
        periodo.fim?.toIso(),
      )
      .map(_paraEntidades);

  @override
  Stream<Map<String, ContagemPeriodo>> watchContagens(
    Map<String, Periodo> periodos,
  ) {
    return _db.observar({_db.participantes, _db.pagamentos}, () async {
      final contagens = <String, ContagemPeriodo>{};
      for (final MapEntry(key: id, value: periodo) in periodos.entries) {
        final linhas = _paraEntidades(
          await _dao.relatorio(
            id,
            periodo.numero,
            periodo.inicio.toIso(),
            periodo.fim?.toIso(),
          ),
        ).where((l) => l.participante.participaDo(periodo));
        contagens[id] = (
          participantes: linhas.length,
          pagos: linhas.where((l) => l.pagamento != null).length,
        );
      }
      return contagens;
    });
  }

  @override
  Future<List<Pagamento>> doParticipante(String participanteId) async => [
    for (final l in await _dao.doParticipante(participanteId)) l.paraEntidade(),
  ];

  @override
  Future<Pagamento?> porId(String id) async =>
      (await _dao.porId(id))?.paraEntidade();

  @override
  Future<Pagamento?> doPeriodo(
    String participanteId,
    int numeroPeriodo,
  ) async =>
      (await _dao.doPeriodo(participanteId, numeroPeriodo))?.paraEntidade();

  @override
  Future<Result<Pagamento>> inserir(Pagamento pagamento) async {
    try {
      await _dao.inserir(pagamento.paraLinha());
      return Sucesso(pagamento);
    } on Object {
      // Toque duplo: a UNIQUE (RN-08) recusou; devolve o que já está gravado.
      final existente = await _dao.doPeriodo(
        pagamento.participanteId,
        pagamento.numeroPeriodo,
      );
      if (existente == null) rethrow;
      return Falha(PagamentoJaExiste(existente.id));
    }
  }

  @override
  Future<void> atualizar(Pagamento pagamento) =>
      _dao.atualizar(pagamento.paraLinha());

  @override
  Future<void> remover(String id) => _dao.remover(id);
}
