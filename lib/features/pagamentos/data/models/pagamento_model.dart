import 'package:drift/drift.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';

/// Linha da tabela `pagamentos` para a entidade.
extension PagamentoRowParaEntidade on PagamentoRow {
  /// Converte a linha.
  Pagamento paraEntidade() => Pagamento(
    id: id,
    participanteId: participanteId,
    numeroPeriodo: numeroPeriodo,
    dataPagamento: CalendarDate.parse(dataPagamento),
    valor: valorCentavos == null ? null : Money(valorCentavos!),
    forma: forma == null ? null : FormaPagamento.values.byName(forma!),
    observacao: observacao,
    registradoEm: DateTime.fromMillisecondsSinceEpoch(
      registradoEm,
      isUtc: true,
    ),
  );
}

/// Entidade para a linha da tabela `pagamentos`.
extension PagamentoParaLinha on Pagamento {
  /// Converte a entidade.
  PagamentosCompanion paraLinha() => PagamentosCompanion.insert(
    id: id,
    participanteId: participanteId,
    numeroPeriodo: Value(numeroPeriodo),
    dataPagamento: dataPagamento.toIso(),
    valorCentavos: Value(valor?.centavos),
    forma: Value(forma?.name),
    observacao: Value(observacao),
    registradoEm: registradoEm.toUtc().millisecondsSinceEpoch,
  );
}

/// Participante lido no JOIN do relatório.
///
/// Repete o mapeamento da feature participantes, porque uma feature só usa
/// a outra pela camada domain (SDD 4, regra 4).
extension ParticipanteDoRelatorio on ParticipanteRow {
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
