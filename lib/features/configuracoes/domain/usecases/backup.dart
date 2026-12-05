import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/arquivo_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/backup_repository.dart';

/// Cópia escolhida e já validada, à espera da confirmação.
typedef CopiaEscolhida = ({String json, ResumoCopia resumo});

/// Salva a cópia de todos os dados num arquivo (RF-35).
final class ExportarBackup {
  /// Cria o caso de uso.
  const new(this._repositorio, this._arquivos, this._clock);

  final BackupRepository _repositorio;
  final ArquivoGateway _arquivos;
  final Clock _clock;

  /// Nome do arquivo do dia, `vaquinha-facil-backup-AAAA-MM-DD.json`.
  static String nomeDoArquivo(CalendarDate dia) =>
      'vaquinha-facil-backup-${dia.toIso()}.json';

  /// Gera e oferece o arquivo; devolve o nome, ou `null` se a pessoa
  /// fechou sem salvar.
  Future<Result<String?>> call() {
    return protegido(() async {
      final json = await _repositorio.exportarJson(_clock.now());
      final nome = nomeDoArquivo(CalendarDate.hoje(_clock));
      final salvo = await _arquivos.salvar(nome, json);
      return Sucesso(salvo ? nome : null);
    });
  }
}

/// Escolhe o arquivo e confere se é uma cópia, sem gravar nada (RF-35).
final class EscolherBackup {
  /// Cria o caso de uso.
  const new(this._repositorio, this._arquivos);

  final BackupRepository _repositorio;
  final ArquivoGateway _arquivos;

  /// A cópia lida, ou `Sucesso(null)` se a pessoa desistiu.
  Future<Result<CopiaEscolhida?>> call() {
    return protegido(() async {
      final arquivo = await _arquivos.abrir();
      if (arquivo == null) return const Sucesso(null);
      try {
        final resumo = _repositorio.ler(arquivo.conteudo);
        return Sucesso((json: arquivo.conteudo, resumo: resumo));
      } on CopiaInvalida {
        return const Falha(BackupInvalido());
      }
    });
  }
}

/// Troca todos os dados pelos da cópia, depois da confirmação (RF-35).
final class RestaurarBackup {
  /// Cria o caso de uso.
  const new(this._repositorio);

  final BackupRepository _repositorio;

  /// Restaura a cópia [copia] já escolhida.
  Future<Result<void>> call(CopiaEscolhida copia) {
    return protegido(() async {
      try {
        await _repositorio.restaurarJson(copia.json);
        return const Sucesso(null);
      } on CopiaInvalida {
        return const Falha(BackupInvalido());
      }
    });
  }
}
