import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/observabilidade/registro_bloc_observer.dart';
import 'package:vaquinha_facil/app/observabilidade/tela_atual.dart';

final class _Cubit extends Cubit<String> {
  new() : super('Maria Souza');
}

void main() {
  test('BlocObserver mostra só os tipos, não o estado (RNF-21)', () {
    final saida = <String>[];
    RegistroBlocObserver(imprimir: saida.add).onChange(
      _Cubit(),
      const Change(currentState: 'Maria Souza', nextState: '11987654321'),
    );
    expect(saida.single, '_Cubit: String → String');
  });

  test('TelaAtualObserver acompanha a rota do topo', () {
    final o = TelaAtualObserver();
    Route<void> rota(String? nome) => PageRouteBuilder<void>(
      settings: RouteSettings(name: nome),
      pageBuilder: (_, _, _) => const SizedBox(),
    );
    final inicio = rota('inicio');
    final detalhe = rota('vaquinhaDetalhe');
    o.didPush(inicio, null);
    expect(o.nome, 'inicio');
    o.didPush(detalhe, inicio);
    expect(o.nome, 'vaquinhaDetalhe');
    o.didPop(detalhe, inicio);
    expect(o.nome, 'inicio');
    o
      ..didReplace(newRoute: rota('ajustes'), oldRoute: inicio)
      ..didPush(rota(null), null);
    expect(o.nome, 'ajustes');
    o.didRemove(rota('x'), detalhe);
    expect(o.nome, 'vaquinhaDetalhe');
  });
}
