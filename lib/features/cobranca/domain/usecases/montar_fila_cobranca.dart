import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';

/// Lista de quem falta pagar, congelada no início da sequência (RF-33).
final class MontarFilaCobranca {
  /// Cria o caso de uso.
  const new(this._relatorio);

  final ObservarRelatorioPeriodo _relatorio;

  /// Quem pode ser cobrado no período [numero], em ordem alfabética.
  ///
  /// Usa a mesma regra do "Cobrar" da linha (`RelatorioPeriodo.cobraveis`).
  Future<Result<List<Participante>>> call(String vaquinhaId, {int? numero}) {
    return protegido(() async {
      final relatorio = await _relatorio(vaquinhaId, numero: numero).primeiro();
      return switch (relatorio) {
        Falha(:final failure) => Falha(failure),
        Sucesso(:final valor) => Sucesso([
          for (final l in valor.cobraveis) l.participante,
        ]),
      };
    });
  }
}
