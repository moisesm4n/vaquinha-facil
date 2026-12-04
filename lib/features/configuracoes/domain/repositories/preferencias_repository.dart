import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';

/// Preferências guardadas no aparelho (RF-36, RF-37).
typedef Preferencias = ({TamanhoTexto tamanhoTexto, bool onboardingVisto});

/// Acesso às preferências (SDD 6.3).
abstract interface class PreferenciasRepository {
  /// Preferências atuais, com os valores padrão quando nunca foram salvas.
  Future<Preferencias> obter();

  /// Guarda o tamanho de texto.
  Future<void> salvarTamanhoTexto(TamanhoTexto tamanho);

  /// Guarda se a apresentação já foi vista.
  Future<void> salvarOnboardingVisto({required bool visto});
}
