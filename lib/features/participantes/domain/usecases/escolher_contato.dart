import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/participantes/domain/gateways/contatos_gateway.dart';

/// Nome e telefone prontos para o formulário.
///
/// O telefone vem formatado quando é válido; senão, como está na agenda,
/// para a pessoa corrigir. Nulo se o contato não tem telefone.
typedef ContatoParaFormulario = ({String nome, String? telefone});

/// Traz nome e telefone de um contato da agenda (RF-15, RNF-22).
final class EscolherContato {
  /// Cria o caso de uso.
  const new(this._gateway);

  final ContatosGateway _gateway;

  /// Falso se a explicação deve aparecer antes do pedido do Android.
  Future<bool> temAcesso() async {
    try {
      return await _gateway.temAcesso();
    } on Object {
      return false;
    }
  }

  /// Abre a agenda; `Sucesso(null)` quando a pessoa desiste.
  Future<Result<ContatoParaFormulario?>> call() {
    return protegido(() async {
      final ContatoDaAgenda? contato;
      try {
        contato = await _gateway.escolher();
      } on AcessoContatosNegado {
        return const Falha(ContatosNegado());
      }
      if (contato == null) return const Sucesso(null);
      final telefones = [
        ...contato.telefones.where((t) => t.celular),
        ...contato.telefones.where((t) => !t.celular),
      ];
      final validos = telefones
          .map((t) => PhoneNumber.tryParse(t.numero))
          .nonNulls;
      final telefone =
          validos.firstOrNull?.formatado ?? telefones.firstOrNull?.numero;
      return Sucesso((nome: contato.nome.trim(), telefone: telefone));
    });
  }
}
