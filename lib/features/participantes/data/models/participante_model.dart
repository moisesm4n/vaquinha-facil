import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';

/// Linha da tabela `participantes` para a entidade.
extension ParticipanteRowParaEntidade on ParticipanteRow {
  /// Converte a linha.
  Participante paraEntidade() => Participante(
    id: id,
    vaquinhaId: vaquinhaId,
    nome: nome,
    telefone: PhoneNumber.fromE164(telefone),
    entradaEm: CalendarDate.parse(entradaEm),
    saidaEm: saidaEm == null ? null : CalendarDate.parse(saidaEm!),
  );
}

/// Entidade para a linha da tabela `participantes`.
extension ParticipanteParaLinha on Participante {
  /// Converte a entidade.
  ParticipantesCompanion paraLinha() => ParticipantesCompanion.insert(
    id: id,
    vaquinhaId: vaquinhaId,
    nome: nome,
    telefone: telefone.e164,
    entradaEm: entradaEm.toIso(),
    saidaEm: Value(saidaEm?.toIso()),
  );
}
