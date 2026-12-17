import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/data/datasources/pagamento_dao.dart';
import 'package:vaquinha_facil/features/pagamentos/data/repositories/pagamento_repository_impl.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo_de.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/datasources/vaquinha_dao.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/repositories/vaquinha_repository_impl.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;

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

  test(
    '2 para 3: o valor por pessoa vira o histórico (RN-20, RN-21)',
    () async {
      v2.VaquinhasData vaquinha(String id, int? valor) => v2.VaquinhasData(
        id: id,
        titulo: 'Oferta $id',
        dataRecorrencia: '2026-11-02',
        valorCentavos: valor,
        dataCriacao: '2026-11-01',
        criadaEm: 1793534400000,
        diasPorSemana: 7,
      );
      v2.ParticipantesData pessoa(String id, String vaquinhaId) =>
          v2.ParticipantesData(
            id: id,
            vaquinhaId: vaquinhaId,
            nome: 'Maria',
            telefone: '+5511987654321',
            entradaEm: '2026-11-01',
          );
      v2.PagamentosData pagamento(
        String id,
        String pessoa,
        int? valor, {
        int numero = 1,
      }) => v2.PagamentosData(
        id: id,
        participanteId: pessoa,
        numeroPeriodo: numero,
        dataPagamento: '2026-11-02',
        valorCentavos: valor,
        registradoEm: 1793534400000,
      );
      await verifier.testWithDataIntegrity(
        oldVersion: 2,
        newVersion: 3,
        createOld: v2.DatabaseAtV2.new,
        createNew: v3.DatabaseAtV3.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, antigo) {
          batch
            ..insertAll(antigo.vaquinhas, [
              vaquinha('com', 1000),
              vaquinha('sem', null),
            ])
            ..insertAll(antigo.participantes, [
              pessoa('p1', 'com'),
              pessoa('p2', 'sem'),
            ])
            ..insertAll(antigo.pagamentos, [
              pagamento('g1', 'p1', null),
              pagamento('g2', 'p1', 1500, numero: 2),
              pagamento('g3', 'p2', null),
            ]);
        },
        validateItems: (novo) async {
          final valores = {
            for (final v in await novo.select(novo.vaquinhas).get())
              v.id: jsonDecode(v.valores),
          };
          expect(valores['com'], [
            {'aPartirDe': 1, 'modo': 'porPessoa', 'centavos': 1000},
          ]);
          expect(valores['sem'], isEmpty);
          final pagos = {
            for (final g in await novo.select(novo.pagamentos).get())
              g.id: g.valorCentavos,
          };
          expect(pagos, {'g1': 1000, 'g2': 1500, 'g3': null});
          expect(await novo.select(novo.participantes).get(), hasLength(2));
        },
      );
    },
  );

  test('2 para 3: cada pagamento antigo segue na sua semana (RN-21)', () async {
    final esquema = await verifier.schemaAt(2);
    final antigo = v2.DatabaseAtV2(esquema.newConnection());
    v2.PagamentosData pagamento(int numero, int valor) => v2.PagamentosData(
      id: 'g$numero',
      participanteId: 'p1',
      numeroPeriodo: numero,
      dataPagamento: '2026-11-02',
      valorCentavos: valor,
      registradoEm: 1793534400000 + numero,
    );
    await antigo.batch((b) {
      b
        ..insert(
          antigo.vaquinhas,
          const v2.VaquinhasData(
            id: 'v1',
            titulo: 'Oferta',
            dataRecorrencia: '2026-11-02',
            valorCentavos: 1000,
            dataCriacao: '2026-11-01',
            criadaEm: 1793534400000,
            diasPorSemana: 7,
          ),
        )
        ..insert(
          antigo.participantes,
          const v2.ParticipantesData(
            id: 'p1',
            vaquinhaId: 'v1',
            nome: 'Maria',
            telefone: '+5511987654321',
            entradaEm: '2026-11-01',
          ),
        )
        // Pagou a 1ª e a 3ª, pulou a 2ª; na 4ª, só R$ 5,00.
        ..insertAll(antigo.pagamentos, [
          pagamento(1, 1000),
          pagamento(3, 1000),
          pagamento(4, 500),
        ]);
    });
    await antigo.close();

    final db = AppDatabase(esquema.newConnection());
    addTearDown(db.close);
    final vaquinha = await VaquinhaRepositoryImpl(VaquinhaDao(db)).porId('v1');
    final todos = await PagamentoRepositoryImpl(PagamentoDao(db))
        .watchPorParticipante('v1')
        .first;
    final saldo = saldoDe(
      vaquinha!,
      'p1',
      todos,
      hoje: CalendarDate(2026, 11, 23),
      ate: 4,
    )!;
    expect([for (final s in saldo.semanas) s.paga], [true, false, true, false]);
    expect(saldo.semana(4)!.falta, const Money(500));
  });

  test('migração com linha órfã é desfeita (foreign_key_check)', () async {
    final esquema = await verifier.schemaAt(2);
    final antigo = v2.DatabaseAtV2(esquema.newConnection());
    // O banco de teste não liga as chaves: dá para gravar um órfão.
    await antigo
        .into(antigo.participantes)
        .insert(
          const v2.ParticipantesData(
            id: 'p1',
            vaquinhaId: 'nao-existe',
            nome: 'Maria',
            telefone: '+5511987654321',
            entradaEm: '2026-11-01',
          ),
        );
    await antigo.close();

    final db = AppDatabase(esquema.newConnection());
    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(isA<StateError>()),
    );
    await db.close();
    final versao = esquema.rawDatabase.select('PRAGMA user_version');
    expect(versao.single.values.single, 2);
  });
}
