import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Linha da tabela `vaquinhas` para a entidade.
extension VaquinhaRowParaEntidade on VaquinhaRow {
  /// Converte a linha.
  Vaquinha paraEntidade() => Vaquinha(
    id: id,
    titulo: titulo,
    dataRecorrencia: _data(dataRecorrencia),
    dataFinalizacao: _data(dataFinalizacao),
    limiteParticipantes: limiteParticipantes,
    valores: valoresDoJson(valores),
    chavePix: chavePix,
    modeloMensagem: modeloMensagem,
    dataCriacao: CalendarDate.parse(dataCriacao),
    encerradaEm: _data(encerradaEm),
    diasPorSemana: diasPorSemana,
    criadaEm: DateTime.fromMillisecondsSinceEpoch(criadaEm, isUtc: true),
  );
}

/// Entidade para a linha da tabela `vaquinhas`.
extension VaquinhaParaLinha on Vaquinha {
  /// Converte a entidade.
  VaquinhasCompanion paraLinha() => VaquinhasCompanion.insert(
    id: id,
    titulo: titulo,
    dataRecorrencia: Value(dataRecorrencia?.toIso()),
    dataFinalizacao: Value(dataFinalizacao?.toIso()),
    limiteParticipantes: Value(limiteParticipantes),
    valores: Value(valoresParaJson(valores)),
    chavePix: Value(chavePix),
    modeloMensagem: Value(modeloMensagem),
    dataCriacao: dataCriacao.toIso(),
    criadaEm: criadaEm.toUtc().millisecondsSinceEpoch,
    encerradaEm: Value(encerradaEm?.toIso()),
    diasPorSemana: Value(diasPorSemana),
  );
}

CalendarDate? _data(String? iso) =>
    iso == null ? null : CalendarDate.parse(iso);

/// Lê a coluna `valores` (SDD 6.1): lista de `aPartirDe`, `modo` e `centavos`.
List<ValorVaquinha> valoresDoJson(String json) => [
  for (final item in jsonDecode(json) as List<dynamic>)
    if (item case {
      'aPartirDe': final int aPartirDe,
      'modo': final String modo,
      'centavos': final int centavos,
    })
      ValorVaquinha(
        aPartirDe: aPartirDe,
        modo: ModoValor.values.byName(modo),
        valor: Money(centavos),
      )
    else
      throw FormatException('valor inválido: $item'),
];

/// Grava a coluna `valores`.
String valoresParaJson(List<ValorVaquinha> valores) => jsonEncode([
  for (final v in valores)
    {
      'aPartirDe': v.aPartirDe,
      'modo': v.modo.name,
      'centavos': v.valor.centavos,
    },
]);
