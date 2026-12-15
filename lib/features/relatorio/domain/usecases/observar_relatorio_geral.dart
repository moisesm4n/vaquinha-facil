import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/calendar/dias.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/relatorio/domain/entities/relatorio_geral.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Relatório geral da vaquinha, refeito a cada mudança no banco (RF-38).
final class ObservarRelatorioGeral {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._pagamentos, this._clock);

  final VaquinhaRepository _vaquinhas;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Relatório de todos os períodos da vaquinha [vaquinhaId] até hoje.
  ///
  /// Recalcula na virada do dia; erros viram `ErroInesperado` (SDD 10.1).
  Stream<Result<RelatorioGeral>> call(String vaquinhaId) {
    return observarDias(_clock)
        .switchMap(
          (hoje) => _vaquinhas.watchPorId(vaquinhaId).switchMap((vaquinha) {
            if (vaquinha == null) {
              return Stream.value(const Falha<RelatorioGeral>(NaoEncontrado()));
            }
            return _pagamentos
                .watchPorParticipante(vaquinhaId)
                .map(
                  (pessoas) => Sucesso(
                    RelatorioGeral.montar(
                      vaquinha: vaquinha,
                      hoje: hoje,
                      pessoas: pessoas,
                    ),
                  ),
                );
          }),
        )
        .protegido();
  }
}
