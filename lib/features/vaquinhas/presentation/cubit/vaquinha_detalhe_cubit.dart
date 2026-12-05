import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/verificar_adicao_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/compartilhar_relatorio.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Estado do Detalhe da vaquinha (SDD 7.2).
final class VaquinhaDetalheState extends Equatable {
  /// Cria o estado.
  const new({this.carga = Carga.carregando, this.relatorio, this.numero});

  /// Situação da carga.
  final Carga carga;

  /// Relatório do período exibido.
  final RelatorioPeriodo? relatorio;

  /// Período pedido; nulo = atual (SDD 7.1).
  final int? numero;

  @override
  List<Object?> get props => [carga, relatorio, numero];
}

/// Relatório do período e navegação entre semanas (RF-12, RF-28 a RF-30).
class VaquinhaDetalheCubit extends Cubit<VaquinhaDetalheState> {
  /// Cria o cubit da [vaquinhaId] no período [numero].
  new(
    this._observar,
    this._verificarAdicao,
    this._reabrir,
    this._cobrar,
    this._desfazer,
    this._compartilhar, {
    required this.vaquinhaId,
    int? numero,
  }) : super(VaquinhaDetalheState(numero: numero));

  final ObservarRelatorioPeriodo _observar;
  final VerificarAdicaoParticipante _verificarAdicao;
  final ReabrirVaquinha _reabrir;
  final CobrarParticipante _cobrar;
  final DesfazerPagamento _desfazer;
  final CompartilharRelatorio _compartilhar;

  /// Vaquinha exibida.
  final String vaquinhaId;

  StreamSubscription<Result<RelatorioPeriodo>>? _assinatura;

  /// Começa a observar; de novo ao voltar para o app.
  void iniciar() {
    unawaited(_assinatura?.cancel());
    _assinatura = _observar(vaquinhaId, numero: state.numero).listen((r) {
      switch (r) {
        case Sucesso(:final valor):
          emit(
            VaquinhaDetalheState(
              carga: Carga.pronto,
              relatorio: valor,
              numero: state.numero,
            ),
          );
        case Falha(failure: NaoEncontrado()):
          emit(
            VaquinhaDetalheState(
              carga: Carga.naoEncontrado,
              numero: state.numero,
            ),
          );
        case Falha():
          emit(
            VaquinhaDetalheState(
              carga: Carga.erro,
              relatorio: state.relatorio,
              numero: state.numero,
            ),
          );
      }
    });
  }

  /// Mostra o período [numero]; nulo volta ao atual.
  void irPara(int? numero) {
    if (numero == state.numero) return;
    emit(
      VaquinhaDetalheState(
        carga: state.carga,
        relatorio: state.relatorio,
        numero: numero,
      ),
    );
    iniciar();
  }

  /// Confere se cabe mais uma pessoa antes de abrir o formulário (HU-03).
  Future<Result<Vaquinha>> verificarAdicao() => _verificarAdicao(vaquinhaId);

  /// Reabre a vaquinha com o novo fim escolhido (RN-14).
  Future<Result<Vaquinha>> reabrir([NovoFim novoFim = const ManterFim()]) =>
      _reabrir(vaquinhaId, novoFim: novoFim);

  /// Abre a cobrança do [participanteId] no período exibido (RF-32).
  Future<Result<CanalCobranca>> cobrar(String participanteId) {
    final numero = state.relatorio?.periodo.numero ?? state.numero;
    return _cobrar(participanteId, numero: numero);
  }

  /// Compartilha o resumo do período exibido como texto (RF-31).
  Future<Result<void>> compartilhar() => _compartilhar(
    vaquinhaId,
    numero: state.relatorio?.periodo.numero ?? state.numero,
  );

  /// "Desfazer" da snackbar, sem confirmação, nos 10 s (RF-24, RNF-08).
  Future<Result<void>> desfazer(String pagamentoId) => _desfazer(pagamentoId);

  @override
  Future<void> close() async {
    await _assinatura?.cancel();
    return await super.close();
  }
}
