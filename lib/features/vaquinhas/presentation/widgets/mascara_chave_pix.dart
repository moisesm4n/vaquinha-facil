import 'package:flutter/services.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/chave_pix.dart';
import 'package:vaquinha_facil/shared/ui/mascaras.dart';

/// Máscara da chave Pix que muda com o que a pessoa digita (RF-07).
///
/// Só dígitos ganham a pontuação de CPF, CNPJ ou celular (regras em
/// `ChavePix`). Letra, "@" ou pontuação digitada à mão tiram a máscara e o
/// campo volta ao que foi digitado, sem a pontuação que a máscara pôs.
class MascaraChavePix extends TextInputFormatter {
  /// Cria a máscara.
  const new();

  static final _livre = RegExp('[A-Za-z@]');
  static final _soDigitos = RegExp(r'^\d*$');
  static final _celular = RegExp('^[(+]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final antigo = oldValue.text;
    if (_pontuacaoNoLugar(antigo, newValue.text)) return newValue;
    final mascarado =
        !_livre.hasMatch(antigo) && ChavePix.formatar(antigo) == antigo;
    final bruto = mascarado
        ? _semMascara(antigo, apagarDigitoAntesDaPontuacao(oldValue, newValue))
        : newValue;
    final texto = bruto.text;
    if (_livre.hasMatch(texto)) return bruto;
    final formatado = ChavePix.formatar(texto);
    // Pontuação que a máscara não poria ali foi digitada: fica como está.
    // Com "(" ou "+" é celular, e a máscara decide a pontuação.
    final livre = !_soDigitos.hasMatch(texto) && !_celular.hasMatch(texto);
    if (livre && formatado != texto) return bruto;
    return TextEditingValue(
      text: formatado,
      selection: cursorAntesDeDigitos(formatado, digitosADireita(bruto)),
    );
  }

  /// A pessoa digitou a pontuação que a máscara poria ali, como em "529.".
  static bool _pontuacaoNoLugar(String antigo, String novo) =>
      novo.length > antigo.length &&
      RegExp(r'^[^A-Za-z@]*[^A-Za-z@\d]$').hasMatch(novo) &&
      ChavePix.formatar('${novo}0').startsWith(novo);

  /// [novo] sem a pontuação que a máscara tinha posto em [antigo].
  ///
  /// Só o trecho digitado agora fica como veio. Um "(" ou "+" no começo fica
  /// se foi a pessoa que digitou, e não a máscara de celular.
  static TextEditingValue _semMascara(String antigo, TextEditingValue novo) {
    final texto = novo.text;
    final fimDoCursor = novo.selection.end;
    final cursor = fimDoCursor < 0 || fimDoCursor > texto.length
        ? texto.length
        : fimDoCursor;
    // Trecho alterado: o que muda entre os dois textos, sem passar do cursor.
    final limite = antigo.length < texto.length ? antigo.length : texto.length;
    var p = 0;
    while (p < limite && p < cursor && antigo[p] == texto[p]) {
      p++;
    }
    var s = 0;
    while (s < limite - p &&
        s < texto.length - cursor &&
        antigo[antigo.length - 1 - s] == texto[texto.length - 1 - s]) {
      s++;
    }
    final digitado = texto.substring(p, texto.length - s);
    final daPessoa =
        _celular.hasMatch(antigo) &&
        ChavePix.formatar(antigo.replaceAll(RegExp(r'\D'), '')) != antigo;
    var inicio = antigo.substring(0, p).replaceAll(RegExp(r'\D'), '');
    if (daPessoa && p > 0) inicio = '${antigo[0]}$inicio';
    final fim = antigo
        .substring(antigo.length - s)
        .replaceAll(RegExp(r'\D'), '');
    return TextEditingValue(
      text: '$inicio$digitado$fim',
      selection: TextSelection.collapsed(offset: inicio.length + cursor - p),
    );
  }
}
