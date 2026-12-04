import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/preferencias_repository.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/preferencias.dart';

final class _PreferenciasFalsas implements PreferenciasRepository {
  TamanhoTexto tamanho = TamanhoTexto.normal;
  bool visto = false;
  int gravacoes = 0;

  @override
  Future<Preferencias> obter() async =>
      (tamanhoTexto: tamanho, onboardingVisto: visto);

  @override
  Future<void> salvarTamanhoTexto(TamanhoTexto t) async {
    tamanho = t;
    gravacoes++;
  }

  @override
  Future<void> salvarOnboardingVisto({required bool visto}) async {
    this.visto = visto;
    gravacoes++;
  }
}

void main() {
  test('salva só o que foi informado e lê de volta', () async {
    final repo = _PreferenciasFalsas();
    await SalvarPreferencias(repo)(tamanhoTexto: TamanhoTexto.grande);
    expect(repo.gravacoes, 1);
    await SalvarPreferencias(repo)(onboardingVisto: true);
    await SalvarPreferencias(repo)();
    expect(repo.gravacoes, 2);
    final p = (await ObterPreferencias(repo)()).valorOuNulo!;
    expect(p.tamanhoTexto, TamanhoTexto.grande);
    expect(p.onboardingVisto, isTrue);
  });
}
