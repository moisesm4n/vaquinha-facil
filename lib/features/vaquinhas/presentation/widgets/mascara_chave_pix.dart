import 'package:flutter/services.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/chave_pix.dart';

/// Máscara da chave Pix que muda com o que a pessoa digita (RF-07).
///
/// CPF, CNPJ ou celular ganham a pontuação; e-mail e chave aleatória ficam
/// como foram digitados. A regra de cada tipo está em `ChavePix`.
class MascaraChavePix extends TextInputFormatter {
  /// Cria a máscara.
  const new();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final texto = newValue.text;
    // E-mail e chave aleatória não têm máscara: o cursor fica onde está.
    if (RegExp('[A-Za-z@]').hasMatch(texto)) return newValue;
    final formatado = ChavePix.formatar(texto);
    return TextEditingValue(
      text: formatado,
      selection: TextSelection.collapsed(offset: formatado.length),
    );
  }
}
