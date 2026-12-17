import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/backup_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Linhas lidas de uma cópia, já conferidas.
typedef _Linhas = ({
  DateTime exportadaEm,
  List<VaquinhaRow> vaquinhas,
  List<ParticipanteRow> participantes,
  List<PagamentoRow> pagamentos,
});

/// [BackupRepository] sobre o Drift: JSON versionado (SDD 6.4).
final class BackupRepositoryImpl implements BackupRepository {
  /// Cria o repositório.
  const new(this._db);

  /// Versão do formato gravada em `formato`; a 2 trouxe `diasPorSemana`, a 3
  /// trocou `valorCentavos` da vaquinha por `valores` (RN-20).
  static const formato = 3;

  final AppDatabase _db;

  @override
  Future<String> exportarJson(DateTime agora) async {
    // Lidas numa transação: a cópia não mistura antes e depois de uma gravação.
    final (vaquinhas, participantes, pagamentos) = await _db.transaction(
      () async => (
        await _db.select(_db.vaquinhas).get(),
        await _db.select(_db.participantes).get(),
        await _db.select(_db.pagamentos).get(),
      ),
    );
    return const JsonEncoder.withIndent(' ').convert({
      'formato': formato,
      'exportadoEm': agora.toUtc().toIso8601String(),
      'vaquinhas': [for (final r in vaquinhas) r.toJson()],
      'participantes': [for (final r in participantes) r.toJson()],
      'pagamentos': [for (final r in pagamentos) r.toJson()],
    });
  }

  @override
  ResumoCopia ler(String json) {
    final l = _ler(json);
    return (
      exportadaEm: l.exportadaEm,
      vaquinhas: l.vaquinhas.length,
      participantes: l.participantes.length,
      pagamentos: l.pagamentos.length,
    );
  }

  @override
  Future<void> restaurarJson(String json) async {
    final l = _ler(json);
    try {
      // Se uma linha falhar (ex.: regra do banco), a transação desfaz tudo.
      await _db.transaction(() async {
        await _db.delete(_db.pagamentos).go();
        await _db.delete(_db.participantes).go();
        await _db.delete(_db.vaquinhas).go();
        await _db.batch((b) {
          b
            ..insertAll(_db.vaquinhas, l.vaquinhas)
            ..insertAll(_db.participantes, l.participantes)
            ..insertAll(_db.pagamentos, l.pagamentos);
        });
      });
    } on Object catch (erro) {
      // Só regra do banco quebrada é culpa da cópia; disco e trava sobem.
      if (_violouRegra(erro)) throw const CopiaInvalida();
      rethrow;
    }
  }

  /// O SQLite recusou a linha por uma regra (CHECK, UNIQUE, FOREIGN KEY).
  static bool _violouRegra(Object erro) {
    final causa = erro is DriftRemoteException ? erro.remoteCause : erro;
    const sqliteConstraint = 19;
    return causa is SqliteException &&
        causa.extendedResultCode & 0xff == sqliteConstraint;
  }

  /// Lê o JSON e confere formato, tipos, datas e referências.
  _Linhas _ler(String json) {
    try {
      final raiz = jsonDecode(json) as Map<String, dynamic>;
      final versao = raiz['formato'];
      if (versao is! int || versao < 1 || versao > formato) {
        throw const CopiaInvalida();
      }
      List<T> lista<T>(String chave, T Function(Map<String, dynamic>) ler) => [
        for (final item in raiz[chave] as List<dynamic>)
          ler(item as Map<String, dynamic>),
      ];
      // Antes do formato 3, a vaquinha tinha só o valor por pessoa.
      final valorAntigo = <String, int?>{};
      VaquinhaRow vaquinha(Map<String, dynamic> json) {
        if (versao >= 3) return VaquinhaRow.fromJson(json);
        final valor = json['valorCentavos'] as int?;
        valorAntigo[json['id'] as String] = valor;
        return VaquinhaRow.fromJson({
          ...json,
          // Cópia do formato 1 é de antes da semana de 5 dias: 7 dias.
          if (versao == 1) 'diasPorSemana': 7,
          'valores': _valoresAntigos(valor),
        });
      }

      final participantes = lista('participantes', ParticipanteRow.fromJson);
      final vaquinhaDe = {for (final p in participantes) p.id: p.vaquinhaId};
      // Como na migração 2→3: pagamento sem valor vale o valor por pessoa.
      PagamentoRow pagamento(Map<String, dynamic> json) {
        final g = PagamentoRow.fromJson(json);
        if (versao >= 3 || g.valorCentavos != null) return g;
        final valor = valorAntigo[vaquinhaDe[g.participanteId]];
        return g.copyWith(valorCentavos: Value(valor));
      }

      final vaquinhas = lista('vaquinhas', vaquinha);
      final linhas = (
        exportadaEm: DateTime.parse(raiz['exportadoEm'] as String),
        vaquinhas: vaquinhas,
        participantes: participantes,
        pagamentos: lista('pagamentos', pagamento),
      );
      _conferir(linhas);
      return linhas;
    } on CopiaInvalida {
      rethrow;
    } on Object {
      throw const CopiaInvalida();
    }
  }

  /// `valores` do formato 3 a partir do valor por pessoa antigo.
  static String _valoresAntigos(int? centavos) => jsonEncode([
    if (centavos != null)
      {'aPartirDe': 1, 'modo': 'porPessoa', 'centavos': centavos},
  ]);

  /// Histórico de valores (RN-20): o primeiro vale desde o período 1, os
  /// outros começam depois do anterior, e todo valor é maior que zero.
  static void _conferirValores(String json) {
    var anterior = 0;
    for (final item in jsonDecode(json) as List<dynamic>) {
      if (item
          case {
            'aPartirDe': final int aPartirDe,
            'modo': 'porPessoa' || 'total',
            'centavos': final int centavos,
          }
          when centavos > 0 &&
              aPartirDe > anterior &&
              (anterior > 0 || aPartirDe == 1)) {
        anterior = aPartirDe;
      } else {
        throw const CopiaInvalida();
      }
    }
  }

  /// Datas no formato do app, semana de 5 ou 7 dias e nenhuma linha apontando
  /// para o vazio.
  void _conferir(_Linhas l) {
    void data(String? iso) {
      if (iso != null) CalendarDate.parse(iso);
    }

    final vaquinhas = {for (final v in l.vaquinhas) v.id};
    for (final v in l.vaquinhas) {
      [v.dataRecorrencia, v.dataFinalizacao, v.encerradaEm].forEach(data);
      data(v.dataCriacao);
      if (!Vaquinha.diasPermitidos.contains(v.diasPorSemana)) {
        throw const CopiaInvalida();
      }
      _conferirValores(v.valores);
    }
    final participantes = <String>{};
    for (final p in l.participantes) {
      if (!vaquinhas.contains(p.vaquinhaId)) throw const CopiaInvalida();
      // Telefone ruim só quebraria na hora de cobrar.
      if (PhoneNumber.tryParse(p.telefone) == null) throw const CopiaInvalida();
      data(p.entradaEm);
      data(p.saidaEm);
      participantes.add(p.id);
    }
    for (final g in l.pagamentos) {
      if (!participantes.contains(g.participanteId)) {
        throw const CopiaInvalida();
      }
      data(g.dataPagamento);
    }
  }
}
