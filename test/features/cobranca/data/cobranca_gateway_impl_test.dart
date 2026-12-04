import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/cobranca/data/gateways/cobranca_gateway_impl.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';

void main() {
  final telefone = PhoneNumber.tryParse('11987654321')!;
  const mensagem = 'Olá, Maria!\nValor: R\$ 10,00.';

  test('monta o wa.me com o número e a mensagem codificada', () {
    expect(
      CobrancaGatewayImpl.conversa(telefone, mensagem).toString(),
      'https://wa.me/5511987654321'
      '?text=Ol%C3%A1%2C%20Maria!%0AValor%3A%20R%24%2010%2C00.',
    );
  });

  group('enviar (SDD 8)', () {
    late List<Uri> consultados;
    late List<Uri> abertos;
    late List<String> compartilhados;

    CobrancaGatewayImpl gateway({bool temWhatsApp = true, bool abre = true}) {
      consultados = [];
      abertos = [];
      compartilhados = [];
      return CobrancaGatewayImpl(
        podeAbrir: (u) async {
          consultados.add(u);
          return temWhatsApp;
        },
        abrir: (u) async {
          abertos.add(u);
          return abre;
        },
        compartilhar: (t) async => compartilhados.add(t),
      );
    }

    test('com WhatsApp, abre a conversa', () async {
      final canal = await gateway().enviar(telefone, mensagem);
      expect(canal, CanalCobranca.whatsapp);
      expect(consultados, [CobrancaGatewayImpl.whatsapp]);
      expect(abertos.single.host, 'wa.me');
      expect(compartilhados, isEmpty);
    });

    test('sem WhatsApp, vai direto ao compartilhamento', () async {
      final canal = await gateway(temWhatsApp: false)
          .enviar(telefone, mensagem);
      expect(canal, CanalCobranca.compartilhamento);
      expect(abertos, isEmpty);
      expect(compartilhados, [mensagem]);
    });

    test('se o wa.me não abre, compartilha a mesma mensagem', () async {
      final canal = await gateway(abre: false).enviar(telefone, mensagem);
      expect(canal, CanalCobranca.compartilhamento);
      expect(compartilhados, [mensagem]);
    });
  });

  test('CompartilhamentoGatewayImpl repassa o texto', () async {
    final textos = <String>[];
    await CompartilhamentoGatewayImpl(compartilhar: (t) async => textos.add(t))
        .texto('Resumo');
    expect(textos, ['Resumo']);
  });
}
