import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/cobrar_participante.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/gerar_mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/cobranca/domain/usecases/montar_fila_cobranca.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Situação de cada pessoa da sequência (SDD 7.4).
enum SituacaoCobranca {
  /// Ainda não chegou a vez, ou é a vez e nada foi aberto.
  aguardando,

  /// A cobrança foi aberta pelo menos uma vez.
  aberta,

  /// A pessoa foi pulada.
  pulada,
}

/// Pessoa da sequência, com a prévia da mensagem.
final class ItemCobranca extends Equatable {
  /// Cria o item.
  const new(
    this.participante,
    this.mensagem, {
    this.situacao = SituacaoCobranca.aguardando,
  });

  /// Quem é cobrado.
  final Participante participante;

  /// Mensagem que vai ser aberta.
  final String mensagem;

  /// Como ficou.
  final SituacaoCobranca situacao;

  /// Cópia com outra situação.
  ItemCobranca com(SituacaoCobranca nova) =>
      ItemCobranca(participante, mensagem, situacao: nova);

  @override
  List<Object?> get props => [participante, mensagem, situacao];
}

/// Estado da cobrança em sequência (SDD 7.2).
final class CobrarTodosState extends Equatable {
  /// Cria o estado.
  const new({
    this.carga = Carga.carregando,
    this.itens = const [],
    this.atual = 0,
    this.abrindo = false,
  });

  /// Situação da carga.
  final Carga carga;

  /// Fila congelada no início; não muda se alguém pagar no meio.
  final List<ItemCobranca> itens;

  /// Posição da pessoa da vez; igual ao tamanho da fila no fim.
  final int atual;

  /// Abrindo o WhatsApp agora; evita toque duplo.
  final bool abrindo;

  /// Pessoa da vez, ou `null` no fim.
  ItemCobranca? get daVez => atual < itens.length ? itens[atual] : null;

  /// Próxima pessoa depois da da vez.
  ItemCobranca? get seguinte =>
      atual + 1 < itens.length ? itens[atual + 1] : null;

  /// Todos já passaram.
  bool get terminou => carga == Carga.pronto && atual >= itens.length;

  /// Quantas cobranças foram abertas.
  int get abertas =>
      itens.where((i) => i.situacao == SituacaoCobranca.aberta).length;

  /// Quem já passou, na ordem da fila.
  List<ItemCobranca> get passaram => itens.take(atual).toList();

  /// Cópia com campos trocados.
  CobrarTodosState copyWith({
    Carga? carga,
    List<ItemCobranca>? itens,
    int? atual,
    bool? abrindo,
  }) => CobrarTodosState(
    carga: carga ?? this.carga,
    itens: itens ?? this.itens,
    atual: atual ?? this.atual,
    abrindo: abrindo ?? this.abrindo,
  );

  @override
  List<Object?> get props => [carga, itens, atual, abrindo];
}

/// Abre a cobrança de cada pendente, um de cada vez (RF-33, Design 5.8).
class CobrarTodosCubit extends Cubit<CobrarTodosState> {
  /// Cria o cubit da [vaquinhaId] no período [numero].
  new(
    this._fila,
    this._mensagem,
    this._cobrar, {
    required this.vaquinhaId,
    this.numero,
  }) : super(const CobrarTodosState());

  final MontarFilaCobranca _fila;
  final GerarMensagemCobranca _mensagem;
  final CobrarParticipante _cobrar;

  /// Vaquinha cobrada.
  final String vaquinhaId;

  /// Período cobrado; nulo = atual.
  final int? numero;

  /// Congela a fila e prepara a prévia de cada mensagem.
  Future<void> carregar() async {
    emit(const CobrarTodosState());
    final fila = await _fila(vaquinhaId, numero: numero);
    final itens = <ItemCobranca>[];
    if (fila case Sucesso(valor: final pessoas)) {
      for (final p in pessoas) {
        final m = await _mensagem(p.id, numero: numero);
        if (m case Sucesso(:final valor)) {
          itens.add(ItemCobranca(p, valor.texto));
        } else {
          return _falhou(Carga.erro);
        }
      }
    }
    if (isClosed) return;
    switch (fila) {
      case Sucesso():
        emit(CobrarTodosState(carga: Carga.pronto, itens: itens));
      case Falha(failure: NaoEncontrado()):
        _falhou(Carga.naoEncontrado);
      case Falha():
        _falhou(Carga.erro);
    }
  }

  void _falhou(Carga carga) {
    if (!isClosed) emit(CobrarTodosState(carga: carga));
  }

  /// Abre a cobrança da pessoa da vez; pode repetir ("Abrir de novo").
  Future<Result<CanalCobranca>?> abrir() async {
    final item = state.daVez;
    if (item == null || state.abrindo) return null;
    // Guarda a posição antes de esperar: a fila não pode andar no meio.
    final posicao = state.atual;
    emit(state.copyWith(abrindo: true));
    final r = await _cobrar(item.participante.id, numero: numero);
    if (isClosed) return r;
    final itens = [...state.itens];
    if (r is Sucesso) itens[posicao] = item.com(SituacaoCobranca.aberta);
    emit(state.copyWith(itens: itens, abrindo: false));
    return r;
  }

  /// Passa para a próxima pessoa ("Próximo: {nome}").
  void proximo() {
    if (state.daVez == null || state.abrindo) return;
    emit(state.copyWith(atual: state.atual + 1));
  }

  /// Pula a pessoa da vez sem abrir nada.
  void pular() {
    final item = state.daVez;
    if (item == null || state.abrindo) return;
    final itens = [...state.itens];
    itens[state.atual] = item.com(SituacaoCobranca.pulada);
    emit(state.copyWith(itens: itens, atual: state.atual + 1));
  }
}
