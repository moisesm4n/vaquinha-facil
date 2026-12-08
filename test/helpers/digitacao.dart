import 'package:flutter/services.dart';

/// Passa cada tecla de [texto] pela [mascara], como o teclado faz.
///
/// Cada caractere entra na posição do cursor; o resultado de uma tecla é
/// o ponto de partida da próxima.
TextEditingValue digitarTeclaATecla(
  TextInputFormatter mascara,
  String texto, {
  TextEditingValue inicial = TextEditingValue.empty,
}) {
  var valor = inicial;
  for (final tecla in texto.split('')) {
    final c = valor.selection.end < 0 ? valor.text.length : valor.selection.end;
    final novo = TextEditingValue(
      text: '${valor.text.substring(0, c)}$tecla${valor.text.substring(c)}',
      selection: TextSelection.collapsed(offset: c + 1),
    );
    valor = mascara.formatEditUpdate(valor, novo);
  }
  return valor;
}

/// Aperta o backspace [vezes] vezes na posição do cursor de [valor].
TextEditingValue apagar(
  TextInputFormatter mascara,
  TextEditingValue valor, {
  int vezes = 1,
}) {
  var atual = valor;
  for (var i = 0; i < vezes; i++) {
    final c = atual.selection.end;
    if (c <= 0) break;
    final novo = TextEditingValue(
      text: '${atual.text.substring(0, c - 1)}${atual.text.substring(c)}',
      selection: TextSelection.collapsed(offset: c - 1),
    );
    atual = mascara.formatEditUpdate(atual, novo);
  }
  return atual;
}

/// [texto] com o cursor em [posicao].
TextEditingValue comCursor(String texto, int posicao) => TextEditingValue(
  text: texto,
  selection: TextSelection.collapsed(offset: posicao),
);
