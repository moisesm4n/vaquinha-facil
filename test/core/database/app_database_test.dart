import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';

import '../../helpers/banco_memoria.dart';

VaquinhasCompanion vaquinha({String id = 'v1', String titulo = 'Oferta'}) =>
    VaquinhasCompanion.insert(
      id: id,
      titulo: titulo,
      dataCriacao: '2026-11-01',
      criadaEm: 0,
    );

ParticipantesCompanion participante({String id = 'p1', String v = 'v1'}) =>
    ParticipantesCompanion.insert(
      id: id,
      vaquinhaId: v,
      nome: 'Maria',
      telefone: '+5511987654321',
      entradaEm: '2026-11-01',
    );

PagamentosCompanion pagamento({
  String id = 'g1',
  int numero = 1,
  String? forma,
}) => PagamentosCompanion.insert(
  id: id,
  participanteId: 'p1',
  numeroPeriodo: numero,
  dataPagamento: '2026-11-02',
  registradoEm: 0,
  forma: Value(forma),
);

void main() {
  late AppDatabase db;
  setUp(() => db = bancoEmMemoria());
  tearDown(() => db.close());

  test('versão 1 do esquema (SDD 6.4)', () {
    expect(db.schemaVersion, 1);
  });

  test('chaves estrangeiras ligadas no beforeOpen', () async {
    final r = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(r.data.values.single, 1);
    expect(
      () => db.into(db.participantes).insert(participante(v: 'nao-existe')),
      throwsA(anything),
    );
  });

  test('apagar a vaquinha apaga participantes e pagamentos (RN-18)', () async {
    await db.into(db.vaquinhas).insert(vaquinha());
    await db.into(db.participantes).insert(participante());
    await db.into(db.pagamentos).insert(pagamento());
    await db.delete(db.vaquinhas).go();
    expect(await db.select(db.participantes).get(), isEmpty);
    expect(await db.select(db.pagamentos).get(), isEmpty);
  });

  test('um pagamento por participante e período (RN-08)', () async {
    await db.into(db.vaquinhas).insert(vaquinha());
    await db.into(db.participantes).insert(participante());
    await db.into(db.pagamentos).insert(pagamento());
    expect(
      () => db.into(db.pagamentos).insert(pagamento(id: 'g2')),
      throwsA(anything),
    );
    await db.into(db.pagamentos).insert(pagamento(id: 'g3', numero: 2));
  });

  test('CHECKs do esquema 6.1', () async {
    expect(
      () => db.into(db.vaquinhas).insert(vaquinha(titulo: 'Ab')),
      throwsA(anything),
    );
    await db.into(db.vaquinhas).insert(vaquinha());
    await db.into(db.participantes).insert(participante());
    expect(
      () => db.into(db.pagamentos).insert(pagamento(numero: 0)),
      throwsA(anything),
    );
    expect(
      () => db.into(db.pagamentos).insert(pagamento(forma: 'cheque')),
      throwsA(anything),
    );
    expect(
      () => db
          .into(db.vaquinhas)
          .insert(vaquinha(id: 'v2').copyWith(valorCentavos: const Value(0))),
      throwsA(anything),
    );
    expect(
      () => db
          .into(db.vaquinhas)
          .insert(
            vaquinha(id: 'v3').copyWith(limiteParticipantes: const Value(501)),
          ),
      throwsA(anything),
    );
  });

  test('observar recarrega a cada mudança nas tabelas', () async {
    final contagens = db.observar({
      db.vaquinhas,
    }, () async => (await db.select(db.vaquinhas).get()).length);
    final esperado = expectLater(contagens, emitsInOrder([0, 1]));
    await Future<void>.delayed(Duration.zero);
    await db.into(db.vaquinhas).insert(vaquinha());
    await esperado;
  });
}
