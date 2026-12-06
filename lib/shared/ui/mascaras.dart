import 'package:flutter/services.dart';

/// Máscara do telefone: (11) 98765-4321 ou (11) 3456-7890 (RF-14, RN-15).
///
/// Com +55 ou mais de 11 dígitos, deixa só os dígitos: o domínio interpreta.
class MascaraTelefone extends TextInputFormatter {
  /// Cria a máscara.
  const new();

  /// Formata [digitos] já sem máscara.
  static String formatar(String digitos) {
    final d = digitos.replaceAll(RegExp(r'\D'), '');
    if (d.length > 11 || d.isEmpty) return d;
    if (d.length <= 2) return '($d';
    final ddd = d.substring(0, 2);
    final resto = d.substring(2);
    final corte = resto.length > 8 ? 5 : 4;
    if (resto.length <= corte) return '($ddd) $resto';
    return '($ddd) ${resto.substring(0, corte)}-${resto.substring(corte)}';
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitos = newValue.text.replaceAll(RegExp(r'\D'), '');
    final texto = formatar(
      digitos.length > 13 ? digitos.substring(0, 13) : digitos,
    );
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}

/// Máscara de valor em reais: 1.500,50 enquanto a pessoa digita (RF-06).
///
/// Milhares com ponto, uma vírgula e até 2 centavos; um ponto digitado no
/// fim vira vírgula (há teclados só com ponto). O "R$" fica no prefixo.
class MascaraDinheiro extends TextInputFormatter {
  /// Cria a máscara.
  const new();

  /// Maior parte inteira aceita, em dígitos (até R$ 9.999.999).
  static const maxDigitos = 7;

  /// Formata [texto] já sem a máscara de milhares.
  static String formatar(String texto) {
    final virgula = texto.indexOf(',');
    var inteiro = (virgula < 0 ? texto : texto.substring(0, virgula))
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (inteiro.length > maxDigitos) {
      inteiro = inteiro.substring(0, maxDigitos);
    }
    final grupos = <String>[];
    for (var fim = inteiro.length; fim > 0; fim -= 3) {
      grupos.insert(0, inteiro.substring(fim - 3 < 0 ? 0 : fim - 3, fim));
    }
    final parteInteira = grupos.join('.');
    if (virgula < 0) return parteInteira;
    final centavos = texto.substring(virgula + 1).replaceAll(RegExp(r'\D'), '');
    final dois = centavos.length > 2 ? centavos.substring(0, 2) : centavos;
    return '${parteInteira.isEmpty ? '0' : parteInteira},$dois';
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var texto = newValue.text;
    final digitouPonto =
        texto.endsWith('.') && texto.length > oldValue.text.length;
    if (digitouPonto && !texto.contains(',')) {
      texto = '${texto.substring(0, texto.length - 1)},';
    }
    final formatado = formatar(texto);
    return TextEditingValue(
      text: formatado,
      selection: TextSelection.collapsed(offset: formatado.length),
    );
  }
}
