import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/shared/ui/mascaras.dart';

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
    test('agrupa milhares, aceita vírgula e corta em 2 centavos', () {
      expect(MascaraDinheiro.formatar(''), '');
      expect(MascaraDinheiro.formatar('10'), '10');
      expect(MascaraDinheiro.formatar('1500'), '1.500');
      expect(MascaraDinheiro.formatar('1.500,5'), '1.500,5');
      expect(MascaraDinheiro.formatar('0010'), '10');
      expect(MascaraDinheiro.formatar(',5'), '0,5');
      expect(MascaraDinheiro.formatar('12,345'), '12,34');
      expect(MascaraDinheiro.formatar('12,3,4'), '12,34');
      expect(MascaraDinheiro.formatar(r'R$ 99'), '99');
      expect(MascaraDinheiro.formatar('123456789'), '1.234.567');
    });

    test('ponto digitado no fim vira vírgula', () {
      const m = MascaraDinheiro();
      TextEditingValue digitar(String antes, String depois) =>
          m.formatEditUpdate(
            TextEditingValue(text: antes),
            TextEditingValue(text: depois),
          );
      expect(digitar('10', '10.').text, '10,');
      expect(digitar('10,5', '10,5.').text, '10,5');
      expect(digitar('1.500', '1.50').text, '150');
      expect(digitar('', '25').selection.baseOffset, 2);
    });
  });
}
