import 'package:vaquinha_facil/core/phone/phone_number.dart';

/// Por onde a mensagem de cobrança saiu.
enum CanalCobranca {
  /// Conversa do WhatsApp aberta com a mensagem.
  whatsapp,

  /// Sem WhatsApp: folha de compartilhamento do Android.
  compartilhamento,
}

/// Abre a cobrança fora do app (SDD 8, RF-32).
abstract interface class CobrancaGateway {
  /// Abre a conversa de [telefone] com a [mensagem] pronta.
  Future<CanalCobranca> enviar(PhoneNumber telefone, String mensagem);
}

/// Folha de compartilhamento do Android (RF-31).
abstract interface class CompartilhamentoGateway {
  /// Compartilha [texto] com o app que a pessoa escolher.
  Future<void> texto(String texto);
}
