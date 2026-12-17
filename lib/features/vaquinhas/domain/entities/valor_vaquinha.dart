import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/money/money.dart';

/// Como o valor da vaquinha é cobrado (RF-06).
enum ModoValor {
  /// Cada pessoa paga o valor inteiro.
  porPessoa,

  /// O valor é dividido entre quem participa de cada período.
  total,
}

/// Valor da vaquinha a partir de um período (RF-06, RN-20).
///
/// A vaquinha guarda a lista em ordem; vale a última que começa até o período.
final class ValorVaquinha extends Equatable {
  /// Cria o valor.
  const new({required this.aPartirDe, required this.modo, required this.valor});

  /// Primeiro período em que vale.
  final int aPartirDe;

  /// Por pessoa ou total a dividir.
  final ModoValor modo;

  /// Valor em reais, maior que zero.
  final Money valor;

  /// Mesmo modo e valor, de qualquer período.
  bool mesmoQue(ModoValor modo, Money valor) =>
      this.modo == modo && this.valor == valor;

  @override
  List<Object?> get props => [aPartirDe, modo, valor];
}
