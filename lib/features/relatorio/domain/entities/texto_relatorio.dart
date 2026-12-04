import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_periodo.dart';

/// Texto do relatório compartilhado (RF-31, Design 6).
String textoDoRelatorio(RelatorioPeriodo relatorio) {
  final v = relatorio.vaquinha;
  final p = relatorio.periodo;
  final fim = p.fim;
  final r = relatorio.resumo;
  return [
    v.titulo,
    if (v.semanal) 'Semana de ${p.inicio.ddMm} a ${fim!.ddMm}',
    if (!v.semanal && fim != null) 'Até ${fim.ddMmAaaa}',
    '',
    '${r.pagos} de ${r.total} pagaram',
    if (relatorio.faltam.isNotEmpty) ...[
      '',
      'Falta pagar:',
      for (final l in relatorio.faltam) l.participante.nome,
    ],
    if (relatorio.pagaram.isNotEmpty) ...[
      '',
      'Já pagaram:',
      for (final l in relatorio.pagaram)
        '${l.participante.nome} (${l.pagamento!.dataPagamento.ddMm})',
    ],
  ].join('\n');
}
