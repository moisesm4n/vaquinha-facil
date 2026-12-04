import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/preferencias_repository.dart';

/// Lê as preferências do aparelho (RF-36, RF-37).
final class ObterPreferencias {
  /// Cria o caso de uso.
  const new(this._repositorio);

  final PreferenciasRepository _repositorio;

  /// Preferências atuais.
  Future<Result<Preferencias>> call() =>
      protegido(() async => Sucesso(await _repositorio.obter()));
}

/// Guarda as preferências do aparelho (RF-36, RF-37).
final class SalvarPreferencias {
  /// Cria o caso de uso.
  const new(this._repositorio);

  final PreferenciasRepository _repositorio;

  /// Guarda só o que foi informado.
  Future<Result<void>> call({
    TamanhoTexto? tamanhoTexto,
    bool? onboardingVisto,
  }) {
    return protegido(() async {
      if (tamanhoTexto != null) {
        await _repositorio.salvarTamanhoTexto(tamanhoTexto);
      }
      if (onboardingVisto != null) {
        await _repositorio.salvarOnboardingVisto(visto: onboardingVisto);
      }
      return const Sucesso(null);
    });
  }
}
