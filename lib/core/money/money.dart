import 'package:equatable/equatable.dart';

/// Valor em reais guardado em centavos, sem `double` (SDD 5.1).
final class Money extends Equatable implements Comparable<Money> {
  /// Cria o valor a partir de [centavos].
  const new(this.centavos);

  /// Zero real.
  static const zero = Money(0);

  static final _entrada = RegExp(r'^(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?$');

  /// Lê o que a pessoa digitou: "10", "10,5", "1.234,56" ou "R$ 10,00".
  ///
  /// Devolve `null` se o texto não for um valor em reais.
  static Money? tryParse(String texto) {
    final limpo = texto.replaceAll(r'R$', '').replaceAll(' ', '').trim();
    final m = _entrada.firstMatch(limpo);
    if (m == null) return null;
    final reais = int.parse(m.group(1)!.replaceAll('.', ''));
    final cents = (m.group(2) ?? '0').padRight(2, '0');
    return Money(reais * 100 + int.parse(cents));
  }

  /// Valor em centavos.
  final int centavos;

  /// Valor maior que zero.
  bool get positivo => centavos > 0;

  /// Soma dois valores.
  Money operator +(Money outro) => Money(centavos + outro.centavos);

  /// Subtrai um valor; pode ficar negativo.
  Money operator -(Money outro) => Money(centavos - outro.centavos);

  /// Multiplica por uma quantidade inteira.
  Money operator *(int vezes) => Money(centavos * vezes);

  /// Parte de cada uma das [partes], com centavos arredondados para cima,
  /// para a soma das partes fechar o total (RF-06).
  Money dividido(int partes) {
    assert(partes > 0, 'divisão por zero');
    return Money((centavos + partes - 1) ~/ partes);
  }

  /// O menor entre este e [outro].
  Money menorQue(Money outro) => compareTo(outro) <= 0 ? this : outro;

  /// Zero se for negativo.
  Money get naoNegativo => centavos < 0 ? Money.zero : this;

  /// Valor sem o símbolo: "1.234,56".
  String get semSimbolo {
    final negativo = centavos < 0;
    final abs = centavos.abs();
    final reais = (abs ~/ 100).toString();
    final grupos = <String>[];
    for (var fim = reais.length; fim > 0; fim -= 3) {
      grupos.insert(0, reais.substring(fim - 3 < 0 ? 0 : fim - 3, fim));
    }
    final cents = (abs % 100).toString().padLeft(2, '0');
    return '${negativo ? '-' : ''}${grupos.join('.')},$cents';
  }

  /// Valor com o símbolo: "R$ 1.234,56".
  String get formatado => 'R\$ $semSimbolo';

  @override
  int compareTo(Money other) => centavos.compareTo(other.centavos);

  @override
  List<Object> get props => [centavos];

  @override
  String toString() => formatado;
}
