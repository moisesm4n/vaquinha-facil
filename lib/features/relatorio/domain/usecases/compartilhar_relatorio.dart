import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/texto_relatorio.dart';
import 'package:vaquinha_facil/features/relatorio/domain/usecases/observar_relatorio_periodo.dart';

/// Compartilha o relatório do período como texto (RF-31).
final class CompartilharRelatorio {
  /// Cria o caso de uso.
  const new(this._relatorio, this._gateway);

  final ObservarRelatorioPeriodo _relatorio;
  final CompartilhamentoGateway _gateway;

  /// Abre o compartilhamento com o relatório do período [numero].
  Future<Result<void>> call(String vaquinhaId, {int? numero}) {
    return protegido(() async {
      final relatorio = await _relatorio(vaquinhaId, numero: numero).primeiro();
      switch (relatorio) {
        case Falha(:final failure):
          return Falha(failure);
        case Sucesso(:final valor):
          await _gateway.texto(textoDoRelatorio(valor));
          return const Sucesso(null);
      }
    });
  }
}
