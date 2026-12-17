import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/formulario_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/resultado_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/desfazer_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/editar_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/obter_pagamento_do_periodo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/usecases/registrar_pagamento.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Gravação que a folha tentou por último.
enum OperacaoFolha {
  /// Registrar ou salvar a alteração.
  salvar,

  /// Desfazer o pagamento.
  desfazer,
}

/// Estado da folha de pagamento (SDD 7.2).
final class PagamentoSheetState extends Equatable {
  /// Cria o estado.
  const new({
    this.carga = Carga.carregando,
    this.dados,
    this.data,
    this.valor = '',
    this.forma,
    this.observacao = '',
    this.erros = const [],
    this.salvando = false,
    this.falhou,
  });

  /// Código do valor que não é um valor em reais.
  static const valorInvalido = 'valorInvalido';

  /// Situação da carga.
  final Carga carga;

  /// Pessoa, período e o pagamento que já houver.
  final PagamentoDoPeriodo? dados;

  /// Dia escolhido; hoje por padrão (RF-21).
  final CalendarDate? data;

  /// Texto do campo "Valor pago".
  final String valor;

  /// Forma escolhida.
  final FormaPagamento? forma;

  /// Texto do campo "Observação".
  final String observacao;

  /// Erros por campo.
  final List<ErroCampo> erros;

  /// Gravando agora; evita toque duplo.
  final bool salvando;

  /// Gravação que falhou por último; a folha oferece repeti-la.
  final OperacaoFolha? falhou;

  /// A última gravação falhou; a folha mostra "Tentar de novo".
  bool get erroGravacao => falhou != null;

  /// Já há pagamento: a folha edita em vez de registrar (RN-08).
  bool get edicao => dados?.pagamento != null;

  /// Primeiro erro do [campo], se houver.
  ErroCampo? erroDe(String campo) =>
      erros.where((e) => e.campo == campo).firstOrNull;

  /// Cópia com campos trocados.
  PagamentoSheetState copyWith({
    Carga? carga,
    PagamentoDoPeriodo? dados,
    CalendarDate? data,
    String? valor,
    FormaPagamento? Function()? forma,
    String? observacao,
    List<ErroCampo>? erros,
    bool? salvando,
    OperacaoFolha? Function()? falhou,
  }) => PagamentoSheetState(
    carga: carga ?? this.carga,
    dados: dados ?? this.dados,
    data: data ?? this.data,
    valor: valor ?? this.valor,
    forma: forma == null ? this.forma : forma(),
    observacao: observacao ?? this.observacao,
    erros: erros ?? this.erros,
    salvando: salvando ?? this.salvando,
    falhou: falhou == null ? this.falhou : falhou(),
  );

  @override
  List<Object?> get props => [
    carga,
    dados,
    data,
    valor,
    forma,
    observacao,
    erros,
    salvando,
    falhou,
  ];
}

/// Registra, altera ou desfaz o pagamento de uma pessoa.
///
/// Folha do Design 5.5; RF-21 a RF-26, RN-08 e RN-21.
class PagamentoSheetCubit extends Cubit<PagamentoSheetState> {
  /// Cria o cubit do [participanteId], no período [numeroPeriodo] ou no
  /// pagamento [pagamentoId].
  new(
    this._obter,
    this._registrar,
    this._editar,
    this._desfazer, {
    required this.participanteId,
    this.numeroPeriodo,
    this.pagamentoId,
  }) : super(const PagamentoSheetState());

  final ObterPagamentoDoPeriodo _obter;
  final RegistrarPagamento _registrar;
  final EditarPagamento _editar;
  final DesfazerPagamento _desfazer;

  /// Quem pagou.
  final String participanteId;

  /// Período tocado (AD-02); com valor, só sugere o valor (RN-21).
  final int? numeroPeriodo;

  /// Pagamento a editar, aberto pela lista de contribuições.
  final String? pagamentoId;

  /// Lê os dados e preenche a folha com o que já houver.
  Future<void> carregar() async {
    final r = await _obter(
      participanteId,
      numero: numeroPeriodo,
      pagamentoId: pagamentoId,
    );
    if (isClosed) return;
    switch (r) {
      case Sucesso(:final valor):
        final g = valor.pagamento;
        final padrao = g == null ? valor.sugestao : g.valor;
        emit(
          PagamentoSheetState(
            carga: Carga.pronto,
            dados: valor,
            data: g?.dataPagamento ?? valor.hoje,
            valor: padrao?.semSimbolo ?? '',
            forma: g?.forma,
            observacao: g?.observacao ?? '',
          ),
        );
      case Falha(failure: NaoEncontrado()):
        emit(const PagamentoSheetState(carga: Carga.naoEncontrado));
      case Falha():
        emit(const PagamentoSheetState(carga: Carga.erro));
    }
  }

  /// Troca o dia; nunca depois de hoje (RN-11).
  void dia(CalendarDate data) {
    final hoje = state.dados?.hoje;
    if (hoje != null && data.isAfter(hoje)) return;
    emit(
      state.copyWith(data: data, erros: _sem(FormularioPagamento.campoData)),
    );
  }

  /// Troca o valor pago.
  void valor(String texto) => emit(
    state.copyWith(valor: texto, erros: _sem(FormularioPagamento.campoValor)),
  );

  /// Troca a forma de pagamento; nulo tira a escolha.
  void forma(FormaPagamento? forma) => emit(state.copyWith(forma: () => forma));

  /// Troca a observação.
  void observacao(String texto) => emit(
    state.copyWith(
      observacao: texto,
      erros: _sem(FormularioPagamento.campoObservacao),
    ),
  );

  List<ErroCampo> _sem(String campo) =>
      state.erros.where((e) => e.campo != campo).toList();

  /// Grava; devolve o resultado só quando a folha pode fechar.
  Future<ResultadoPagamento?> confirmar() async {
    final dados = state.dados;
    final data = state.data;
    if (dados == null || data == null || state.salvando) return null;

    final valorTexto = state.valor.trim();
    final valor = valorTexto.isEmpty ? null : Money.tryParse(valorTexto);
    if (valorTexto.isNotEmpty && valor == null) {
      emit(
        state.copyWith(
          erros: const [
            ErroCampo(
              FormularioPagamento.campoValor,
              PagamentoSheetState.valorInvalido,
            ),
          ],
        ),
      );
      return null;
    }
    final formulario = FormularioPagamento(
      dataPagamento: data,
      valor: valor,
      forma: state.forma,
      observacao: state.observacao,
    );

    emit(state.copyWith(salvando: true, erros: const [], falhou: () => null));
    final nome = dados.participante.nome;
    final existente = dados.pagamento;
    if (existente != null) {
      final r = await _editar(existente.id, formulario);
      return _tratar(r, OperacaoFolha.salvar, (_) => PagamentoAlterado(nome));
    }
    final r = await _registrar(participanteId, numeroPeriodo, formulario);
    if (r case Falha(failure: PagamentoJaExiste())) {
      // Outro toque gravou antes: a folha passa a editar (RN-08).
      await carregar();
      return null;
    }
    return _tratar(
      r,
      OperacaoFolha.salvar,
      (g) => PagamentoRegistrado(nome, g.id),
    );
  }

  /// Apaga o pagamento em edição, já confirmado pela pessoa (RF-24).
  Future<ResultadoPagamento?> desfazer() async {
    final dados = state.dados;
    final existente = dados?.pagamento;
    if (dados == null || existente == null || state.salvando) return null;
    emit(state.copyWith(salvando: true, falhou: () => null));
    final r = await _desfazer(existente.id);
    return _tratar(
      r,
      OperacaoFolha.desfazer,
      (_) => PagamentoDesfeito(dados.participante.nome),
    );
  }

  ResultadoPagamento? _tratar<T>(
    Result<T> r,
    OperacaoFolha operacao,
    ResultadoPagamento Function(T valor) fim,
  ) {
    if (isClosed) return null;
    switch (r) {
      case Sucesso(:final valor):
        emit(state.copyWith(salvando: false));
        return fim(valor);
      case Falha(failure: Validacao(:final erros)):
        emit(state.copyWith(salvando: false, erros: erros));
      case Falha():
        emit(state.copyWith(salvando: false, falhou: () => operacao));
    }
    return null;
  }
}
