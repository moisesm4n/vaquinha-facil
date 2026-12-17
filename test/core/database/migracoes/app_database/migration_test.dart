import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

/// Migrações do banco contra os esquemas salvos em drift_schemas/ (RNF-18).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  // Cada versão salva migra para todas as seguintes e chega ao esquema certo.
  const versoes = GeneratedHelper.versions;
  for (final (i, de) in versoes.indexed) {
    for (final para in versoes.skip(i + 1)) {
      test('esquema $de migra para $para', () async {
        final esquema = await verifier.schemaAt(de);
        final db = AppDatabase(esquema.newConnection());
        await verifier.migrateAndValidate(db, para);
        await db.close();
      });
    }
  }

  test('1 para 2: vaquinhas antigas ficam com semana de 7 dias', () async {
    const antiga = v1.VaquinhasData(
      id: 'v1',
      titulo: 'Oferta da igreja',
      dataRecorrencia: '2026-11-02',
      valorCentavos: 1000,
      dataCriacao: '2026-11-01',
      criadaEm: 1793534400000,
    );
    const participante = v1.ParticipantesData(
      id: 'p1',
      vaquinhaId: 'v1',
      nome: 'Maria',
      telefone: '+5511987654321',
      entradaEm: '2026-11-01',
    );
    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, antigo) {
        batch
          ..insert(antigo.vaquinhas, antiga)
          ..insert(antigo.participantes, participante);
      },
      validateItems: (novo) async {
        expect(await novo.select(novo.vaquinhas).get(), const [
          v2.VaquinhasData(
            id: 'v1',
            titulo: 'Oferta da igreja',
            dataRecorrencia: '2026-11-02',
            valorCentavos: 1000,
            dataCriacao: '2026-11-01',
            criadaEm: 1793534400000,
            diasPorSemana: 7,
          ),
        ]);
        expect(await novo.select(novo.participantes).get(), hasLength(1));
      },
    );
  });
}
