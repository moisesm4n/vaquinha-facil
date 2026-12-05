/// O que há numa cópia, para a pessoa confirmar antes de restaurar.
typedef ResumoCopia = ({
  DateTime exportadaEm,
  int vaquinhas,
  int participantes,
  int pagamentos,
});

/// O texto não é uma cópia válida do Vaquinha Fácil (RF-35).
final class CopiaInvalida implements Exception {
  /// Cria a exceção.
  const new();
}

/// Cópia de segurança de todos os dados (SDD 6.3, 6.4).
abstract interface class BackupRepository {
  /// Todos os dados em JSON versionado, com a data [agora].
  Future<String> exportarJson(DateTime agora);

  /// Lê e valida a cópia sem gravar nada.
  ///
  /// Lança [CopiaInvalida] se o texto não for uma cópia válida.
  ResumoCopia ler(String json);

  /// Troca todos os dados pelos da cópia numa transação só.
  ///
  /// Lança [CopiaInvalida] se o texto não for uma cópia válida; nesse
  /// caso nada muda.
  Future<void> restaurarJson(String json);
}
