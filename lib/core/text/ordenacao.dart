const _semAcento = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'ñ': 'n',
};

/// Chave de ordenação sem acentos e sem caixa (SDD 6.1).
///
/// "Álvaro" fica junto de "Alberto", e não depois de "Zélia".
String chaveDeOrdenacao(String texto) {
  final minusculo = texto.trim().toLowerCase();
  final buffer = StringBuffer();
  for (final rune in minusculo.runes) {
    final c = String.fromCharCode(rune);
    buffer.write(_semAcento[c] ?? c);
  }
  return buffer.toString();
}

/// Compara dois nomes para ordem alfabética em português.
int compararNomes(String a, String b) {
  final r = chaveDeOrdenacao(a).compareTo(chaveDeOrdenacao(b));
  return r != 0 ? r : a.compareTo(b);
}

/// O [nome] contém a [busca], sem diferenciar acentos nem maiúsculas (RF-20).
///
/// Busca vazia aceita qualquer nome.
bool nomeContem(String nome, String busca) =>
    chaveDeOrdenacao(nome).contains(chaveDeOrdenacao(busca));
