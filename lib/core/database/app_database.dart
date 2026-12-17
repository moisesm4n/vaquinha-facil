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
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, de, para) async {
      // Recriar `vaquinhas` com as chaves ligadas apagaria os participantes.
      await customStatement('PRAGMA foreign_keys = OFF');
      await transaction(() async {
        await _passos(m, de, para);
        // Sem as chaves, uma linha órfã passaria calada; desfaz tudo antes.
        final orfas = await customSelect('PRAGMA foreign_key_check').get();
        if (orfas.isNotEmpty) {
          throw StateError(
            'Migração $de→$para: ${orfas.length} linha(s) órfã(s)',
          );
        }
      });
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static final OnUpgrade _passos = stepByStep(
    // Semana de 5 ou 7 dias (RN-02); as vaquinhas antigas ficam com 7.
    from1To2: (m, schema) async {
      await m.addColumn(schema.vaquinhas, schema.vaquinhas.diasPorSemana);
    },
    from2To3: (m, schema) async {
      // O valor por pessoa vira o primeiro valor do histórico (RN-20).
      await m.addColumn(schema.vaquinhas, schema.vaquinhas.valores);
      await m.database.customStatement(
        """UPDATE vaquinhas SET valores = '[{"aPartirDe": 1, """
        """"modo": "porPessoa", "centavos": ' || valor_centavos || '}]' """
        'WHERE valor_centavos IS NOT NULL',
      );
      // Pagamento sem valor anotado passa a valer o valor por pessoa (RN-21).
      await m.database.customStatement(
        'UPDATE pagamentos SET valor_centavos = ( '
        'SELECT v.valor_centavos FROM participantes p '
        'JOIN vaquinhas v ON v.id = p.vaquinha_id '
        'WHERE p.id = pagamentos.participante_id) '
        'WHERE valor_centavos IS NULL',
      );
      // Tira `valor_centavos` e deixa o período do pagamento opcional.
      await m.alterTable(TableMigration(schema.vaquinhas));
      await m.alterTable(TableMigration(schema.pagamentos));
    },
  );
}
