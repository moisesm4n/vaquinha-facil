import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/shared/ui/mascaras.dart';

import '../../helpers/digitacao.dart';

void main() {
  test('formata enquanto digita (RN-15)', () {
    expect(MascaraTelefone.formatar(''), '');
    expect(MascaraTelefone.formatar('1'), '(1');
    expect(MascaraTelefone.formatar('119'), '(11) 9');
    expect(MascaraTelefone.formatar('1134567890'), '(11) 3456-7890');
    expect(MascaraTelefone.formatar('11987654321'), '(11) 98765-4321');
    expect(MascaraTelefone.formatar('5511987654321'), '5511987654321');
  });

  test('o formatter aplica a máscara e põe o cursor no fim', () {
    const mascara = MascaraTelefone();
    final r = mascara.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '11987654321'),
    );
    expect(r.text, '(11) 98765-4321');
    expect(r.selection.baseOffset, r.text.length);
    final longo = mascara.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '55119876543210000'),
    );
    expect(longo.text, '5511987654321');
  });

  group('MascaraDinheiro', () {
    test('enche pelos centavos e agrupa os milhares', () {
      expect(MascaraDinheiro.formatar(''), '');
      expect(MascaraDinheiro.formatar('0'), '0,00');
      expect(MascaraDinheiro.formatar('5'), '0,05');
      expect(MascaraDinheiro.formatar('1500'), '15,00');
      expect(MascaraDinheiro.formatar('150000'), '1.500,00');
      expect(MascaraDinheiro.formatar('0,05'), '0,05');
      expect(MascaraDinheiro.formatar('999999999'), '9.999.999,99');
    });

    test('ponto e vírgula não mudam o valor: só os dígitos contam', () {
      // "1.500" não vira R$ 1,50 nem "10.50" colado vira 1.050.
      expect(MascaraDinheiro.formatar('10.50'), '10,50');
      expect(MascaraDinheiro.formatar('1.500'), '15,00');
      expect(
        digitarTeclaATecla(const MascaraDinheiro(), '1.500').text,
        '15,00',
      );
    });

    test('tecla a tecla, com cursor e limite de dígitos', () {
      const m = MascaraDinheiro();
      final r = digitarTeclaATecla(m, '1500');
      expect(r.text, '15,00');
      expect(r.selection.baseOffset, 5);
      final cheio = digitarTeclaATecla(m, '9999999999');
      expect(cheio.text, '9.999.999,99');
      // Apagar a vírgula apaga o dígito antes dela.
      final semCinco = apagar(m, comCursor('15,00', 3));
      expect(semCinco.text, '1,00');
      expect(semCinco.selection.baseOffset, 2);
      // Editar no meio mantém o cursor depois do dígito novo.
      final meio = digitarTeclaATecla(m, '2', inicial: comCursor('15,00', 1));
      expect(meio.text, '125,00');
      expect(meio.selection.baseOffset, 2);
    });
  });

  group('cursor das máscaras', () {
    test('telefone: editar no meio não manda o cursor para o fim', () {
      final r = digitarTeclaATecla(
        const MascaraTelefone(),
        '9',
        inicial: comCursor('(11) 8765-4321', 5),
      );
      expect(r.text, '(11) 98765-4321');
      expect(r.selection.baseOffset, 6);
    });

    test('cursorAntesDeDigitos e digitosADireita', () {
      expect(cursorAntesDeDigitos('(11', 2).baseOffset, 1);
      expect(cursorAntesDeDigitos('12', 5).baseOffset, 0);
      expect(digitosADireita(const TextEditingValue(text: '12')), 0);
      expect(digitosADireita(comCursor('1.234', 2)), 3);
    });

    test('apagar pontuação sem dígito antes não muda nada', () {
      const antigo = TextEditingValue(text: '(1');
      final novo = comCursor('1', 0);
      expect(apagarDigitoAntesDaPontuacao(antigo, novo), novo);
    });
  });
}
