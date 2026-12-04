import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';

/// Apaga um pagamento; serve ao "Desfazer" de 10 s e à remoção depois (RF-24).
final class DesfazerPagamento {
  /// Cria o caso de uso.
  const new(this._pagamentos);

  final PagamentoRepository _pagamentos;

  /// Apaga o pagamento [id].
  Future<Result<void>> call(String id) {
    return protegido(() async {
      if (await _pagamentos.porId(id) == null) {
        return const Falha(NaoEncontrado());
      }
      await _pagamentos.remover(id);
      return const Sucesso(null);
    });
  }
}
