import 'package:material_ui/material_ui.dart';

/// Guarda o nome da rota aberta para o registro de erros (SDD 10.2).
///
/// Só o nome da rota, como `vaquinhaDetalhe`; nunca os ids nem os dados.
final class TelaAtualObserver extends NavigatorObserver {
  /// Nome da rota no topo, ou `null` antes da primeira.
  String? nome;

  void _atualizar(Route<dynamic>? rota) {
    if (rota?.settings.name case final n?) nome = n;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _atualizar(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _atualizar(previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _atualizar(newRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _atualizar(previousRoute);
}
