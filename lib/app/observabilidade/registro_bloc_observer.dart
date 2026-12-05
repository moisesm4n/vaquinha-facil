import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Registra as transições dos cubits, só em debug (SDD 10.2).
///
/// Mostra só os tipos: o estado pode ter nomes e telefones (RNF-21).
final class RegistroBlocObserver extends BlocObserver {
  /// Cria o observer; o parâmetro troca a saída nos testes.
  const new({this._imprimir = _imprimirPadrao});

  final void Function(String texto) _imprimir;

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    _imprimir(
      '${bloc.runtimeType}: ${change.currentState.runtimeType} → '
      '${change.nextState.runtimeType}',
    );
  }
}

void _imprimirPadrao(String texto) => debugPrint(texto);
