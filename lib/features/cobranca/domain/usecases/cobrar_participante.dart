import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';

/// Abre a cobrança de um participante no WhatsApp (RF-32).
final class CobrarParticipante {
  /// Cria o caso de uso.
  const new(this._gerarMensagem, this._gateway);

  final GerarMensagemCobranca _gerarMensagem;
  final CobrancaGateway _gateway;

  /// Envia a mensagem do período [numero] e diz por qual canal saiu.
  Future<Result<CanalCobranca>> call(String participanteId, {int? numero}) {
    return protegido(() async {
      final mensagem = await _gerarMensagem(participanteId, numero: numero);
      switch (mensagem) {
        case Falha(:final failure):
          return Falha(failure);
        case Sucesso(valor: (:final participante, :final texto)):
          return Sucesso(await _gateway.enviar(participante.telefone, texto));
      }
    });
  }
}
