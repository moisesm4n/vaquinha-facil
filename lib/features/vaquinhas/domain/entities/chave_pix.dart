import 'package:vaquinha_facil/core/phone/phone_number.dart';

/// Tipos de chave Pix aceitos (RF-07).
enum TipoChavePix {
  /// CPF, 000.000.000-00.
  cpf,

  /// CNPJ, 00.000.000/0000-00.
  cnpj,

  /// Celular, (11) 98765-4321.
  celular,

  /// E-mail.
  email,

  /// Chave aleatória, 8-4-4-4-12 caracteres.
  aleatoria,
}

/// Reconhece e formata a chave Pix enquanto a pessoa digita (RF-07).
///
/// Só dígitos: até 11, CPF (11 que não fecham CPF e formam celular, celular);
/// de 12 a 14, CNPJ. "(" ou "+" no início: celular. Letra ou "@": sem máscara.
abstract final class ChavePix {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _aleatoria = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static String _digitos(String texto) => texto.replaceAll(RegExp(r'\D'), '');

  static bool _livre(String texto) => RegExp('[A-Za-z@]').hasMatch(texto);

  static bool _pareceTelefone(String texto) =>
      texto.startsWith('(') || texto.startsWith('+');

  /// Tipo da chave completa, ou `null` se não é uma chave válida.
  static TipoChavePix? tipo(String texto) {
    final t = texto.trim();
    if (t.isEmpty) return null;
    if (_livre(t)) {
      if (_email.hasMatch(t)) return TipoChavePix.email;
      if (_aleatoria.hasMatch(t)) return TipoChavePix.aleatoria;
      return null;
    }
    final d = _digitos(t);
    if (!_pareceTelefone(t)) {
      if (d.length == 11 && cpfValido(d)) return TipoChavePix.cpf;
      if (d.length == 14 && cnpjValido(d)) return TipoChavePix.cnpj;
    }
    final fone = PhoneNumber.tryParse(t);
    if (fone != null && fone.numero.length == 9) return TipoChavePix.celular;
    return null;
  }

  /// Texto com a máscara do tipo que o que foi digitado até aqui sugere.
  static String formatar(String texto) {
    if (_livre(texto)) return texto.trim();
    final d = _digitos(texto);
    // Só "(" ou "+": a pessoa começou um celular.
    if (d.isEmpty) return _pareceTelefone(texto) ? texto.substring(0, 1) : '';
    if (_pareceTelefone(texto)) return _celular(d);
    if (d.length <= 11) {
      final celular = d.length == 11 && !cpfValido(d);
      final fone = PhoneNumber.tryParse(d);
      if (celular && fone != null && fone.numero.length == 9) {
        return fone.formatado;
      }
      return _aplicar(d, '###.###.###-##');
    }
    return _aplicar(
      d.length > 14 ? d.substring(0, 14) : d,
      '##.###.###/####-##',
    );
  }

  /// Celular digitado com "(" ou "+": tira o 55 e formata o que houver.
  static String _celular(String digitos) {
    var d = digitos;
    if (d.length > 11 && d.startsWith('55')) d = d.substring(2);
    if (d.length > 11) d = d.substring(0, 11);
    return _aplicar(d, d.length > 10 ? '(##) #####-####' : '(##) ####-####');
  }

  /// Põe os [digitos] no [molde] ('#' = dígito) até onde eles chegam.
  static String _aplicar(String digitos, String molde) {
    final saida = StringBuffer();
    var i = 0;
    for (final c in molde.split('')) {
      if (i >= digitos.length) break;
      if (c == '#') {
        saida.write(digitos[i++]);
      } else {
        saida.write(c);
      }
    }
    return saida.toString();
  }

  /// CPF com os dois dígitos verificadores certos.
  static bool cpfValido(String digitos) {
    final d = _digitos(digitos);
    if (d.length != 11 || RegExp(r'^(\d)\1+$').hasMatch(d)) return false;
    int dv(int n) {
      var soma = 0;
      for (var i = 0; i < n; i++) {
        soma += int.parse(d[i]) * (n + 1 - i);
      }
      final r = (soma * 10) % 11;
      return r == 10 ? 0 : r;
    }

    return dv(9) == int.parse(d[9]) && dv(10) == int.parse(d[10]);
  }

  /// CNPJ com os dois dígitos verificadores certos.
  static bool cnpjValido(String digitos) {
    final d = _digitos(digitos);
    if (d.length != 14 || RegExp(r'^(\d)\1+$').hasMatch(d)) return false;
    int dv(List<int> pesos) {
      var soma = 0;
      for (var i = 0; i < pesos.length; i++) {
        soma += int.parse(d[i]) * pesos[i];
      }
      final r = soma % 11;
      return r < 2 ? 0 : 11 - r;
    }

    const p1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    const p2 = [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    return dv(p1) == int.parse(d[12]) && dv(p2) == int.parse(d[13]);
  }
}
