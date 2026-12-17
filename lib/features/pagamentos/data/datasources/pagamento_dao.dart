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

  List<LinhaDoPeriodoRow> _linhas(List<TypedResult> resultado) => [
    for (final r in resultado)
      (
        participante: r.readTable(participantes),
        pagamento: r.readTableOrNull(pagamentos),
      ),
  ];

  /// Participantes e pagos do período de cada vaquinha, numa só consulta.
  ///
  /// Filtro de participação da SDD 5.3, agrupado por vaquinha para o Início
  /// (RF-05, RNF-13). Vaquinha sem participantes não aparece.
  Stream<Map<String, ({int participantes, int pagos, int? ultimo})>>
  watchContagens(
    List<({String vaquinhaId, int numero, String inicio, String? fim})>
    periodos,
  ) {
    if (periodos.isEmpty) return Stream.value(const {});
    final valores = List.filled(periodos.length, '(?, ?, ?, ?)').join(', ');
    return customSelect(
      'WITH periodo(vaquinha_id, numero, inicio, fim) AS (VALUES $valores) '
      'SELECT p.vaquinha_id AS vaquinha_id, COUNT(p.id) AS participantes, '
      'COUNT(g.id) AS pagos, '
      '(SELECT MAX(g2.registrado_em) FROM pagamentos g2 '
      'JOIN participantes p2 ON p2.id = g2.participante_id '
      'WHERE p2.vaquinha_id = p.vaquinha_id) AS ultimo '
      'FROM participantes p '
      'JOIN periodo ON periodo.vaquinha_id = p.vaquinha_id '
      'LEFT JOIN pagamentos g '
      'ON g.participante_id = p.id AND g.numero_periodo = periodo.numero '
      'WHERE (periodo.fim IS NULL OR p.entrada_em <= periodo.fim) '
      'AND (p.saida_em IS NULL OR p.saida_em >= periodo.inicio) '
      'GROUP BY p.vaquinha_id',
      variables: [
        for (final p in periodos) ...[
          Variable.withString(p.vaquinhaId),
          Variable.withInt(p.numero),
          Variable.withString(p.inicio),
          Variable<String>(p.fim),
        ],
      ],
      readsFrom: {participantes, pagamentos},
    ).watch().map(
      (linhas) => {
        for (final l in linhas)
          l.read<String>('vaquinha_id'): (
            participantes: l.read<int>('participantes'),
            pagos: l.read<int>('pagos'),
            ultimo: l.read<int?>('ultimo'),
          ),
      },
    );
  }

  /// Cada participante das [vaquinhaIds] com a soma dos pagamentos sem
  /// período e os com período, como `numero:centavos` separados por vírgula
  /// (centavos vazio se não há valor anotado). RN-21.
  ///
  /// Quem não pagou nada vem com zero.
  Stream<List<({ParticipanteRow participante, int livre, String? marcados})>>
  watchTotais(Set<String> vaquinhaIds) {
    const livre = CustomExpression<int>(
      'COALESCE(SUM(CASE WHEN pagamentos.numero_periodo IS NULL '
      'THEN pagamentos.valor_centavos END), 0)',
    );
    const marcados = CustomExpression<String>(
      'GROUP_CONCAT(CASE WHEN pagamentos.numero_periodo IS NOT NULL '
      "THEN pagamentos.numero_periodo || ':' || "
      "IFNULL(pagamentos.valor_centavos, '') END)",
    );
    final consulta =
        select(participantes).join([
            leftOuterJoin(
              pagamentos,
              pagamentos.participanteId.equalsExp(participantes.id),
              useColumns: false,
            ),
          ])
          ..addColumns([livre, marcados])
          ..where(participantes.vaquinhaId.isIn(vaquinhaIds))
          ..groupBy([participantes.id]);
    return consulta.watch().map(
      (linhas) => [
        for (final l in linhas)
          (
            participante: l.readTable(participantes),
            livre: l.read(livre)!,
            marcados: l.read(marcados),
          ),
      ],
    );
  }

  /// Participantes da vaquinha com cada pagamento deles (RF-38).
  ///
  /// Uma linha por pagamento; quem não pagou nada vem uma vez, sem pagamento.
  Stream<List<LinhaDoPeriodoRow>> watchPorParticipante(String vaquinhaId) =>
      (select(participantes).join([
        leftOuterJoin(
          pagamentos,
          pagamentos.participanteId.equalsExp(participantes.id),
        ),
      ])..where(participantes.vaquinhaId.equals(vaquinhaId))).watch().map(
        _linhas,
      );

  /// Pagamentos de um participante, do mais recente ao mais antigo.
  ///
  /// Pela data, porque o pagamento de saldo não tem período (RN-21).
  Future<List<PagamentoRow>> doParticipante(String participanteId) =>
      (select(pagamentos)
            ..where((p) => p.participanteId.equals(participanteId))
            ..orderBy([
              (p) => OrderingTerm.desc(p.dataPagamento),
              (p) => OrderingTerm.desc(p.registradoEm),
            ]))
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
