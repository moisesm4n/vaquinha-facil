import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/entities/mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/modelo_mensagem.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Estado do editor da mensagem de cobrança (SDD 7.2).
final class MensagemCobrancaState extends Equatable {
  /// Cria o estado.
  const new({
    this.carga = Carga.carregando,
    this.dados,
    this.texto = '',
    this.alterado = false,
    this.salvando = false,
  });

  /// Situação da carga.
  final Carga carga;

  /// Vaquinha, modelo salvo e dados da prévia.
  final ModeloParaEdicao? dados;

  /// Texto do campo.
  final String texto;

  /// Houve mudança desde a carga; sair pede confirmação.
  final bool alterado;

  /// Gravando agora.
  final bool salvando;

  /// Modelo padrão do tipo da vaquinha (RN-16).
  String? get padrao => switch (dados?.vaquinha.semanal) {
    null => null,
    true => MensagemCobranca.padraoSemanal,
    false => MensagemCobranca.padraoUnico,
  };

  /// Cópia com campos trocados.
  MensagemCobrancaState copyWith({
    String? texto,
    bool? alterado,
    bool? salvando,
  }) => MensagemCobrancaState(
    carga: carga,
    dados: dados,
    texto: texto ?? this.texto,
    alterado: alterado ?? this.alterado,
    salvando: salvando ?? this.salvando,
  );

  @override
  List<Object?> get props => [carga, dados, texto, alterado, salvando];
}

/// Edita o modelo da mensagem de cobrança da vaquinha (RF-34, Design 5.9).
class MensagemCobrancaCubit extends Cubit<MensagemCobrancaState> {
  /// Cria o cubit da [vaquinhaId].
  new(this._obter, this._salvar, {required this.vaquinhaId})
    : super(const MensagemCobrancaState());

  final ObterModeloMensagem _obter;
  final SalvarModeloMensagem _salvar;

  /// Vaquinha editada.
  final String vaquinhaId;

  /// Lê o modelo em uso.
  Future<void> carregar() async {
    emit(const MensagemCobrancaState());
    final r = await _obter(vaquinhaId);
    if (isClosed) return;
    emit(switch (r) {
      Sucesso(:final valor) => MensagemCobrancaState(
        carga: Carga.pronto,
        dados: valor,
        texto: valor.modelo,
      ),
      Falha(failure: NaoEncontrado()) => const MensagemCobrancaState(
        carga: Carga.naoEncontrado,
      ),
      Falha() => const MensagemCobrancaState(carga: Carga.erro),
    });
  }

  /// Troca o texto.
  void texto(String texto) {
    if (texto == state.texto) return;
    emit(state.copyWith(texto: texto, alterado: true));
  }

  /// Grava o texto; devolve a falha, ou `null` se deu certo.
  Future<Failure?> salvar() async {
    if (state.salvando || state.dados == null) return null;
    emit(state.copyWith(salvando: true));
    final r = await _salvar(vaquinhaId, state.texto);
    if (isClosed) return null;
    switch (r) {
      case Sucesso():
        emit(state.copyWith(salvando: false, alterado: false));
        return null;
      case Falha(:final failure):
        emit(state.copyWith(salvando: false));
        return failure;
    }
  }
}
