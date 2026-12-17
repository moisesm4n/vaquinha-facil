// O check() do Drift referencia a própria coluna.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/database/tables/participantes.dart';

/// Tabela `pagamentos` (SDD 6.1).
///
/// Sem valor na vaquinha, um por participante e período (RN-08); com valor,
/// sem período (RN-21). A UNIQUE aceita vários nulos.
@DataClassName('PagamentoRow')
class Pagamentos extends Table {
  TextColumn get id => text()();

  TextColumn get participanteId =>
      text().references(Participantes, #id, onDelete: KeyAction.cascade)();

  IntColumn get numeroPeriodo =>
      integer().nullable().check(numeroPeriodo.isBiggerOrEqualValue(1))();

  TextColumn get dataPagamento => text()();

  IntColumn get valorCentavos => integer().nullable()();

  TextColumn get forma =>
      text().nullable().check(forma.isIn(const ['pix', 'dinheiro', 'outro']))();

  TextColumn get observacao => text().nullable()();

  /// Instante UTC em milissegundos.
  IntColumn get registradoEm => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {participanteId, numeroPeriodo},
  ];
}
