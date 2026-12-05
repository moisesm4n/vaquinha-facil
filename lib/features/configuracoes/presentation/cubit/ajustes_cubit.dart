import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/usecases/backup.dart';

/// O que a cópia de segurança está fazendo agora (SDD 7.2).
enum OperacaoCopia {
  /// Nada; os botões ficam livres.
  nenhuma,

  /// Gerando e oferecendo o arquivo.
  exportando,

  /// Lendo ou gravando a cópia escolhida.
  restaurando,
}

/// Cópia de segurança em Ajustes (RF-35, Design 5.10).
///
/// O tamanho do texto fica no `PreferenciasCubit`, que vale para o app todo.
class AjustesCubit extends Cubit<OperacaoCopia> {
  /// Cria o cubit.
  new(this._exportar, this._escolher, this._restaurar)
    : super(OperacaoCopia.nenhuma);

  final ExportarBackup _exportar;
  final EscolherBackup _escolher;
  final RestaurarBackup _restaurar;

  /// Salva a cópia; devolve o nome do arquivo, ou nulo se não salvou.
  Future<Result<String?>?> exportar() =>
      _ocupado(OperacaoCopia.exportando, _exportar.call);

  /// Escolhe e confere o arquivo, sem gravar nada.
  Future<Result<CopiaEscolhida?>?> escolher() =>
      _ocupado(OperacaoCopia.restaurando, _escolher.call);

  /// Troca os dados pelos da [copia], já confirmada pela pessoa.
  Future<Result<void>?> restaurar(CopiaEscolhida copia) =>
      _ocupado(OperacaoCopia.restaurando, () => _restaurar(copia));

  /// Roda [acao] com os botões travados; `null` se já havia outra rodando.
  Future<T?> _ocupado<T>(OperacaoCopia op, Future<T> Function() acao) async {
    if (state != OperacaoCopia.nenhuma) return null;
    emit(op);
    try {
      return await acao();
    } finally {
      if (!isClosed) emit(OperacaoCopia.nenhuma);
    }
  }
}
