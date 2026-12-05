import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';

/// Diz se há app para abrir o endereço.
typedef PodeAbrir = Future<bool> Function(Uri endereco);

/// Abre o endereço fora do navegador; `false` se não conseguiu.
typedef AbrirFora = Future<bool> Function(Uri endereco);

/// Abre a folha de compartilhamento do Android com o texto.
typedef Compartilhar = Future<void> Function(String texto);

Future<bool> _abrirForaPadrao(Uri endereco) =>
    launchUrl(endereco, mode: LaunchMode.externalNonBrowserApplication);

Future<void> _compartilharPadrao(String texto) async {
  await SharePlus.instance.share(ShareParams(text: texto));
}

/// Cobrança por `wa.me` com volta para o compartilhamento (SDD 8, AD-06).
final class CobrancaGatewayImpl implements CobrancaGateway {
  /// Cria o gateway; os parâmetros trocam o acesso à plataforma nos testes.
  const new({
    this._podeAbrir = canLaunchUrl,
    this._abrir = _abrirForaPadrao,
    this._compartilhar = _compartilharPadrao,
  });

  /// Esquema que só o WhatsApp e o WhatsApp Business atendem.
  static final Uri whatsapp = Uri.parse('whatsapp://send');

  final PodeAbrir _podeAbrir;
  final AbrirFora _abrir;
  final Compartilhar _compartilhar;

  /// Endereço da conversa com a mensagem pronta.
  ///
  /// `encodeComponent` troca espaço por %20; o `Uri.https` usaria "+",
  /// que o WhatsApp pode mostrar como sinal de mais.
  static Uri conversa(PhoneNumber telefone, String mensagem) => Uri.parse(
    'https://wa.me/${telefone.paraWhatsApp}'
    '?text=${Uri.encodeComponent(mensagem)}',
  );

  @override
  Future<CanalCobranca> enviar(PhoneNumber telefone, String mensagem) async {
    // Sem esta checagem, nas APIs 26 a 29 o wa.me cairia no navegador.
    if (await _podeAbrir(whatsapp) &&
        await _abrir(conversa(telefone, mensagem))) {
      return CanalCobranca.whatsapp;
    }
    await _compartilhar(mensagem);
    return CanalCobranca.compartilhamento;
  }
}

/// Folha de compartilhamento do Android (RF-31).
final class CompartilhamentoGatewayImpl implements CompartilhamentoGateway {
  /// Cria o gateway; o parâmetro troca a plataforma nos testes.
  const new({this._compartilhar = _compartilharPadrao});

  final Compartilhar _compartilhar;

  @override
  Future<void> texto(String texto) => _compartilhar(texto);
}
