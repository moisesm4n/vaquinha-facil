import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Vaquinha para o formulário de edição, e se ela já tem pagamentos.
typedef VaquinhaParaEdicao = ({Vaquinha vaquinha, bool temPagamentos});

/// Lê a vaquinha que vai ser editada (RF-08, RN-05).
final class ObterVaquinha {
  /// Cria o caso de uso.
  const new(this._repositorio);

  final VaquinhaRepository _repositorio;

  /// Vaquinha [id] e se já tem pagamentos.
  Future<Result<VaquinhaParaEdicao>> call(String id) {
    return protegido(() async {
      final vaquinha = await _repositorio.porId(id);
      if (vaquinha == null) return const Falha(NaoEncontrado());
      return Sucesso((
        vaquinha: vaquinha,
        temPagamentos: await _repositorio.temPagamentos(id),
      ));
    });
  }
}
