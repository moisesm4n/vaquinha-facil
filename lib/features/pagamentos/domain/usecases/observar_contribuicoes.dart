import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/calendar/dias.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// O que a pessoa já pagou numa vaquinha com valor (RF-25, RN-21).
///
/// `pagamentos` vêm do mais recente ao mais antigo.
typedef Contribuicoes = ({
  List<Pagamento> pagamentos,
  Money pago,
  Money credito,
  Money emAberto,
});

/// Contribuições de um participante, para Editar participante (RF-25).
final class ObservarContribuicoes {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._pagamentos, this._clock);

  final VaquinhaRepository _vaquinhas;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Contribuições de [participanteId] na vaquinha [vaquinhaId].
  ///
  /// Sucesso nulo quando a vaquinha não tem valor: lá cada pagamento é de
  /// uma semana, e a lista não aparece (RN-08).
  Stream<Result<Contribuicoes?>> call(
    String vaquinhaId,
    String participanteId,
  ) {
    return observarDias(_clock)
        .switchMap((hoje) => _observar(vaquinhaId, participanteId, hoje))
        .protegido();
  }

  Stream<Result<Contribuicoes?>> _observar(
    String vaquinhaId,
    String participanteId,
    CalendarDate hoje,
  ) {
    return _vaquinhas.watchPorId(vaquinhaId).switchMap((vaquinha) {
      if (vaquinha == null) {
        return Stream.value(const Falha<Contribuicoes?>(NaoEncontrado()));
      }
      if (!vaquinha.temValor) {
        return Stream.value(const Sucesso<Contribuicoes?>(null));
      }
      return _pagamentos
          .watchPorParticipante(vaquinhaId)
          .map((todos) => _montar(vaquinha, participanteId, todos, hoje));
    });
  }

  Result<Contribuicoes?> _montar(
    Vaquinha vaquinha,
    String participanteId,
    List<ParticipanteComPagamentos> todos,
    CalendarDate hoje,
  ) {
    final dele = todos
        .where((p) => p.participante.id == participanteId)
        .firstOrNull;
    if (dele == null) return const Falha(NaoEncontrado());
    final saldo = SaldoParticipante.calcular(
      devidos: TabelaDevidos(vaquinha, [for (final p in todos) p.participante]),
      participante: dele.participante,
      pagamentos: dele.pagamentos,
      hoje: hoje,
      ate: CalendarioVaquinha(vaquinha).numeroAtual(hoje),
    );
    final pagamentos = [...dele.pagamentos]
      ..sort((a, b) {
        final d = b.dataPagamento.compareTo(a.dataPagamento);
        return d != 0 ? d : b.registradoEm.compareTo(a.registradoEm);
      });
    return Sucesso((
      pagamentos: pagamentos,
      pago: saldo.totalPago,
      credito: saldo.credito,
      emAberto: saldo.emAberto,
    ));
  }
}
