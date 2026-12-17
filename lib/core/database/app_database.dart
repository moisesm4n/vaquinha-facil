import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:vaquinha_facil/core/database/app_database.steps.dart';
import 'package:vaquinha_facil/core/database/tables/pagamentos.dart';
import 'package:vaquinha_facil/core/database/tables/participantes.dart';
import 'package:vaquinha_facil/core/database/tables/vaquinhas.dart';

export 'package:vaquinha_facil/core/database/tables/pagamentos.dart';
export 'package:vaquinha_facil/core/database/tables/participantes.dart';
export 'package:vaquinha_facil/core/database/tables/vaquinhas.dart';

part 'app_database.g.dart';

/// Banco SQLite do app, no diretório privado (SDD 6, AD-01).
///
/// Os DAOs ficam na camada `data` de cada feature e recebem este banco.
@DriftDatabase(tables: [Vaquinhas, Participantes, Pagamentos])
class AppDatabase extends _$AppDatabase {
  /// Abre o banco do app; [executor] troca o arquivo nos testes.
  new([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'vaquinha_facil'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      // Semana de 5 ou 7 dias (RN-02); as vaquinhas antigas ficam com 7.
      from1To2: (m, schema) async {
        await m.addColumn(schema.vaquinhas, schema.vaquinhas.diasPorSemana);
      },
    ),
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
