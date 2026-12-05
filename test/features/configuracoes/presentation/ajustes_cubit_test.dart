import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/backup.dart';
import 'package:vaquinha_facil/features/configuracoes/presentation/cubit/ajustes_cubit.dart';

import '../../../helpers/fakes.dart';

void main() {
  late BackupRepositoryFalso repo;
  late ArquivoGatewayFalso arquivos;
  late AjustesCubit cubit;

  setUp(() {
    repo = BackupRepositoryFalso();
    arquivos = ArquivoGatewayFalso(
      aberto: (nome: 'b.json', conteudo: BackupRepositoryFalso.valida),
    );
    cubit = AjustesCubit(
      ExportarBackup(repo, arquivos, relogio()),
      EscolherBackup(repo, arquivos),
      RestaurarBackup(repo),
    );
  });
  tearDown(() => cubit.close());

  test('exportar trava os botões e devolve o nome', () async {
    final estados = <OperacaoCopia>[];
    final ouvindo = cubit.stream.listen(estados.add);
    final r = await cubit.exportar();
    expect(r?.valorOuNulo, 'vaquinha-facil-backup-2026-12-02.json');
    await Future<void>.delayed(Duration.zero);
    expect(estados, [OperacaoCopia.exportando, OperacaoCopia.nenhuma]);
    await ouvindo.cancel();
  });

  test('com outra operação rodando, o toque é ignorado', () async {
    final exportando = cubit.exportar();
    expect(await cubit.escolher(), isNull);
    expect(await cubit.exportar(), isNull);
    await exportando;
    expect(cubit.state, OperacaoCopia.nenhuma);
  });

  test('escolher e restaurar a cópia válida', () async {
    final copia = (await cubit.escolher())!.valorOuNulo!;
    expect(copia.resumo.vaquinhas, 2);
    final r = await cubit.restaurar(copia);
    expect(r?.falhaOuNula, isNull);
    expect(repo.restaurados, [BackupRepositoryFalso.valida]);
  });

  test('a trava sai mesmo quando a operação falha', () async {
    arquivos.aberto = (nome: 'x.json', conteudo: '{}');
    expect((await cubit.escolher())!.falhaOuNula, isA<BackupInvalido>());
    expect(cubit.state, OperacaoCopia.nenhuma);
  });
}
