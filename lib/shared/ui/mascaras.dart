import 'package:flutter/services.dart';

final _naoDigito = RegExp(r'\D');
final _digito = RegExp(r'\d');

/// Quantos dígitos ficam à direita do cursor de [valor].
int digitosADireita(TextEditingValue valor) {
  final fim = valor.selection.end;
  if (fim < 0 || fim > valor.text.length) return 0;
  return valor.text.substring(fim).replaceAll(_naoDigito, '').length;
}

/// Cursor em [texto] com [digitos] dígitos à sua direita.
///
/// Mantém o cursor junto do dígito que a pessoa editou quando a máscara
/// põe ou tira pontuação antes dele.
TextSelection cursorAntesDeDigitos(String texto, int digitos) {
  var restantes = digitos;
  for (var i = texto.length; i > 0; i--) {
    if (restantes <= 0) return TextSelection.collapsed(offset: i);
    if (_digito.hasMatch(texto[i - 1])) restantes--;
  }
  return const TextSelection.collapsed(offset: 0);
}

/// Se a pessoa apagou só pontuação da máscara, apaga o dígito antes dela.
///
/// Sem isso, o backspace logo depois de "." ou "-" não faria nada: a máscara
/// poria a pontuação de volta no mesmo lugar.
TextEditingValue apagarDigitoAntesDaPontuacao(
  TextEditingValue antigo,
  TextEditingValue novo,
) {
  final removidos = antigo.text.length - novo.text.length;
  final cursor = novo.selection.end;
  if (removidos <= 0 || !novo.selection.isCollapsed) return novo;
  if (cursor < 0 || cursor > novo.text.length) return novo;
  final antes = novo.text.substring(0, cursor);
  final depois = novo.text.substring(cursor);
  if (!antigo.text.startsWith(antes) || !antigo.text.endsWith(depois)) {
    return novo;
  }
  final apagado = antigo.text.substring(cursor, cursor + removidos);
  final i = antes.lastIndexOf(_digito);
  if (_digito.hasMatch(apagado) || i < 0) return novo;
  return TextEditingValue(
    text: '${antes.substring(0, i)}${antes.substring(i + 1)}$depois',
    selection: TextSelection.collapsed(offset: i),
  );
}

/// Máscara do telefone: (11) 98765-4321 ou (11) 3456-7890 (RF-14, RN-15).
///
/// Com +55 ou mais de 11 dígitos, deixa só os dígitos: o domínio interpreta.
class MascaraTelefone extends TextInputFormatter {
  /// Cria a máscara.
  const new();

  /// Formata [digitos] já sem máscara.
  static String formatar(String digitos) {
    final d = digitos.replaceAll(_naoDigito, '');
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
    final editado = apagarDigitoAntesDaPontuacao(oldValue, newValue);
    final digitos = editado.text.replaceAll(_naoDigito, '');
    final texto = formatar(
      digitos.length > 13 ? digitos.substring(0, 13) : digitos,
    );
    return TextEditingValue(
      text: texto,
      selection: cursorAntesDeDigitos(texto, digitosADireita(editado)),
    );
  }
}

/// Máscara de valor em reais que enche pelos centavos, como em banco (RF-06).
///
/// Cada dígito entra pela direita: 1 vira 0,01; 1500 vira 15,00. Ponto e
/// vírgula digitados são ignorados, então não há separador ambíguo.
class MascaraDinheiro extends TextInputFormatter {
  /// Cria a máscara.
  const new();

  /// Máximo de dígitos, centavos incluídos (até R$ 9.999.999,99).
  static const maxDigitos = 9;

  static String _digitos(String texto) =>
      texto.replaceAll(_naoDigito, '').replaceFirst(RegExp(r'^0+(?=\d)'), '');

  /// Formata [texto] tomando os dois últimos dígitos como centavos.
  static String formatar(String texto) {
    final d = _digitos(texto);
    if (d.isEmpty) return '';
    final completo = d.padLeft(3, '0');
    final reais = completo.substring(0, completo.length - 2);
    final grupos = <String>[];
    for (var fim = reais.length; fim > 0; fim -= 3) {
      grupos.insert(0, reais.substring(fim - 3 < 0 ? 0 : fim - 3, fim));
    }
    return '${grupos.join('.')},${completo.substring(completo.length - 2)}';
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (_digitos(newValue.text).length > maxDigitos) return oldValue;
    final editado = apagarDigitoAntesDaPontuacao(oldValue, newValue);
    final texto = formatar(editado.text);
    return TextEditingValue(
      text: texto,
      selection: cursorAntesDeDigitos(texto, digitosADireita(editado)),
    );
  }
}
