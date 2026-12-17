// Única forma de ler o erro do SQLite vindo do isolate do banco.
// ignore: experimental_member_use
import 'package:drift/remote.dart' show DriftRemoteException;
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/data/datasources/pagamento_dao.dart';
import 'package:vaquinha_facil/features/pagamentos/data/models/pagamento_model.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

/// [PagamentoRepository] sobre o Drift.
final class PagamentoRepositoryImpl implements PagamentoRepository {
  /// Cria o repositório.
  const new(this._dao);

  final PagamentoDao _dao;

  List<({Participante participante, Pagamento? pagamento})> _paraEntidades(
    List<LinhaDoPeriodoRow> linhas,
  ) => [
    for (final l in linhas)
      (
        participante: l.participante.paraEntidade(),
        pagamento: l.pagamento?.paraEntidade(),
      ),
  ];

  @override
  Stream<Map<String, ContagemPeriodo>> watchContagens(
    Map<String, Periodo> periodos,
  ) => _dao
      .watchContagens([
        for (final MapEntry(key: id, value: p) in periodos.entries)
          (
            vaquinhaId: id,
            numero: p.numero,
            inicio: p.inicio.toIso(),
            fim: p.fimBloco?.toIso(),
          ),
      ])
      .map(
        (contagens) => {
          for (final MapEntry(key: id, value: c) in contagens.entries)
            id: (
              participantes: c.participantes,
              pagos: c.pagos,
              ultimoPagamento: c.ultimo == null
                  ? null
                  : DateTime.fromMillisecondsSinceEpoch(c.ultimo!, isUtc: true),
            ),
        },
      );

  @override
  Stream<Map<String, List<TotalPago>>> watchTotais(Set<String> vaquinhaIds) =>
      _dao.watchTotais(vaquinhaIds).map((linhas) {
        final porVaquinha = <String, List<TotalPago>>{
          for (final id in vaquinhaIds) id: [],
        };
        for (final (:participante, :livre, :marcados) in linhas) {
          porVaquinha[participante.vaquinhaId]!.add((
            participante: participante.paraEntidade(),
            livre: Money(livre),
            marcados: [
              if (marcados != null)
                for (final m in marcados.split(','))
                  if (m.split(':') case [final n, final c])
                    (
                      numero: int.parse(n),
                      valor: c.isEmpty ? null : Money(int.parse(c)),
                    ),
            ],
          ));
        }
        return porVaquinha;
      });

  @override
  Stream<List<ParticipanteComPagamentos>> watchPorParticipante(
    String vaquinhaId,
  ) => _dao.watchPorParticipante(vaquinhaId).map((linhas) {
    final porId = <String, ParticipanteComPagamentos>{};
    for (final l in _paraEntidades(linhas)) {
      final pessoa = porId.putIfAbsent(
        l.participante.id,
        () => (participante: l.participante, pagamentos: <Pagamento>[]),
      );
      if (l.pagamento case final g?) pessoa.pagamentos.add(g);
    }
    return porId.values.toList();
  });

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
    } on Object catch (erro) {
      if (!_violouUnique(erro)) rethrow;
      // Toque duplo: a UNIQUE (RN-08) recusou; devolve o que já está gravado.
      final numero = pagamento.numeroPeriodo;
      if (numero == null) rethrow;
      final existente = await _dao.doPeriodo(pagamento.participanteId, numero);
      if (existente == null) rethrow;
      return Falha(PagamentoJaExiste(existente.id));
    }
  }

  /// Restrição UNIQUE do SQLite, vinda direto ou do isolate do banco.
  static bool _violouUnique(Object erro) {
    final causa = erro is DriftRemoteException ? erro.remoteCause : erro;
    return causa is SqliteException &&
        causa.extendedResultCode == _sqliteConstraintUnique;
  }

  /// SQLITE_CONSTRAINT_UNIQUE.
  static const _sqliteConstraintUnique = 2067;

  @override
  Future<void> atualizar(Pagamento pagamento) =>
      _dao.atualizar(pagamento.paraLinha());

  @override
  Future<void> remover(String id) => _dao.remover(id);
}
