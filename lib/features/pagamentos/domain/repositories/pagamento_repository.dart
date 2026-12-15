import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

/// Participante que participa de um período, com o pagamento dele, se houver.
typedef LinhaDoPeriodo = ({Participante participante, Pagamento? pagamento});

/// Participante com todos os pagamentos dele, de qualquer período (RF-38).
typedef ParticipanteComPagamentos = ({
  Participante participante,
  List<Pagamento> pagamentos,
});

/// Totais de um período, para o cartão do Início (RF-05).
///
/// `ultimoPagamento` é o registro mais recente da vaquinha, de qualquer
/// período: ordena o Início pela vaquinha usada por último (Design 5.2).
typedef ContagemPeriodo = ({
  int participantes,
  int pagos,
  DateTime? ultimoPagamento,
});

/// Acesso aos pagamentos guardados (SDD 6.2 e 6.3).
abstract interface class PagamentoRepository {
  /// Quem participa do [periodo] e o pagamento de cada um (SDD 6.2).
  Stream<List<LinhaDoPeriodo>> watchRelatorio(
    String vaquinhaId,
    Periodo periodo,
  );

  /// Contagem de cada vaquinha no período dado, por id da vaquinha.
  Stream<Map<String, ContagemPeriodo>> watchContagens(
    Map<String, Periodo> periodos,
  );

  /// Cada participante da vaquinha, quem saiu inclusive, com os pagamentos.
  Stream<List<ParticipanteComPagamentos>> watchPorParticipante(
    String vaquinhaId,
  );

  /// Pagamentos do participante, de todos os períodos.
  Future<List<Pagamento>> doParticipante(String participanteId);

  /// Um pagamento, ou `null` se não existe.
  Future<Pagamento?> porId(String id);

  /// Pagamento do participante no período, ou `null`.
  Future<Pagamento?> doPeriodo(String participanteId, int numeroPeriodo);

  /// Grava um novo; se já houver um no período, devolve `PagamentoJaExiste`.
  Future<Result<Pagamento>> inserir(Pagamento pagamento);

  /// Atualiza um existente.
  Future<void> atualizar(Pagamento pagamento);

  /// Apaga (RF-24).
  Future<void> remover(String id);
}
