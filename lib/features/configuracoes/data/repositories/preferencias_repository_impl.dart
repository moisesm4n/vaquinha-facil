import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/preferencias_repository.dart';

/// [PreferenciasRepository] sobre o `shared_preferences` (SDD 6.3).
final class PreferenciasRepositoryImpl implements PreferenciasRepository {
  /// Cria o repositório.
  const new(this._prefs);

  static const _chaveTamanho = 'tamanho_texto';
  static const _chaveOnboarding = 'onboarding_visto';

  final SharedPreferencesAsync _prefs;

  @override
  Future<Preferencias> obter() async {
    final nome = await _prefs.getString(_chaveTamanho);
    final tamanho = TamanhoTexto.values.where((t) => t.name == nome);
    return (
      tamanhoTexto: tamanho.isEmpty ? TamanhoTexto.normal : tamanho.first,
      onboardingVisto: await _prefs.getBool(_chaveOnboarding) ?? false,
    );
  }

  @override
  Future<void> salvarTamanhoTexto(TamanhoTexto tamanho) =>
      _prefs.setString(_chaveTamanho, tamanho.name);

  @override
  Future<void> salvarOnboardingVisto({required bool visto}) =>
      _prefs.setBool(_chaveOnboarding, visto);
}
