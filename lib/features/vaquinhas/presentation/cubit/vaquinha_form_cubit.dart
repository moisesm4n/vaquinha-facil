import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/historico_valores.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/criar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/editar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/encerrar_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/excluir_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/obter_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/reabrir_vaquinha.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Acontecimento que a tela trata uma vez (snackbar, voltar, diálogo).
sealed class EventoVaquinhaForm {
  const new();
}

/// Vaquinha gravada.
final class VaquinhaSalva extends EventoVaquinhaForm {
  /// Cria o evento.
  const new(this.vaquinha, {required this.nova});

  /// Vaquinha gravada.
  final Vaquinha vaquinha;

  /// Foi criada agora.
  final bool nova;
}

/// Vaquinha encerrada ou reaberta; o formulário continua aberto.
final class VaquinhaEncerramentoMudou extends EventoVaquinhaForm {
  /// Cria o evento.
  const new({required this.encerrada});

  /// Ficou encerrada.
  final bool encerrada;
}

/// Vaquinha apagada; a tela volta ao Início (HU-10).
final class VaquinhaApagada extends EventoVaquinhaForm {
  /// Cria o evento.
  const new();
}

/// O fim já passou: a tela pede nova data ou nenhuma para reabrir (RN-14).
final class ReabrirPedeNovoFim extends EventoVaquinhaForm {
  /// Cria o evento.
  const new();
}

/// Falha que não é de campo, como erro ao gravar.
final class FalhaVaquinhaForm extends EventoVaquinhaForm {
  /// Cria o evento.
  const new(this.failure);

  /// Falha devolvida.
  final Failure failure;
}

/// Estado do formulário de vaquinha (SDD 7.2).
final class VaquinhaFormState extends Equatable {
  /// Cria o estado.
  const new({
    required this.hoje,
    this.carga = Carga.pronto,
    this.original,
    this.titulo = '',
    this.semanal = true,
    this.recorrencia,
    this.diasPorSemana = 7,
    this.fim,
    this.limite = '',
    this.valor = '',
    this.modoValor = ModoValor.porPessoa,
    this.chavePix = '',
    this.temPagamentos = false,
    this.erros = const {},
    this.salvando = false,
    this.alterado = false,
    this.evento,
  });

  /// Campo do limite quando o texto não é número.
  static const naoNumero = 'naoNumero';

  /// Campo do valor quando o texto não é valor em reais.
  static const valorInvalido = 'valorInvalido';

  /// Dia de hoje, para padrões e limites do calendário.
  final CalendarDate hoje;

  /// Situação da carga (edição).
  final Carga carga;

  /// Vaquinha em edição; nula ao criar.
  final Vaquinha? original;

  /// Nome da vaquinha.
  final String titulo;

  /// "Toda semana" escolhido.
  final bool semanal;

  /// Primeira semana; nula usa hoje.
  final CalendarDate? recorrencia;

  /// Semana de 5 ou de 7 dias (RN-02).
  final int diasPorSemana;

  /// Data de fim.
  final CalendarDate? fim;

  /// Limite como digitado.
  final String limite;

  /// Valor como digitado.
  final String valor;

  /// "Por pessoa" ou "Total a dividir" (RF-06).
  final ModoValor modoValor;

  /// Chave Pix.
  final String chavePix;

  /// A vaquinha já tem pagamentos (RN-05, RN-20).
  final bool temPagamentos;

  /// Com pagamentos, a data de início não muda (RN-05).
  bool get recorrenciaBloqueada => temPagamentos;

  /// Erros por campo.
  final Map<String, ErroCampo> erros;

  /// Gravando.
  final bool salvando;

  /// A pessoa mexeu em algum campo.
  final bool alterado;

  /// Último acontecimento para a tela tratar.
  final EventoVaquinhaForm? evento;

  /// Semana em que o valor digitado passaria a valer, quando não vale desde
  /// a primeira: a vaquinha já tem pagamentos e outro valor (RN-20).
  Periodo? get inicioDoValorNovo {
    final v = original;
    final atual = v?.valorAtual;
    final digitado = Money.tryParse(valor.trim());
    if (v == null || atual == null || digitado == null) return null;
    if (atual.mesmoQue(modoValor, digitado)) return null;
    final n = v.inicioDoNovoValor(temPagamentos: temPagamentos, hoje: hoje);
    final ultimo = CalendarioVaquinha(v).ultimoNumero;
    if (n == 1 || (ultimo != null && n > ultimo)) return null;
    return CalendarioVaquinha(v).periodo(n);
  }

  /// Editando uma vaquinha existente.
  bool get edicao => original != null;

  /// Vaquinha encerrada (aviso no topo e "Reabrir").
  bool get encerrada => original?.encerradaEmDia(hoje) ?? false;

  /// Primeira semana efetiva: a escolhida ou hoje.
  CalendarDate get recorrenciaEfetiva => recorrencia ?? hoje;

  /// Cópia com campos trocados; [evento] sempre substitui.
  VaquinhaFormState copyWith({
    Carga? carga,
    Vaquinha? original,
    String? titulo,
    bool? semanal,
    CalendarDate? Function()? recorrencia,
    int? diasPorSemana,
    CalendarDate? Function()? fim,
    String? limite,
    String? valor,
    ModoValor? modoValor,
    String? chavePix,
    bool? temPagamentos,
    Map<String, ErroCampo>? erros,
    bool? salvando,
    bool? alterado,
    EventoVaquinhaForm? evento,
  }) => VaquinhaFormState(
    hoje: hoje,
    carga: carga ?? this.carga,
    original: original ?? this.original,
    titulo: titulo ?? this.titulo,
    semanal: semanal ?? this.semanal,
    recorrencia: recorrencia == null ? this.recorrencia : recorrencia(),
    diasPorSemana: diasPorSemana ?? this.diasPorSemana,
    fim: fim == null ? this.fim : fim(),
    limite: limite ?? this.limite,
    valor: valor ?? this.valor,
    modoValor: modoValor ?? this.modoValor,
    chavePix: chavePix ?? this.chavePix,
    temPagamentos: temPagamentos ?? this.temPagamentos,
    erros: erros ?? this.erros,
    salvando: salvando ?? this.salvando,
    alterado: alterado ?? this.alterado,
    evento: evento,
  );

  @override
  List<Object?> get props => [
    hoje,
    carga,
    original,
    titulo,
    semanal,
    recorrencia,
    diasPorSemana,
    fim,
    limite,
    valor,
    modoValor,
    chavePix,
    temPagamentos,
    erros,
    salvando,
    alterado,
    evento,
  ];
}

/// Criar e editar vaquinha, encerrar, reabrir e apagar (RF-01 a RF-10).
class VaquinhaFormCubit extends Cubit<VaquinhaFormState> {
  /// Cria o cubit; com [vaquinhaId], edita a vaquinha existente.
  new({
    required this._criar,
    required this._editar,
    required this._obter,
    required this._encerrar,
    required this._reabrir,
    required this._excluir,
    required Clock clock,
    this.vaquinhaId,
  }) : super(
         VaquinhaFormState(
           hoje: CalendarDate.hoje(clock),
           carga: vaquinhaId == null ? Carga.pronto : Carga.carregando,
         ),
       );

  final CriarVaquinha _criar;
  final EditarVaquinha _editar;
  final ObterVaquinha _obter;
  final EncerrarVaquinha _encerrar;
  final ReabrirVaquinha _reabrir;
  final ExcluirVaquinha _excluir;

  /// Vaquinha em edição.
  final String? vaquinhaId;

  /// Na edição, lê a vaquinha e preenche os campos.
  Future<void> carregar() async {
    final id = vaquinhaId;
    if (id == null) return;
    switch (await _obter(id)) {
      case Sucesso(valor: (:final vaquinha, :final temPagamentos)):
        emit(_preencher(vaquinha, temPagamentos: temPagamentos));
      case Falha(failure: NaoEncontrado()):
        emit(state.copyWith(carga: Carga.naoEncontrado));
      case Falha():
        emit(state.copyWith(carga: Carga.erro));
    }
  }

  VaquinhaFormState _preencher(Vaquinha v, {required bool temPagamentos}) =>
      VaquinhaFormState(
        hoje: state.hoje,
        original: v,
        titulo: v.titulo,
        semanal: v.semanal,
        recorrencia: v.dataRecorrencia,
        diasPorSemana: v.diasPorSemana,
        fim: v.dataFinalizacao,
        limite: v.limiteParticipantes?.toString() ?? '',
        valor: v.valorAtual?.valor.semSimbolo ?? '',
        modoValor: v.valorAtual?.modo ?? ModoValor.porPessoa,
        chavePix: v.chavePix ?? '',
        temPagamentos: temPagamentos,
      );

  /// Troca o nome.
  void titulo(String valor) => _mudou(state.copyWith(titulo: valor), 'titulo');

  /// Escolhe "Toda semana" ou "Uma vez só".
  void semanal({required bool valor}) {
    if (state.recorrenciaBloqueada) return;
    _mudou(state.copyWith(semanal: valor), FormularioVaquinha.campoRecorrencia);
  }

  /// Troca a primeira semana.
  void recorrencia(CalendarDate data) => _mudou(
    state.copyWith(recorrencia: () => data),
    FormularioVaquinha.campoRecorrencia,
  );

  /// Escolhe semana de 5 ou de 7 dias; pode mesmo com pagamentos (RN-02).
  void diasPorSemana(int dias) =>
      _mudou(state.copyWith(diasPorSemana: dias), FormularioVaquinha.campoDias);

  /// Troca ou tira a data de fim.
  void fim(CalendarDate? data) => _mudou(
    state.copyWith(fim: () => data),
    FormularioVaquinha.campoFinalizacao,
  );

  /// Troca o limite.
  void limite(String texto) =>
      _mudou(state.copyWith(limite: texto), FormularioVaquinha.campoLimite);

  /// Troca o valor.
  void valor(String texto) =>
      _mudou(state.copyWith(valor: texto), FormularioVaquinha.campoValor);

  /// Escolhe "Por pessoa" ou "Total a dividir" (RF-06).
  void modoValor(ModoValor modo) =>
      _mudou(state.copyWith(modoValor: modo), FormularioVaquinha.campoValor);

  /// Troca a chave Pix.
  void chavePix(String texto) =>
      _mudou(state.copyWith(chavePix: texto), FormularioVaquinha.campoPix);

  void _mudou(VaquinhaFormState novo, String campo) {
    emit(novo.copyWith(alterado: true, erros: {...novo.erros}..remove(campo)));
  }

  /// Valida e grava; erros voltam por campo, na ordem do formulário.
  Future<void> salvar() async {
    if (state.salvando) return;
    final erros = <String, ErroCampo>{};
    final limiteTexto = state.limite.trim();
    final limite = limiteTexto.isEmpty ? null : int.tryParse(limiteTexto);
    if (limiteTexto.isNotEmpty && limite == null) {
      erros[FormularioVaquinha.campoLimite] = const ErroCampo(
        FormularioVaquinha.campoLimite,
        VaquinhaFormState.naoNumero,
      );
    }
    final valorTexto = state.valor.trim();
    final valor = valorTexto.isEmpty ? null : Money.tryParse(valorTexto);
    if (valorTexto.isNotEmpty && valor == null) {
      erros[FormularioVaquinha.campoValor] = const ErroCampo(
        FormularioVaquinha.campoValor,
        VaquinhaFormState.valorInvalido,
      );
    }
    final formulario = FormularioVaquinha(
      titulo: state.titulo,
      dataRecorrencia: state.semanal ? state.recorrenciaEfetiva : null,
      dataFinalizacao: state.fim,
      limiteParticipantes: limite,
      valor: valor,
      modoValor: state.modoValor,
      chavePix: state.chavePix,
      diasPorSemana: state.diasPorSemana,
    );
    if (erros.isNotEmpty) {
      emit(state.copyWith(erros: erros));
      return;
    }
    emit(state.copyWith(salvando: true, erros: const {}));
    final original = state.original;
    final resultado = original == null
        ? await _criar(formulario)
        : await _editar(original.id, formulario);
    switch (resultado) {
      case Sucesso(:final valor):
        emit(
          state.copyWith(
            salvando: false,
            alterado: false,
            original: valor,
            evento: VaquinhaSalva(valor, nova: original == null),
          ),
        );
      case Falha(failure: Validacao(erros: final lista)):
        emit(
          state.copyWith(
            salvando: false,
            erros: {for (final e in lista) e.campo: e},
          ),
        );
      case Falha(failure: RecorrenciaBloqueada()):
        emit(
          state.copyWith(
            salvando: false,
            temPagamentos: true,
            evento: const FalhaVaquinhaForm(RecorrenciaBloqueada()),
          ),
        );
      case Falha(:final failure):
        emit(
          state.copyWith(salvando: false, evento: FalhaVaquinhaForm(failure)),
        );
    }
  }

  /// Encerra hoje, depois da confirmação da tela (RF-09).
  Future<void> encerrar() async {
    final id = vaquinhaId;
    if (id == null) return;
    switch (await _encerrar(id)) {
      case Sucesso(:final valor):
        emit(
          state.copyWith(
            original: valor,
            evento: const VaquinhaEncerramentoMudou(encerrada: true),
          ),
        );
      case Falha(:final failure):
        emit(state.copyWith(evento: FalhaVaquinhaForm(failure)));
    }
  }

  /// Reabre (RN-14); se o fim já passou, pede uma escolha à tela.
  Future<void> reabrir([NovoFim novoFim = const ManterFim()]) async {
    final id = vaquinhaId;
    if (id == null) return;
    switch (await _reabrir(id, novoFim: novoFim)) {
      case Sucesso(:final valor):
        emit(
          state.copyWith(
            original: valor,
            fim: () => valor.dataFinalizacao,
            evento: const VaquinhaEncerramentoMudou(encerrada: false),
          ),
        );
      case Falha(failure: Validacao(:final erros))
          when erros.any(
            (e) => e.codigo == FormularioVaquinha.fimObrigatorioAoReabrir,
          ):
        emit(state.copyWith(evento: const ReabrirPedeNovoFim()));
      case Falha(:final failure):
        emit(state.copyWith(evento: FalhaVaquinhaForm(failure)));
    }
  }

  /// Apaga, depois da confirmação da tela (RF-10, RN-18).
  Future<void> apagar() async {
    final id = vaquinhaId;
    if (id == null) return;
    switch (await _excluir(id)) {
      case Sucesso():
        emit(state.copyWith(evento: const VaquinhaApagada()));
      case Falha(:final failure):
        emit(state.copyWith(evento: FalhaVaquinhaForm(failure)));
    }
  }
}
