import 'package:equatable/equatable.dart';

/// Por que um telefone digitado foi recusado (RF-14).
enum ErroTelefone {
  /// Faltam dígitos: sem DDD ou número curto.
  incompleto,

  /// Tem dígitos suficientes, mas não é um telefone do Brasil.
  invalido,
}

/// Telefone brasileiro guardado em E.164, como +5511987654321 (RN-15).
final class PhoneNumber extends Equatable {
  const new _(this.ddd, this.numero);

  /// Lê um número já gravado em E.164 (+55 DDD número).
  factory fromE164(String e164) {
    final telefone = tryParse(e164);
    if (telefone == null || !e164.startsWith('+55')) {
      throw FormatException('Telefone E.164 inválido', e164);
    }
    return telefone;
  }

  static const _ddds = {
    11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 24, 27, 28, 31, 32, 33, //
    34, 35, 37, 38, 41, 42, 43, 44, 45, 46, 47, 48, 49, 51, 53, 54, 55,
    61, 62, 63, 64, 65, 66, 67, 68, 69, 71, 73, 74, 75, 77, 79, 81, 82,
    83, 84, 85, 86, 87, 88, 89, 91, 92, 93, 94, 95, 96, 97, 98, 99,
  };

  /// Código de área, ex.: "11".
  final String ddd;

  /// Número sem DDD, com 8 ou 9 dígitos.
  final String numero;

  /// Diz por que [texto] não é um telefone válido, ou `null` se for.
  static ErroTelefone? validar(String texto) => _ler(texto).$2;

  /// Lê o que a pessoa digitou, com ou sem +55, máscara e espaços.
  static PhoneNumber? tryParse(String texto) => _ler(texto).$1;

  static (PhoneNumber?, ErroTelefone?) _ler(String texto) {
    var digitos = texto.replaceAll(RegExp(r'\D'), '');
    if (digitos.startsWith('0')) {
      // Nenhum DDD começa com 0: é o zero de longa distância, às vezes
      // seguido do código da operadora (0 21 11 ...), que também sai.
      digitos = digitos.substring(1);
      if (digitos.length > 11) digitos = digitos.substring(2);
    } else if (digitos.length > 11 && digitos.startsWith('55')) {
      // +55 só sai quando sobram 10 ou 11 dígitos; "55" também é DDD.
      digitos = digitos.substring(2);
    }
    if (digitos.length < 10) return (null, ErroTelefone.incompleto);
    if (digitos.length > 11) return (null, ErroTelefone.invalido);
    final ddd = digitos.substring(0, 2);
    final numero = digitos.substring(2);
    final celularOk = numero.length == 9 && numero.startsWith('9');
    final fixoOk = numero.length == 8 && !numero.startsWith(RegExp('[01]'));
    if (!_ddds.contains(int.parse(ddd)) || !(celularOk || fixoOk)) {
      return (null, ErroTelefone.invalido);
    }
    return (PhoneNumber._(ddd, numero), null);
  }

  /// Formato gravado no banco: +5511987654321.
  String get e164 => '+55$ddd$numero';

  /// Formato do link `wa.me`: 5511987654321.
  String get paraWhatsApp => '55$ddd$numero';

  /// Formato exibido: (11) 98765-4321.
  String get formatado {
    final corte = numero.length - 4;
    return '($ddd) ${numero.substring(0, corte)}-${numero.substring(corte)}';
  }

  @override
  List<Object> get props => [ddd, numero];

  // Telefones nunca vão para logs (RNF-21).
  @override
  bool get stringify => false;
}
