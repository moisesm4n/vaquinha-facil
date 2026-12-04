import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/features/participantes/presentation/widgets/campo_telefone.dart';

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
}
