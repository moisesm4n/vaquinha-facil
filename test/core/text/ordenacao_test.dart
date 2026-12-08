import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/text/ordenacao.dart';

void main() {
  test('ordena sem acentos e sem caixa (SDD 6.1)', () {
    final nomes = ['Zélia', 'álvaro', 'Alberto', 'Érica', 'eduardo', 'Çamile']
      ..sort(compararNomes);
    expect(nomes, ['Alberto', 'álvaro', 'Çamile', 'eduardo', 'Érica', 'Zélia']);
  });

  test('chave sem acento e em minúsculas', () {
    expect(chaveDeOrdenacao('  João Ñandu '), 'joao nandu');
  });

  test('nomes iguais sem acento desempatam pelo texto original', () {
    expect(compararNomes('Ana', 'Aná'), lessThan(0));
  });

  test('nomeContem ignora acentos, caixa e espaços nas pontas (RF-20)', () {
    expect(nomeContem('José da Silva', 'jose'), isTrue);
    expect(nomeContem('Joana Conceição', ' CONCEICAO '), isTrue);
    expect(nomeContem('Maria Souza', 'souza'), isTrue);
    expect(nomeContem('Maria Souza', 'joão'), isFalse);
    expect(nomeContem('Maria Souza', ''), isTrue);
  });
}
