import 'package:vaquinha_facil/features/vaquinhas/data/datasources/vaquinha_dao.dart';
import 'package:vaquinha_facil/features/vaquinhas/data/models/vaquinha_model.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// [VaquinhaRepository] sobre o Drift.
final class VaquinhaRepositoryImpl implements VaquinhaRepository {
  /// Cria o repositório.
  const new(this._dao);

  final VaquinhaDao _dao;

  @override
  Stream<List<Vaquinha>> watchTodas() => _dao.watchTodas().map(
    (linhas) => [for (final l in linhas) l.paraEntidade()],
  );

  @override
  Stream<Vaquinha?> watchPorId(String id) =>
      _dao.watchPorId(id).map((l) => l?.paraEntidade());

  @override
  Future<Vaquinha?> porId(String id) async =>
      (await _dao.porId(id))?.paraEntidade();

  @override
  Future<void> salvar(Vaquinha vaquinha) => _dao.salvar(vaquinha.paraLinha());

  @override
  Future<void> excluir(String id) => _dao.excluir(id);

  @override
  Future<bool> temPagamentos(String id) async =>
      await _dao.maiorPeriodoPago(id) != null;

  @override
  Future<int?> maiorPeriodoPago(String id) => _dao.maiorPeriodoPago(id);
}
