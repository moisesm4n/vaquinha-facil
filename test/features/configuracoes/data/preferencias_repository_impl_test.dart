import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:vaquinha_facil/features/configuracoes/data/repositories/preferencias_repository_impl.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('padrões quando nada foi salvo', () async {
    final p = await PreferenciasRepositoryImpl(SharedPreferencesAsync())
        .obter();
    expect(p.tamanhoTexto, TamanhoTexto.normal);
    expect(p.onboardingVisto, isFalse);
  });

  test('salva e lê tamanho de texto e onboarding', () async {
    final repo = PreferenciasRepositoryImpl(SharedPreferencesAsync());
    await repo.salvarTamanhoTexto(TamanhoTexto.muitoGrande);
    await repo.salvarOnboardingVisto(visto: true);
    final p = await repo.obter();
    expect(p.tamanhoTexto, TamanhoTexto.muitoGrande);
    expect(p.onboardingVisto, isTrue);
  });

  test('valor desconhecido volta ao padrão', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString('tamanho_texto', 'gigante');
    final p = await PreferenciasRepositoryImpl(prefs).obter();
    expect(p.tamanhoTexto, TamanhoTexto.normal);
  });
}
