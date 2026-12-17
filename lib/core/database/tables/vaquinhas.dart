// O check() do Drift referencia a própria coluna.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

/// Tabela `vaquinhas` (SDD 6.1). Datas em texto `AAAA-MM-DD`.
@DataClassName('VaquinhaRow')
class Vaquinhas extends Table {
  TextColumn get id => text()();

  TextColumn get titulo => text().check(titulo.length.isBetweenValues(3, 60))();

  TextColumn get dataRecorrencia => text().nullable()();

  TextColumn get dataFinalizacao => text().nullable()();

  IntColumn get limiteParticipantes =>
      integer().nullable().check(limiteParticipantes.isBetweenValues(1, 500))();

  /// Histórico de valores em JSON (RF-06, RN-20); `[]` = sem valor.
  /// Desde o esquema 3, no lugar de `valor_centavos`.
  TextColumn get valores => text().withDefault(const Constant('[]'))();

  TextColumn get chavePix => text().nullable()();

  TextColumn get modeloMensagem => text().nullable()();

  TextColumn get dataCriacao => text()();

  /// Instante UTC em milissegundos.
  IntColumn get criadaEm => integer()();

  TextColumn get encerradaEm => text().nullable()();

  /// Dias de cada semana: 5 ou 7 (RN-02); desde o esquema 2.
  IntColumn get diasPorSemana => integer()
      .withDefault(const Constant(7))
      .check(diasPorSemana.isIn(const [5, 7]))();

  @override
  Set<Column> get primaryKey => {id};
}
