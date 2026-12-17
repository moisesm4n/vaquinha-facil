import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/observar_contribuicoes.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Estado da lista de contribuições.
final class ContribuicoesState extends Equatable {
  /// Cria o estado.
  const new({this.carga = Carga.carregando, this.contribuicoes});

  /// Situação da carga.
  final Carga carga;

  /// Pagamentos e saldo; nulo quando a vaquinha não tem valor.
  final Contribuicoes? contribuicoes;

  @override
  List<Object?> get props => [carga, contribuicoes];
}

/// Contribuições do participante em Editar participante (RF-25, RN-21).
class ContribuicoesCubit extends Cubit<ContribuicoesState> {
  /// Cria o cubit e começa a observar.
  new(
    this._observar,
    this._desfazer, {
    required this.vaquinhaId,
    required this.participanteId,
  }) : super(const ContribuicoesState()) {
    _sub = _observar(vaquinhaId, participanteId).listen(_emitir);
  }

  final ObservarContribuicoes _observar;
  final DesfazerPagamento _desfazer;
  late final StreamSubscription<Result<Contribuicoes?>> _sub;

  /// Vaquinha da pessoa.
  final String vaquinhaId;

  /// Pessoa exibida.
  final String participanteId;

  void _emitir(Result<Contribuicoes?> r) => emit(switch (r) {
    Sucesso(:final valor) => ContribuicoesState(
      carga: Carga.pronto,
      contribuicoes: valor,
    ),
    Falha(failure: NaoEncontrado()) => const ContribuicoesState(
      carga: Carga.naoEncontrado,
    ),
    Falha() => ContribuicoesState(
      carga: Carga.erro,
      contribuicoes: state.contribuicoes,
    ),
  });

  /// "Desfazer" da snackbar de um pagamento novo (RF-24).
  Future<Result<void>> desfazer(String pagamentoId) => _desfazer(pagamentoId);

  @override
  Future<void> close() async {
    await _sub.cancel();
    await super.close();
  }
}
