import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:vaquinha_facil/features/participantes/domain/gateways/contatos_gateway.dart';

/// Diz se a permissão de leitura já foi dada.
typedef TemPermissao = Future<bool> Function();

/// Pede a permissão de leitura; `true` se foi dada.
typedef PedirPermissao = Future<bool> Function();

/// Abre o seletor de contatos do Android.
typedef AbrirSeletor = Future<ContatoDaAgenda?> Function();

Future<bool> _temPadrao() =>
    FlutterContacts.permissions.has(PermissionType.read);

Future<bool> _pedirPadrao() async {
  final status = await FlutterContacts.permissions.request(PermissionType.read);
  return status == PermissionStatus.granted ||
      status == PermissionStatus.limited;
}

Future<ContatoDaAgenda?> _abrirPadrao() async {
  final c = await FlutterContacts.native.showPicker(
    properties: {ContactProperty.name, ContactProperty.phone},
  );
  if (c == null) return null;
  return (
    nome: c.displayName ?? '',
    telefones: [
      for (final t in c.phones)
        (numero: t.number, celular: t.label.label == PhoneLabel.mobile),
    ],
  );
}

/// Agenda pelo `flutter_contacts` (SDD 8, RF-15).
///
/// Pede `READ_CONTACTS` só ao escolher, depois da explicação da tela.
final class ContatosGatewayImpl implements ContatosGateway {
  /// Cria o gateway; os parâmetros trocam a plataforma nos testes.
  const new({
    this._tem = _temPadrao,
    this._pedir = _pedirPadrao,
    this._abrir = _abrirPadrao,
  });

  final TemPermissao _tem;
  final PedirPermissao _pedir;
  final AbrirSeletor _abrir;

  @override
  Future<bool> temAcesso() => _tem();

  @override
  Future<ContatoDaAgenda?> escolher() async {
    if (!await _pedir()) throw const AcessoContatosNegado();
    return await _abrir();
  }
}
