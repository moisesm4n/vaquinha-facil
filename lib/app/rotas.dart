/// Nomes das rotas; a fonte única de nomes e caminhos é o SDD 7.1.
abstract final class Rotas {
  /// Onboarding (RF-37).
  static const boasVindas = 'boasVindas';

  /// Lista de vaquinhas (RF-05, RF-11).
  static const inicio = 'inicio';

  /// Formulário de vaquinha nova (RF-01 a RF-07).
  static const vaquinhaNova = 'vaquinhaNova';

  /// Relatório da semana (RF-12, RF-28 a RF-31).
  static const vaquinhaDetalhe = 'vaquinhaDetalhe';

  /// Formulário de edição da vaquinha (RF-08 a RF-10).
  static const vaquinhaEditar = 'vaquinhaEditar';

  /// Modelo da mensagem de cobrança (RF-34).
  static const mensagemCobranca = 'mensagemCobranca';

  /// Formulário de participante novo (RF-13 a RF-16).
  static const participanteNovo = 'participanteNovo';

  /// Histórico do participante (RF-27).
  static const participanteHistorico = 'participanteHistorico';

  /// Formulário de edição do participante (RF-17, RF-18).
  static const participanteEditar = 'participanteEditar';

  /// Cobrança em sequência (RF-33).
  static const cobrarTodos = 'cobrarTodos';

  /// Escolha da vaquinha para o relatório geral (RF-38).
  static const relatorios = 'relatorios';

  /// Total arrecadado e quanto cada pessoa pagou (RF-38).
  static const relatorioGeral = 'relatorioGeral';

  /// Tamanho de texto, backup e privacidade (RF-35, RF-36).
  static const ajustes = 'ajustes';
}

/// Nomes dos parâmetros de caminho e de consulta das rotas.
abstract final class ParametrosRota {
  /// Id da vaquinha no caminho.
  static const vaquinhaId = 'vaquinhaId';

  /// Id do participante no caminho.
  static const participanteId = 'participanteId';

  /// Número do período exibido (RN-02); ausente = período atual.
  static const semana = 'semana';
}
