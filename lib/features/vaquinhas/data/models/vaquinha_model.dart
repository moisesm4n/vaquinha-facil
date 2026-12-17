import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/money/money.dart';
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
    valorContribuicao: valorCentavos == null ? null : Money(valorCentavos!),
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
    valorCentavos: Value(valorContribuicao?.centavos),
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
