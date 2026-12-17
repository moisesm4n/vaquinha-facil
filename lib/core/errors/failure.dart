import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';

/// Falha devolvida pelo domínio; a tela a traduz para o ARB (SDD 10.1).
sealed class Failure {
  const new();
}

/// Um campo inválido e o motivo.
final class ErroCampo extends Equatable {
  /// Cria o erro do [campo] com o [codigo] do motivo.
  const new(
    this.campo,
    this.codigo, {
    this.dataMinima,
    this.dataMaxima,
    this.numero,
  });

  /// Nome do campo, como em `FormularioVaquinha.campoTitulo`.
  final String campo;

  /// Motivo, como `curto` ou `fimAntesDeSemanaPaga`.
  final String codigo;

  /// Data mínima aceita, quando o erro depende dela (RN-19).
  final CalendarDate? dataMinima;

  /// Data máxima aceita, como a entrada antes do primeiro pagamento (RF-17).
  final CalendarDate? dataMaxima;

  /// Número de referência, como o total de participantes (RN-06).
  final int? numero;

  @override
  List<Object?> get props => [campo, codigo, dataMinima, dataMaxima, numero];

  @override
  String toString() => 'ErroCampo($campo, $codigo)';
}

/// Campos inválidos, todos de uma vez, na ordem do formulário.
final class Validacao extends Failure {
  /// Cria a falha com os [erros] encontrados.
  const new(this.erros);

  /// Atalho para um erro só.
  new um(String campo, String codigo, {CalendarDate? dataMinima, int? numero})
    : erros = [
        ErroCampo(campo, codigo, dataMinima: dataMinima, numero: numero),
      ];

  /// Erros por campo.
  final List<ErroCampo> erros;

  /// Códigos de erro do [campo].
  Iterable<String> codigosDe(String campo) =>
      erros.where((e) => e.campo == campo).map((e) => e.codigo);

  @override
  String toString() => 'Validacao($erros)';
}

/// A vaquinha já tem o máximo de participantes ativos (RF-16, RN-07).
final class LimiteAtingido extends Failure {
  /// Cria a falha com o [limite] da vaquinha.
  const new(this.limite);

  /// Limite de participantes.
  final int limite;
}

/// A vaquinha está encerrada e não aceita a operação (RN-14).
final class VaquinhaEncerrada extends Failure {
  /// Cria a falha.
  const new();
}

/// A vaquinha não está encerrada, então não há o que reabrir (RN-14).
final class VaquinhaNaoEncerrada extends Failure {
  /// Cria a falha.
  const new();
}

/// A data de recorrência não pode mudar porque há pagamentos (RN-05).
final class RecorrenciaBloqueada extends Failure {
  /// Cria a falha.
  const new();
}

/// Já há pagamento da pessoa no período; a tela abre esse para edição (RN-08).
final class PagamentoJaExiste extends Failure {
  /// Cria a falha com o id do pagamento existente.
  const new(this.pagamentoId);

  /// Pagamento que já existe.
  final String pagamentoId;
}

/// Outro participante ativo da vaquinha já usa o telefone (RF-19).
///
/// É um aviso: a tela pergunta e repete a operação com a confirmação.
final class TelefoneDuplicado extends Failure {
  /// Cria o aviso com o [nome] de quem já usa o telefone.
  const new(this.nome);

  /// Participante que já tem o telefone.
  final String nome;
}

/// O registro pedido não existe mais (por exemplo, foi apagado em outra tela).
final class NaoEncontrado extends Failure {
  /// Cria a falha.
  const new();
}

/// O Android negou o acesso aos contatos (RNF-22).
final class ContatosNegado extends Failure {
  /// Cria a falha.
  const new();
}

/// O arquivo escolhido não é uma cópia do Vaquinha Fácil (RF-35).
final class BackupInvalido extends Failure {
  /// Cria a falha.
  const new();
}

/// Erro não previsto; vai para o log sem dados pessoais (RNF-21).
final class ErroInesperado extends Failure {
  /// Cria a falha com o [erro] e a [stack] originais.
  const new(this.erro, this.stack);

  /// Erro original.
  final Object erro;

  /// Pilha do erro original.
  final StackTrace stack;
}
