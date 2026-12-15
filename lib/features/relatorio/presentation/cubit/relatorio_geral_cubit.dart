import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_geral.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_geral.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Estado do Relatório geral.
final class RelatorioGeralState extends Equatable {
  /// Cria o estado.
  const new({this.carga = Carga.carregando, this.relatorio});

  /// Situação da carga.
  final Carga carga;

  /// Totais da vaquinha e de cada pessoa.
  final RelatorioGeral? relatorio;

  @override
  List<Object?> get props => [carga, relatorio];
}

/// Total arrecadado e quanto cada pessoa pagou (RF-38).
class RelatorioGeralCubit extends Cubit<RelatorioGeralState> {
  /// Cria o cubit da [vaquinhaId].
  new(this._observar, {required this.vaquinhaId})
    : super(const RelatorioGeralState());

  final ObservarRelatorioGeral _observar;

  /// Vaquinha exibida.
  final String vaquinhaId;

  StreamSubscription<Result<RelatorioGeral>>? _assinatura;

  /// Começa a observar; de novo ao tocar em "Tentar de novo".
  void iniciar() {
    unawaited(_assinatura?.cancel());
    _assinatura = _observar(vaquinhaId).listen((r) {
      emit(switch (r) {
        Sucesso(:final valor) => RelatorioGeralState(
          carga: Carga.pronto,
          relatorio: valor,
        ),
        Falha(failure: NaoEncontrado()) => const RelatorioGeralState(
          carga: Carga.naoEncontrado,
        ),
        // Mantém o que já estava na tela, como no Detalhe.
        Falha() => RelatorioGeralState(
          carga: Carga.erro,
          relatorio: state.relatorio,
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
