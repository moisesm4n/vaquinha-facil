import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/historico_participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/obter_historico_participante.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Estado do Histórico do participante.
final class HistoricoState extends Equatable {
  /// Cria o estado.
  const new({this.carga = Carga.carregando, this.historico});

  /// Situação da carga.
  final Carga carga;

  /// Períodos da pessoa.
  final HistoricoParticipante? historico;

  @override
  List<Object?> get props => [carga, historico];
}

/// Histórico do participante, período a período (RF-27).
class HistoricoCubit extends Cubit<HistoricoState> {
  /// Cria o cubit do [participanteId].
  new(this._obter, this._cobrar, this._desfazer, {required this.participanteId})
    : super(const HistoricoState());

  final ObterHistoricoParticipante _obter;
  final CobrarParticipante _cobrar;
  final DesfazerPagamento _desfazer;

  /// Pessoa exibida.
  final String participanteId;

  /// Lê de novo; chamado ao abrir, ao voltar da edição e ao voltar ao app.
  Future<void> carregar() async {
    final r = await _obter(participanteId);
    if (isClosed) return;
    emit(switch (r) {
      Sucesso(:final valor) => HistoricoState(
        carga: Carga.pronto,
        historico: valor,
      ),
      Falha(failure: NaoEncontrado()) => const HistoricoState(
        carga: Carga.naoEncontrado,
      ),
      Falha() => HistoricoState(carga: Carga.erro, historico: state.historico),
    });
  }

  /// Abre a cobrança da semana atual da pessoa (RF-32).
  Future<Result<CanalCobranca>> cobrar() => _cobrar(participanteId);

  /// "Desfazer" da snackbar; relê o histórico depois (RF-24).
  Future<Result<void>> desfazer(String pagamentoId) async {
    final r = await _desfazer(pagamentoId);
    await carregar();
    return r;
  }
}
