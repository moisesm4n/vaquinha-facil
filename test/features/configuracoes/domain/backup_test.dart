import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/backup.dart';

import '../../../helpers/fakes.dart';

void main() {
  late BackupRepositoryFalso repo;
  late ArquivoGatewayFalso arquivos;

  setUp(() {
    repo = BackupRepositoryFalso();
    arquivos = ArquivoGatewayFalso();
  });

  test('nome do arquivo com a data do dia', () {
    expect(
      ExportarBackup.nomeDoArquivo(CalendarDate(2026, 12, 5)),
      'vaquinha-facil-backup-2026-12-05.json',
    );
  });

  test('exportar oferece o arquivo e devolve o nome', () async {
    final exportar = ExportarBackup(repo, arquivos, relogio());
    final nome = (await exportar()).valorOuNulo;
    expect(nome, 'vaquinha-facil-backup-2026-12-02.json');
    expect(arquivos.salvos.single.conteudo, BackupRepositoryFalso.valida);

    arquivos.aceitarSalvar = false;
    final r = await exportar();
    expect(r.falhaOuNula, isNull);
    expect(r.valorOuNulo, isNull);
  });

  test('escolher: desistir, arquivo inválido e cópia válida', () async {
    final escolher = EscolherBackup(repo, arquivos);
    final nada = await escolher();
    expect((nada.valorOuNulo, nada.falhaOuNula), (null, null));

    arquivos.aberto = (nome: 'foto.json', conteudo: '{}');
    expect((await escolher()).falhaOuNula, isA<BackupInvalido>());

    arquivos.aberto = (nome: 'b.json', conteudo: BackupRepositoryFalso.valida);
    final copia = (await escolher()).valorOuNulo!;
    expect(copia.resumo.vaquinhas, 2);
    expect(repo.restaurados, isEmpty);
  });

  test('restaurar grava a cópia escolhida; inválida vira falha', () async {
    final restaurar = RestaurarBackup(repo);
    final resumo = repo.ler(BackupRepositoryFalso.valida);
    final ok = await restaurar((
      json: BackupRepositoryFalso.valida,
      resumo: resumo,
    ));
    expect(ok.falhaOuNula, isNull);
    expect(repo.restaurados, [BackupRepositoryFalso.valida]);

    final ruim = await restaurar((json: 'x', resumo: resumo));
    expect(ruim.falhaOuNula, isA<BackupInvalido>());
  });
}
