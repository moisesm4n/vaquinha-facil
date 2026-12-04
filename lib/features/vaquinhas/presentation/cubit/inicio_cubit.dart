import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Estado do Início (SDD 7.2).
final class InicioState extends Equatable {
  /// Cria o estado.
  const new({
    this.carga = Carga.carregando,
    this.ativas = const [],
    this.encerradas = const [],
    this.mostrarEncerradas = false,
  });

  /// Situação da carga.
  final Carga carga;

  /// Vaquinhas ativas, da usada por último à menos.
  final List<VaquinhaResumo> ativas;

  /// Vaquinhas encerradas.
  final List<VaquinhaResumo> encerradas;

  /// A seção de encerradas está aberta.
  final bool mostrarEncerradas;

  /// Não há nenhuma vaquinha.
  bool get vazio => ativas.isEmpty && encerradas.isEmpty;

  /// Cópia com campos trocados.
  InicioState copyWith({
    Carga? carga,
    List<VaquinhaResumo>? ativas,
    List<VaquinhaResumo>? encerradas,
    bool? mostrarEncerradas,
  }) => InicioState(
    carga: carga ?? this.carga,
    ativas: ativas ?? this.ativas,
    encerradas: encerradas ?? this.encerradas,
    mostrarEncerradas: mostrarEncerradas ?? this.mostrarEncerradas,
  );

  @override
  List<Object?> get props => [carga, ativas, encerradas, mostrarEncerradas];
}

/// Lista de vaquinhas do Início (RF-05, RF-11).
class InicioCubit extends Cubit<InicioState> {
  /// Cria o cubit.
  new(this._observar) : super(const InicioState());

  final ObservarVaquinhas _observar;
  StreamSubscription<Result<ListaDeVaquinhas>>? _assinatura;

  /// Começa a observar o banco; de novo ao voltar para o app.
  void iniciar() {
    unawaited(_assinatura?.cancel());
    _assinatura = _observar().listen((resultado) {
      switch (resultado) {
        case Sucesso(:final valor):
          emit(
            state.copyWith(
              carga: Carga.pronto,
              ativas: valor.ativas,
              encerradas: valor.encerradas,
            ),
          );
        case Falha():
          emit(state.copyWith(carga: Carga.erro));
      }
    });
  }

  /// Abre ou fecha a seção de encerradas.
  void alternarEncerradas() =>
      emit(state.copyWith(mostrarEncerradas: !state.mostrarEncerradas));

  @override
  Future<void> close() async {
    await _assinatura?.cancel();
    return await super.close();
  }
}
