import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';

/// Modelos e preenchimento da mensagem de cobrança (RN-16, RF-34).
abstract final class MensagemCobranca {
  /// Modelo padrão da vaquinha semanal.
  static const padraoSemanal =
      'Olá, {nome}!\n'
      'Passando para lembrar da {vaquinha} da semana de {inicio} a {fim}.\n'
      'Valor: R\$ {valor}.\n'
      'Pix: {chave}.\n'
      'Obrigado!';

  /// Modelo padrão da vaquinha de período único.
  static const padraoUnico =
      'Olá, {nome}!\n'
      'Passando para lembrar da {vaquinha}.\n'
      'Prazo: até {fim}.\n'
      'Valor: R\$ {valor}.\n'
      'Pix: {chave}.\n'
      'Obrigado!';

  static final _campo = RegExp(
    r'\{(nome|vaquinha|in[ií]cio|fim|valor|chave)\}',
  );

  /// Modelo em uso: o próprio da vaquinha ou o padrão do tipo dela.
  static String modeloDe(Vaquinha vaquinha) =>
      vaquinha.modeloMensagem ??
      (vaquinha.semanal ? padraoSemanal : padraoUnico);

  /// Preenche o modelo da vaquinha para o [participante] (RN-16).
  ///
  /// [valor] é o que a pessoa deve no período; nulo omite a linha.
  static String gerar({
    required Vaquinha vaquinha,
    required Participante participante,
    required Periodo periodo,
    Money? valor,
  }) => preencher(
    modelo: modeloDe(vaquinha),
    vaquinha: vaquinha,
    nome: participante.nome,
    periodo: periodo,
    valor: valor,
  );

  /// Preenche o [modelo]; a linha com campo vazio é omitida (RN-16).
  ///
  /// Serve também à prévia do editor, que testa um modelo ainda não salvo.
  static String preencher({
    required String modelo,
    required Vaquinha vaquinha,
    required String nome,
    required Periodo periodo,
    Money? valor,
  }) {
    final fim = periodo.fim;
    final valores = <String, String?>{
      'nome': nome,
      'vaquinha': vaquinha.titulo,
      'inicio': periodo.inicio.ddMm,
      'fim': fim == null ? null : (vaquinha.semanal ? fim.ddMm : fim.ddMmAaaa),
      'valor': valor?.semSimbolo,
      'chave': vaquinha.chavePix,
    };
    String? textoDe(String campo) => valores[campo.replaceAll('í', 'i')];

    final linhas = <String>[];
    for (final linha in modelo.split('\n')) {
      final campos = _campo.allMatches(linha).map((m) => m.group(1)!);
      if (campos.any((c) => (textoDe(c) ?? '').isEmpty)) continue;
      linhas.add(linha.replaceAllMapped(_campo, (m) => textoDe(m.group(1)!)!));
    }
    return linhas.join('\n');
  }

  /// Modelo a guardar: vazio ou igual ao padrão vira `null` (RF-34).
  static String? paraGuardar(Vaquinha vaquinha, String texto) {
    final limpo = texto.trim();
    final padrao = vaquinha.semanal ? padraoSemanal : padraoUnico;
    return limpo.isEmpty || limpo == padrao ? null : limpo;
  }
}
