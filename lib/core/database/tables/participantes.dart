import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/database/tables/vaquinhas.dart';

/// Tabela `participantes` (SDD 6.1). Telefone em E.164.
@DataClassName('ParticipanteRow')
@TableIndex(
  name: 'idx_participantes_vaquinha',
  columns: {#vaquinhaId, #saidaEm},
)
class Participantes extends Table {
  TextColumn get id => text()();

  TextColumn get vaquinhaId =>
      text().references(Vaquinhas, #id, onDelete: KeyAction.cascade)();

  TextColumn get nome => text()();

  TextColumn get telefone => text()();

  TextColumn get entradaEm => text()();

  TextColumn get saidaEm => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
