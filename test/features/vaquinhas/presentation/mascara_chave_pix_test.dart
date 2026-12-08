import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/chave_pix.dart';
import 'package:vaquinha_facil/features/vaquinhas/presentation/widgets/mascara_chave_pix.dart';

import '../../../helpers/digitacao.dart';

void main() {
  const m = MascaraChavePix();
  String digitar(String texto) => digitarTeclaATecla(m, texto).text;

  group('tecla a tecla (RF-07)', () {
    test('CPF, CNPJ e celular ganham a pontuação aos poucos', () {
      expect(digitar('5299'), '529.9');
      expect(digitar('52998224725'), '529.982.247-25');
      expect(digitar('11222333000181'), '11.222.333/0001-81');
      expect(digitar('11987654321'), '(11) 98765-4321');
      expect(digitar('(11987654321'), '(11) 98765-4321');
      expect(digitar('+5511987654321'), '(11) 98765-4321');
    });

    test('e-mail que começa com números perde a pontuação da máscara', () {
      const email = '20231234@aluno.ufx.br';
      expect(digitar(email), email);
      expect(ChavePix.tipo(email), TipoChavePix.email);
      expect(digitar('52998224725@igreja.org'), '52998224725@igreja.org');
    });

    test('chave aleatória que começa com dígitos fica como foi digitada', () {
      const chave = '12345678-1234-4abc-8def-123456789012';
      expect(digitar(chave), chave);
      expect(ChavePix.tipo(chave), TipoChavePix.aleatoria);
      const soDigitos = '12345678-1234-1234-1234-123456789012';
      expect(digitar(soDigitos), soDigitos);
      expect(ChavePix.tipo(soDigitos), TipoChavePix.aleatoria);
    });

    test('pontuação digitada no lugar da máscara continua valendo', () {
      expect(digitar('529.982.247-25'), '529.982.247-25');
      expect(digitar('(11) 98765-4321'), '(11) 98765-4321');
    });

    test('com "(" digitado, o CNPJ não fica preso na máscara de celular', () {
      // Os 11 primeiros dígitos formam celular, mas a pessoa seguiu digitando.
      expect(digitar('11987654321000'), '11.987.654/3210-00');
    });

    test('texto livre sem letra não é apagado', () {
      expect(digitar('çã'), 'çã');
    });
  });

  group('cursor e apagar', () {
    test('editar no meio mantém o cursor depois do dígito editado', () {
      final r = digitarTeclaATecla(
        m,
        '0',
        inicial: comCursor('123.456.789', 5),
      );
      expect(r.text, '123.405.678-9');
      expect(r.selection.baseOffset, 6);
    });

    test('backspace depois da pontuação apaga o dígito antes dela', () {
      final r = apagar(m, comCursor('529.982', 4));
      expect(r.text, '529.82');
      expect(r.selection.baseOffset, 2);
    });

    test('backspace na pontuação digitada à mão apaga só ela', () {
      final livre = digitarTeclaATecla(m, '12345678-');
      expect(apagar(m, livre).text, '123.456.78');
    });

    test('apagar a letra volta a mostrar a máscara', () {
      final email = digitarTeclaATecla(m, '20231234@');
      expect(apagar(m, email).text, '202.312.34');
      expect(
        digitarTeclaATecla(m, '5', inicial: apagar(m, email)).text,
        '202.312.345',
      );
    });

    test('celular começado com "(" segue celular depois de apagar', () {
      final r = apagar(m, digitarTeclaATecla(m, '(119'));
      expect(r.text, '(11');
    });
  });
}
