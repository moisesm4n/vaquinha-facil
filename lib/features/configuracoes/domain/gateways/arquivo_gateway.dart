/// Arquivo escolhido pela pessoa.
typedef ArquivoLido = ({String nome, String conteudo});

/// Arquivos fora do app: salvar e abrir a cópia (SDD 8, RF-35).
abstract interface class ArquivoGateway {
  /// Oferece o arquivo [nome] com o [conteudo] para salvar ou enviar.
  ///
  /// Falso se a pessoa fechou sem escolher para onde mandar.
  Future<bool> salvar(String nome, String conteudo);

  /// Abre o seletor de arquivos `.json`; `null` se a pessoa desistiu.
  Future<ArquivoLido?> abrir();
}
