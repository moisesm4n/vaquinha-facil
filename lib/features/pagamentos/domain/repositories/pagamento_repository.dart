import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

/// Participante com todos os pagamentos dele, de qualquer período (RF-38).
typedef ParticipanteComPagamentos = ({
  Participante participante,
  List<Pagamento> pagamentos,
});

/// Quanto um participante já pagou, somado (RN-21).
///
/// `livre` soma os pagamentos sem período; `marcados` são os com período,
/// que quitam primeiro o próprio período (RN-20, RN-21).
typedef TotalPago = ({
  Participante participante,
  Money livre,
  List<PagamentoMarcado> marcados,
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
  /// Contagem de cada vaquinha no período dado, por id da vaquinha.
  ///
  /// Conta pagamentos com aquele número de período: serve à vaquinha sem
  /// valor (RN-08); `ultimoPagamento` vale para todas.
  Stream<Map<String, ContagemPeriodo>> watchContagens(
    Map<String, Periodo> periodos,
  );

  /// Cada participante das [vaquinhaIds] com a soma do que pagou (RN-21).
  Stream<Map<String, List<TotalPago>>> watchTotais(Set<String> vaquinhaIds);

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
