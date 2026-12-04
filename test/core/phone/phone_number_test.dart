import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';

void main() {
  group('PhoneNumber', () {
    test('aceita celular com ou sem +55 e máscara (RF-14)', () {
      for (final t in [
        '11987654321',
        '(11) 98765-4321',
        '+55 11 98765-4321',
        '5511987654321',
        '011 98765-4321',
      ]) {
        final p = PhoneNumber.tryParse(t);
        expect(p?.e164, '+5511987654321', reason: t);
      }
    });

    test('tira o zero de longa distância e o código da operadora', () {
      expect(PhoneNumber.tryParse('011 3456-7890')?.e164, '+551134567890');
      expect(
        PhoneNumber.tryParse('0 21 11 98765-4321')?.e164,
        '+5511987654321',
      );
      expect(PhoneNumber.tryParse('0 15 21 3456-7890')?.e164, '+552134567890');
      expect(PhoneNumber.validar('0 11 9876'), ErroTelefone.incompleto);
    });

    test('aceita fixo de 8 dígitos', () {
      final p = PhoneNumber.tryParse('(21) 3456-7890')!;
      expect(p.e164, '+552134567890');
      expect(p.formatado, '(21) 3456-7890');
    });

    test('DDD 55 sem +55 continua sendo DDD', () {
      expect(PhoneNumber.tryParse('55 99876-5432')?.ddd, '55');
    });

    test('formata para exibir e para o WhatsApp (RN-15)', () {
      final p = PhoneNumber.tryParse('11987654321')!;
      expect(p.formatado, '(11) 98765-4321');
      expect(p.paraWhatsApp, '5511987654321');
      expect(p.toString(), isNot(contains('98765')));
    });

    test('número curto é incompleto', () {
      for (final t in ['', '987654321', '(11) 9876-543']) {
        expect(PhoneNumber.validar(t), ErroTelefone.incompleto, reason: t);
      }
    });

    test('número que não é do Brasil é inválido', () {
      for (final t in [
        '10 98765-4321', // DDD inexistente
        '11 88765-4321', // 9 dígitos sem começar com 9
        '11 1234-5678', // fixo começando com 1
        '+1 415 555 01234', // longo demais
      ]) {
        expect(PhoneNumber.validar(t), ErroTelefone.invalido, reason: t);
      }
    });

    test('lê E.164 gravado e compara por valor', () {
      final p = PhoneNumber.fromE164('+5511987654321');
      expect(p, PhoneNumber.tryParse('11 98765-4321'));
      expect(() => PhoneNumber.fromE164('11987654321'), throwsFormatException);
      expect(PhoneNumber.validar('11987654321'), isNull);
    });
  });
}
