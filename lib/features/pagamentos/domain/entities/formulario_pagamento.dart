import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';

/// Campos da folha de pagamento (RF-21 a RF-26).
final class FormularioPagamento {
  /// Cria o formulário.
  const new({
    required this.dataPagamento,
    this.valor,
    this.forma,
    this.observacao,
  });

  /// Campo da data do pagamento.
  static const campoData = 'dataPagamento';

  /// Campo do valor pago.
  static const campoValor = 'valor';

  /// Campo da observação.
  static const campoObservacao = 'observacao';

  /// Campo do período pago.
  static const campoPeriodo = 'numeroPeriodo';

  /// Data depois de hoje (RN-11).
  static const dataFutura = 'dataFutura';

  /// Valor zero.
  static const naoPositivo = 'naoPositivo';

  /// Valor em branco numa vaquinha com valor (RN-21).
  static const valorObrigatorio = 'valorObrigatorio';

  /// Observação maior que 140 caracteres.
  static const longa = 'longa';

  /// Período que ainda não existe.
  static const periodoFuturo = 'periodoFuturo';

  /// A pessoa não participa do período (RN-09, RN-10).
  static const foraDoPeriodo = 'foraDoPeriodo';

  /// Dia do pagamento.
  final CalendarDate dataPagamento;

  /// Valor pago.
  final Money? valor;

  /// Forma de pagamento.
  final FormaPagamento? forma;

  /// Observação.
  final String? observacao;

  /// Observação sem espaços; vazia vira `null`.
  String? get observacaoLimpa {
    final o = observacao?.trim();
    return o == null || o.isEmpty ? null : o;
  }

  /// Erros que não dependem do período nem do participante.
  List<ErroCampo> validar(CalendarDate hoje) {
    final valor = this.valor;
    final observacao = observacaoLimpa;
    return [
      if (dataPagamento.isAfter(hoje))
        ErroCampo(campoData, dataFutura, dataMinima: hoje),
      if (valor != null && !valor.positivo)
        const ErroCampo(campoValor, naoPositivo),
      if (observacao != null && observacao.length > Pagamento.maxObservacao)
        const ErroCampo(campoObservacao, longa),
    ];
  }
}
