import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/chave_pix.dart';

void main() {
  group('tipo da chave completa (RF-07)', () {
    test('reconhece os cinco tipos', () {
      expect(ChavePix.tipo('529.982.247-25'), TipoChavePix.cpf);
      expect(ChavePix.tipo('52998224725'), TipoChavePix.cpf);
      expect(ChavePix.tipo('11.222.333/0001-81'), TipoChavePix.cnpj);
      expect(ChavePix.tipo('(11) 98765-4321'), TipoChavePix.celular);
      expect(ChavePix.tipo('+55 11 98765-4321'), TipoChavePix.celular);
      expect(ChavePix.tipo('11987654321'), TipoChavePix.celular);
      expect(ChavePix.tipo(' lucia@igreja.org '), TipoChavePix.email);
      expect(
        ChavePix.tipo('123e4567-e89b-12d3-a456-426614174000'),
        TipoChavePix.aleatoria,
      );
    });

    test('recusa o que não é chave', () {
      expect(ChavePix.tipo(''), isNull);
      expect(ChavePix.tipo('529.982.247-26'), isNull);
      expect(ChavePix.tipo('111.111.111-11'), isNull);
      expect(ChavePix.tipo('11.222.333/0001-82'), isNull);
      expect(ChavePix.tipo('(11) 3456-7890'), isNull);
      expect(ChavePix.tipo('lucia@'), isNull);
      expect(ChavePix.tipo('pix da Lúcia'), isNull);
      expect(ChavePix.tipo('12345'), isNull);
      // 0 de longa distância sem "(": a máscara mostra CNPJ, então não é chave.
      expect(ChavePix.tipo('011987654321'), isNull);
    });

    test('chave aleatória só com dígitos e hífens', () {
      expect(
        ChavePix.tipo('12345678-1234-1234-1234-123456789012'),
        TipoChavePix.aleatoria,
      );
    });

    test('celular com "(" não vira CPF', () {
      expect(ChavePix.tipo('(12) 34567-8909'), isNull);
      expect(ChavePix.tipo('123.456.789-09'), TipoChavePix.cpf);
    });
  });

  group('máscara enquanto digita', () {
    test('até 11 dígitos, CPF', () {
      expect(ChavePix.formatar('5'), '5');
      expect(ChavePix.formatar('5299'), '529.9');
      expect(ChavePix.formatar('5299822'), '529.982.2');
      expect(ChavePix.formatar('52998224725'), '529.982.247-25');
    });

    test('11 dígitos que não fecham CPF e formam celular viram celular', () {
      expect(ChavePix.formatar('11987654321'), '(11) 98765-4321');
      expect(ChavePix.formatar('119.876.543-21'), '(11) 98765-4321');
    });

    test('de 12 a 14 dígitos, CNPJ; mais que isso é cortado', () {
      expect(ChavePix.formatar('112223330'), '112.223.330');
      expect(ChavePix.formatar('112223330001'), '11.222.333/0001');
      expect(ChavePix.formatar('11222333000181'), '11.222.333/0001-81');
      expect(ChavePix.formatar('112223330001819'), '11.222.333/0001-81');
    });

    test('"(" ou "+" no começo seguem como celular', () {
      expect(ChavePix.formatar('('), '(');
      expect(ChavePix.formatar('+'), '+');
      expect(ChavePix.formatar('(1'), '(1');
      expect(ChavePix.formatar('(11) 9876'), '(11) 9876');
      expect(ChavePix.formatar('(11) 98765432'), '(11) 9876-5432');
      expect(ChavePix.formatar('(11) 987654321'), '(11) 98765-4321');
      expect(ChavePix.formatar('+5511987654321'), '(11) 98765-4321');
    });

    test('e-mail e chave aleatória ficam como foram digitados', () {
      expect(ChavePix.formatar('lucia@igreja.org '), 'lucia@igreja.org');
      expect(ChavePix.formatar('123e4567-e89b'), '123e4567-e89b');
      expect(ChavePix.formatar(''), '');
      expect(ChavePix.formatar('-.'), '');
    });
  });

  test('normalizar grava a chave no formato do seu tipo', () {
    expect(ChavePix.normalizar('52998224725'), '529.982.247-25');
    expect(ChavePix.normalizar('529982247-25'), '529.982.247-25');
    expect(ChavePix.normalizar('11222333000181'), '11.222.333/0001-81');
    expect(ChavePix.normalizar('+55 11 98765-4321'), '(11) 98765-4321');
    expect(ChavePix.normalizar(' lucia@igreja.org '), 'lucia@igreja.org');
    expect(ChavePix.normalizar('pix da Lúcia '), 'pix da Lúcia');
  });
}
