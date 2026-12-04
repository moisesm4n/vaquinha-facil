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
