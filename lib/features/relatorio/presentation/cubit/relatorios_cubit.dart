import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha_resumo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/observar_vaquinhas.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Estado da tela Relatórios.
final class RelatoriosState extends Equatable {
  /// Cria o estado.
  const new({
    this.carga = Carga.carregando,
    this.ativas = const [],
    this.encerradas = const [],
  });

  /// Situação da carga.
  final Carga carga;

  /// Vaquinhas ativas, na ordem do Início.
  final List<VaquinhaResumo> ativas;

  /// Vaquinhas encerradas; o relatório delas continua consultável (RN-14).
  final List<VaquinhaResumo> encerradas;

  /// Não há nenhuma vaquinha.
  bool get vazio => ativas.isEmpty && encerradas.isEmpty;

  @override
  List<Object?> get props => [carga, ativas, encerradas];
}

/// Vaquinhas para escolher o relatório geral (RF-38).
class RelatoriosCubit extends Cubit<RelatoriosState> {
  /// Cria o cubit.
  new(this._observar) : super(const RelatoriosState());

  final ObservarVaquinhas _observar;
  StreamSubscription<Result<ListaDeVaquinhas>>? _assinatura;

  /// Começa a observar; de novo ao tocar em "Tentar de novo".
  void iniciar() {
    unawaited(_assinatura?.cancel());
    _assinatura = _observar().listen((r) {
      emit(switch (r) {
        Sucesso(:final valor) => RelatoriosState(
          carga: Carga.pronto,
          ativas: valor.ativas,
          encerradas: valor.encerradas,
        ),
        Falha() => RelatoriosState(
          carga: Carga.erro,
          ativas: state.ativas,
          encerradas: state.encerradas,
        ),
      });
    });
  }

  @override
  Future<void> close() async {
    await _assinatura?.cancel();
    return await super.close();
  }
}
