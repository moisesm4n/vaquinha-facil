import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';

/// Lista de quem falta pagar, congelada no início da sequência (RF-33).
final class MontarFilaCobranca {
  /// Cria o caso de uso.
  const new(this._relatorio);

  final ObservarRelatorioPeriodo _relatorio;

  /// Quem falta no período [numero], em ordem alfabética.
  ///
  /// Quem saiu da vaquinha fica de fora, como no "Cobrar" da linha.
  Future<Result<List<Participante>>> call(String vaquinhaId, {int? numero}) {
    return protegido(() async {
      final relatorio = await _relatorio(vaquinhaId, numero: numero).primeiro();
      return switch (relatorio) {
        Falha(:final failure) => Falha(failure),
        Sucesso(:final valor) => Sucesso([
          for (final l in valor.faltam)
            if (l.participante.saidaEm == null) l.participante,
        ]),
      };
    });
  }
}
