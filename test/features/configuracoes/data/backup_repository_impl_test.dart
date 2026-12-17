import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/configuracoes/data/repositories/backup_repository_impl.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/backup_repository.dart';
import 'package:vaquinha_facil/features/pagamentos/data/datasources/pagamento_dao.dart';
import 'package:vaquinha_facil/features/pagamentos/data/repositories/pagamento_repository_impl.dart';
import 'package:vaquinha_facil/features/participantes/data/datasources/participante_dao.dart';
import 'package:vaquinha_facil/features/participantes/data/repositories/participante_repository_impl.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/datasources/vaquinha_dao.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/repositories/vaquinha_repository_impl.dart';

import '../../../helpers/banco_memoria.dart';
import '../../../helpers/fakes.dart';

void main() {
  late AppDatabase db;
  late BackupRepositoryImpl backup;
  final agora = DateTime.utc(2026, 12, 5, 13);

  setUp(() async {
    db = bancoEmMemoria();
    backup = BackupRepositoryImpl(db);
    await VaquinhaRepositoryImpl(VaquinhaDao(db)).salvar(
      vaquinhaDeTeste(
        recorrencia: CalendarDate(2026, 11, 23),
        valor: const Money(1000),
        pix: 'pix@igreja.org',
      ).copyWith(modeloMensagem: () => 'Oi {nome}'),
    );
    await ParticipanteRepositoryImpl(ParticipanteDao(db))
        .salvar(participanteDeTeste(saida: CalendarDate(2026, 12, 1)));
    await PagamentoRepositoryImpl(PagamentoDao(db))
        .inserir(pagamentoDeTeste(data: CalendarDate(2026, 11, 25)));
  });
  tearDown(() => db.close());

  Future<int> contar() async =>
      (await db.select(db.vaquinhas).get()).length +
      (await db.select(db.participantes).get()).length +
      (await db.select(db.pagamentos).get()).length;

  test('exporta no formato 3 e lê o resumo', () async {
    final json = await backup.exportarJson(agora);
    final raiz = jsonDecode(json) as Map<String, dynamic>;
    expect(raiz['formato'], 3);
    final vaquinha = (raiz['vaquinhas'] as List<dynamic>).single as Map;
    expect(vaquinha['diasPorSemana'], 7);
    expect(jsonDecode(vaquinha['valores'] as String), [
      {'aPartirDe': 1, 'modo': 'porPessoa', 'centavos': 1000},
    ]);
    expect(raiz['exportadoEm'], '2026-12-05T13:00:00.000Z');
    final resumo = backup.ler(json);
    expect(resumo.exportadaEm, agora);
    expect(
      (resumo.vaquinhas, resumo.participantes, resumo.pagamentos),
      (1, 1, 1),
    );
  });

  test('ida e volta: restaurar troca tudo pelo que estava na cópia', () async {
    final antes = await backup.exportarJson(agora);
    final vaquinhaAntes = await db.select(db.vaquinhas).getSingle();
    final pagamentoAntes = await db.select(db.pagamentos).getSingle();

    await VaquinhaRepositoryImpl(VaquinhaDao(db))
        .salvar(vaquinhaDeTeste(id: 'v2', titulo: 'Outra'));
    await backup.restaurarJson(antes);

    expect(await db.select(db.vaquinhas).get(), [vaquinhaAntes]);
    expect(await db.select(db.pagamentos).get(), [pagamentoAntes]);
    expect(
      (await db.select(db.participantes).getSingle()).saidaEm,
      '2026-12-01',
    );
  });

  test('cópia do formato 1 entra com semana de 7 dias', () async {
    final raiz =
        jsonDecode(await backup.exportarJson(agora)) as Map<String, dynamic>;
    raiz['formato'] = 1;
    for (final v in raiz['vaquinhas'] as List<dynamic>) {
      (v as Map<String, dynamic>).remove('diasPorSemana');
    }
    await db
        .update(db.vaquinhas)
        .write(const VaquinhasCompanion(diasPorSemana: Value(5)));
    await backup.restaurarJson(jsonEncode(raiz));
    expect((await db.select(db.vaquinhas).getSingle()).diasPorSemana, 7);
  });

  test('cópia do formato 2 traz o valor por pessoa (RN-20, RN-21)', () async {
    final raiz =
        jsonDecode(await backup.exportarJson(agora)) as Map<String, dynamic>;
    raiz['formato'] = 2;
    for (final v in raiz['vaquinhas'] as List<dynamic>) {
      (v as Map<String, dynamic>)
        ..remove('valores')
        ..['valorCentavos'] = 1500;
    }
    for (final g in raiz['pagamentos'] as List<dynamic>) {
      (g as Map<String, dynamic>)['valorCentavos'] = null;
    }
    await backup.restaurarJson(jsonEncode(raiz));
    final v = await db.select(db.vaquinhas).getSingle();
    expect(jsonDecode(v.valores), [
      {'aPartirDe': 1, 'modo': 'porPessoa', 'centavos': 1500},
    ]);
    expect((await db.select(db.pagamentos).getSingle()).valorCentavos, 1500);
  });

  test('ida e volta mantém a semana de 5 dias', () async {
    await db
        .update(db.vaquinhas)
        .write(const VaquinhasCompanion(diasPorSemana: Value(5)));
    final json = await backup.exportarJson(agora);
    await db.delete(db.vaquinhas).go();
    await backup.restaurarJson(json);
    expect((await db.select(db.vaquinhas).getSingle()).diasPorSemana, 5);
  });

  group('cópia inválida não muda nada', () {
    Future<void> recusa(String json) async {
      expect(() => backup.ler(json), throwsA(isA<CopiaInvalida>()));
      final total = await contar();
      await expectLater(
        backup.restaurarJson(json),
        throwsA(isA<CopiaInvalida>()),
      );
      expect(await contar(), total);
    }

    Map<String, dynamic> linha(Map<String, dynamic> c, String tabela) =>
        (c[tabela] as List<dynamic>).first as Map<String, dynamic>;

    Future<Map<String, dynamic>> copia() async =>
        jsonDecode(await backup.exportarJson(agora)) as Map<String, dynamic>;

    test('não é JSON, não é objeto ou não tem as listas', () async {
      await recusa('isto não é json');
      await recusa('[1, 2]');
      await recusa(jsonEncode({'formato': 1, 'exportadoEm': '2026-12-05'}));
    });

    test('outro formato', () async {
      await recusa(jsonEncode((await copia())..['formato'] = 4));
    });

    test('histórico de valores fora de ordem ou zerado (RN-20)', () async {
      for (final valores in [
        '[{"aPartirDe": 2, "modo": "total", "centavos": 100}]',
        '[{"aPartirDe": 1, "modo": "total", "centavos": 0}]',
        '[{"aPartirDe": 1, "modo": "dobro", "centavos": 100}]',
        jsonEncode([
          {'aPartirDe': 1, 'modo': 'total', 'centavos': 100},
          {'aPartirDe': 1, 'modo': 'total', 'centavos': 200},
        ]),
      ]) {
        final c = await copia();
        linha(c, 'vaquinhas')['valores'] = valores;
        await recusa(jsonEncode(c));
      }
    });

    test('data fora do formato do app', () async {
      final c = await copia();
      linha(c, 'participantes')['entradaEm'] = '05/12/2026';
      await recusa(jsonEncode(c));
    });

    test('participante de vaquinha que não está na cópia', () async {
      final c = await copia();
      linha(c, 'participantes')['vaquinhaId'] = 'sumiu';
      await recusa(jsonEncode(c));
    });

    test('telefone que não é do Brasil', () async {
      final c = await copia();
      linha(c, 'participantes')['telefone'] = '123';
      await recusa(jsonEncode(c));
    });

    test('pagamento de participante que não está na cópia', () async {
      final c = await copia();
      linha(c, 'pagamentos')['participanteId'] = 'sumiu';
      await recusa(jsonEncode(c));
    });

    test('semana que não é de 5 nem de 7 dias', () async {
      final c = await copia();
      linha(c, 'vaquinhas')['diasPorSemana'] = 6;
      await recusa(jsonEncode(c));
    });

    test('regra do banco quebrada desfaz a transação', () async {
      final c = await copia();
      linha(c, 'vaquinhas')['titulo'] = 'ab';
      final json = jsonEncode(c);
      expect(backup.ler(json).vaquinhas, 1);
      final total = await contar();
      await expectLater(
        backup.restaurarJson(json),
        throwsA(isA<CopiaInvalida>()),
      );
      expect(await contar(), total);
      expect(
        (await db.select(db.vaquinhas).getSingle()).titulo,
        'Oferta da igreja',
      );
    });
  });
}
