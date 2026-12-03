import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Stream que recarrega [carregar] a cada mudança nas [tabelas].
  ///
  /// Serve às leituras que juntam várias consultas, como as contagens.
  Stream<T> observar<T>(
    Set<ResultSetImplementation<dynamic, dynamic>> tabelas,
    Future<T> Function() carregar,
  ) async* {
    yield await carregar();
    await for (final _ in tableUpdates(TableUpdateQuery.onAllTables(tabelas))) {
      yield await carregar();
    }
  }
}
