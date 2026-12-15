import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/limites_entrada.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/adicionar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/editar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/escolher_contato.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/obter_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/remover_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/verificar_adicao_participante.dart';
import 'package:vaquinha_facil/shared/estado/carga.dart';

/// Acontecimento que a tela trata uma vez.
sealed class EventoParticipanteForm {
  const new();
}

/// Participante gravado.
final class ParticipanteSalvo extends EventoParticipanteForm {
  /// Cria o evento.
  const new({required this.novo});

  /// Foi adicionado agora.
  final bool novo;
}

/// Outro participante ativo já usa o telefone (RF-19).
final class TelefoneRepetido extends EventoParticipanteForm {
  /// Cria o evento.
  const new(this.nome);

  /// Quem já usa o telefone.
  final String nome;
}

/// Participante removido (HU-09).
final class ParticipanteRemovido extends EventoParticipanteForm {
  /// Cria o evento.
  const new(this.nome);

  /// Nome de quem saiu.
  final String nome;
}

/// Falha que não é de campo: limite, encerrada ou erro ao gravar.
final class FalhaParticipanteForm extends EventoParticipanteForm {
  /// Cria o evento.
  const new(this.failure);

  /// Falha devolvida.
  final Failure failure;
}

/// Estado do formulário de participante (SDD 7.2).
final class ParticipanteFormState extends Equatable {
  /// Cria o estado.
  const new({
    required this.hoje,
    this.carga = Carga.carregando,
    this.original,
    this.limites,
    this.nome = '',
    this.telefone = '',
    this.entrada,
    this.erros = const {},
    this.salvando = false,
    this.alterado = false,
    this.evento,
  });

  /// Dia de hoje.
  final CalendarDate hoje;

  /// Situação da carga.
  final Carga carga;

  /// Participante em edição; nulo ao adicionar.
  final Participante? original;

  /// Datas aceitas em "Participa desde" (RF-13, RF-17).
  final LimitesEntrada? limites;

  /// Nome digitado.
  final String nome;

  /// Telefone digitado.
  final String telefone;

  /// "Participa desde"; nula = hoje ao adicionar.
  final CalendarDate? entrada;

  /// Erros por campo.
  final Map<String, ErroCampo> erros;

  /// Gravando.
  final bool salvando;

  /// A pessoa mexeu em algum campo.
  final bool alterado;

  /// Último acontecimento para a tela tratar.
  final EventoParticipanteForm? evento;

  /// Editando um participante existente.
  bool get edicao => original != null;

  /// Cópia com campos trocados; [evento] sempre substitui.
  ParticipanteFormState copyWith({
    Carga? carga,
    Participante? original,
    LimitesEntrada? limites,
    String? nome,
    String? telefone,
    CalendarDate? entrada,
    Map<String, ErroCampo>? erros,
    bool? salvando,
    bool? alterado,
    EventoParticipanteForm? evento,
  }) => ParticipanteFormState(
    hoje: hoje,
    carga: carga ?? this.carga,
    original: original ?? this.original,
    limites: limites ?? this.limites,
    nome: nome ?? this.nome,
    telefone: telefone ?? this.telefone,
    entrada: entrada ?? this.entrada,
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
    limites,
    nome,
    telefone,
    entrada,
    erros,
    salvando,
    alterado,
    evento,
  ];
}

/// Adicionar, editar e remover participante (RF-13 a RF-19).
class ParticipanteFormCubit extends Cubit<ParticipanteFormState> {
  /// Cria o cubit; com [participanteId], edita.
  new({
    required this._adicionar,
    required this._editar,
    required this._obter,
    required this._remover,
    required this._verificar,
    required this._contatos,
    required Clock clock,
    required this.vaquinhaId,
    this.participanteId,
  }) : super(ParticipanteFormState(hoje: CalendarDate.hoje(clock)));

  final AdicionarParticipante _adicionar;
  final EditarParticipante _editar;
  final ObterParticipante _obter;
  final RemoverParticipante _remover;
  final VerificarAdicaoParticipante _verificar;
  final EscolherContato _contatos;

  /// Vaquinha da pessoa.
  final String vaquinhaId;

  /// Participante em edição.
  final String? participanteId;

  /// Prepara o formulário: confere a vaga ou lê o participante.
  Future<void> carregar() async {
    final id = participanteId;
    if (id != null) {
      switch (await _obter(id)) {
        case Sucesso(valor: (participante: final p, :final limites)):
          emit(
            state.copyWith(
              carga: Carga.pronto,
              original: p,
              limites: limites,
              nome: p.nome,
              telefone: p.telefone.formatado,
              entrada: p.entradaEm,
            ),
          );
        case Falha(failure: NaoEncontrado()):
          emit(state.copyWith(carga: Carga.naoEncontrado));
        case Falha():
          emit(state.copyWith(carga: Carga.erro));
      }
      return;
    }
    switch (await _verificar(vaquinhaId)) {
      case Sucesso(valor: final v):
        emit(
          state.copyWith(
            carga: Carga.pronto,
            limites: LimitesEntrada.calcular(vaquinha: v, hoje: state.hoje),
          ),
        );
      case Falha(failure: NaoEncontrado()):
        emit(state.copyWith(carga: Carga.naoEncontrado));
      case Falha(:final failure):
        emit(
          state.copyWith(
            carga: Carga.pronto,
            evento: FalhaParticipanteForm(failure),
          ),
        );
    }
  }

  /// Troca o nome.
  void nome(String valor) =>
      _mudou(state.copyWith(nome: valor), FormularioParticipante.campoNome);

  /// Troca o telefone.
  void telefone(String valor) => _mudou(
    state.copyWith(telefone: valor),
    FormularioParticipante.campoTelefone,
  );

  /// Troca "Participa desde".
  void entrada(CalendarDate? data) => _mudou(
    state.copyWith(entrada: data ?? state.hoje),
    FormularioParticipante.campoEntrada,
  );

  /// Falso se a explicação deve vir antes do pedido do Android (RNF-22).
  Future<bool> temAcessoContatos() => _contatos.temAcesso();

  /// Preenche nome e telefone com um contato da agenda (RF-15).
  Future<Result<ContatoParaFormulario?>> escolherContato() async {
    final r = await _contatos();
    if (r case Sucesso(valor: final c?) when !isClosed) {
      // Contato sem nome não apaga o que a pessoa já digitou.
      if (c.nome.isNotEmpty) nome(c.nome);
      if (c.telefone case final t?) telefone(t);
    }
    return r;
  }

  void _mudou(ParticipanteFormState novo, String campo) {
    emit(novo.copyWith(alterado: true, erros: {...novo.erros}..remove(campo)));
  }

  /// Valida e grava; [confirmarDuplicado] depois do aviso de RF-19.
  Future<void> salvar({bool confirmarDuplicado = false}) async {
    if (state.salvando) return;
    emit(state.copyWith(salvando: true, erros: const {}));
    final formulario = FormularioParticipante(
      nome: state.nome,
      telefone: state.telefone,
      entradaEm: state.entrada,
    );
    final original = state.original;
    final resultado = original == null
        ? await _adicionar(
            vaquinhaId,
            formulario,
            confirmarDuplicado: confirmarDuplicado,
          )
        : await _editar(
            original.id,
            formulario,
            confirmarDuplicado: confirmarDuplicado,
          );
    switch (resultado) {
      case Sucesso(:final valor):
        emit(
          state.copyWith(
            salvando: false,
            alterado: false,
            original: original == null ? null : valor,
            evento: ParticipanteSalvo(novo: original == null),
          ),
        );
      case Falha(failure: Validacao(erros: final lista)):
        emit(
          state.copyWith(
            salvando: false,
            erros: {for (final e in lista) e.campo: e},
          ),
        );
      case Falha(failure: TelefoneDuplicado(:final nome)):
        emit(state.copyWith(salvando: false, evento: TelefoneRepetido(nome)));
      case Falha(:final failure):
        emit(
          state.copyWith(
            salvando: false,
            evento: FalhaParticipanteForm(failure),
          ),
        );
    }
  }

  /// Remove da vaquinha, depois da confirmação da tela (RF-18, RN-09).
  Future<void> remover() async {
    final original = state.original;
    if (original == null) return;
    switch (await _remover(original.id)) {
      case Sucesso():
        emit(state.copyWith(evento: ParticipanteRemovido(original.nome)));
      case Falha(:final failure):
        emit(state.copyWith(evento: FalhaParticipanteForm(failure)));
    }
  }
}
