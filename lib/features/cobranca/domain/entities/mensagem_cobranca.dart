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

  /// Preenche o modelo; a linha com campo vazio é omitida (RN-16).
  static String gerar({
    required Vaquinha vaquinha,
    required Participante participante,
    required Periodo periodo,
  }) {
    final fim = periodo.fim;
    final valores = <String, String?>{
      'nome': participante.nome,
      'vaquinha': vaquinha.titulo,
      'inicio': periodo.inicio.ddMm,
      'fim': fim == null ? null : (vaquinha.semanal ? fim.ddMm : fim.ddMmAaaa),
      'valor': vaquinha.valorContribuicao?.semSimbolo,
      'chave': vaquinha.chavePix,
    };
    String? valor(String campo) => valores[campo.replaceAll('í', 'i')];

    final linhas = <String>[];
    for (final linha in modeloDe(vaquinha).split('\n')) {
      final campos = _campo.allMatches(linha).map((m) => m.group(1)!);
      if (campos.any((c) => (valor(c) ?? '').isEmpty)) continue;
      linhas.add(linha.replaceAllMapped(_campo, (m) => valor(m.group(1)!)!));
    }
    return linhas.join('\n');
  }
}
