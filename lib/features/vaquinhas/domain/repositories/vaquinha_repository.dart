import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Acesso às vaquinhas guardadas (SDD 6.3).
abstract interface class VaquinhaRepository {
  /// Todas as vaquinhas, atualizadas a cada mudança.
  Stream<List<Vaquinha>> watchTodas();

  /// Uma vaquinha, ou `null` se foi apagada.
  Stream<Vaquinha?> watchPorId(String id);

  /// Uma vaquinha, ou `null` se não existe.
  Future<Vaquinha?> porId(String id);

  /// Cria ou atualiza.
  Future<void> salvar(Vaquinha vaquinha);

  /// Apaga a vaquinha, os participantes e os pagamentos (RN-18).
  Future<void> excluir(String id);

  /// A vaquinha já tem algum pagamento (RN-05).
  Future<bool> temPagamentos(String id);

  /// Maior número de período com pagamento, ou `null` (RN-19).
  Future<int?> maiorPeriodoPago(String id);
}
