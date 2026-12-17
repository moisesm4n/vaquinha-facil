import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/features/cobranca/domain/entities/mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Mensagem pronta para um participante num período (RF-34, RN-16).
typedef MensagemPronta = ({Participante participante, String texto});

/// Monta a mensagem de cobrança de um participante (RF-34, RN-16).
final class GerarMensagemCobranca {
  /// Cria o caso de uso.
  const new(
    this._vaquinhas,
    this._participantes,
    this._pagamentos,
    this._clock,
  );

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final PagamentoRepository _pagamentos;
  final Clock _clock;

  /// Mensagem do participante [participanteId] no período [numero].
  ///
  /// Número nulo ou que não existe usa o período atual. Com valor, `{valor}`
  /// é o que falta da pessoa naquele período (RN-21).
  Future<Result<MensagemPronta>> call(String participanteId, {int? numero}) {
    return protegido(() async {
      final participante = await _participantes.porId(participanteId);
      if (participante == null) return const Falha(NaoEncontrado());
      final vaquinha = await _vaquinhas.porId(participante.vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());

      final calendario = CalendarioVaquinha(vaquinha);
      final hoje = CalendarDate.hoje(_clock);
      final periodo = calendario.periodo(calendario.numeroValido(numero, hoje));
      return Sucesso((
        participante: participante,
        texto: MensagemCobranca.gerar(
          vaquinha: vaquinha,
          participante: participante,
          periodo: periodo,
          valor: await _valor(vaquinha, participante, periodo.numero, hoje),
        ),
      ));
    });
  }

  Future<Money?> _valor(
    Vaquinha vaquinha,
    Participante participante,
    int numero,
    CalendarDate hoje,
  ) async {
    if (!vaquinha.temValor) return null;
    final todos = await _pagamentos
        .watchPorParticipante(vaquinha.id)
        .primeiro();
    final saldo = SaldoParticipante.calcular(
      devidos: TabelaDevidos(vaquinha, [for (final p in todos) p.participante]),
      participante: participante,
      pagamentos: [
        for (final p in todos)
          if (p.participante.id == participante.id) ...p.pagamentos,
      ],
      hoje: hoje,
      ate: numero,
    );
    final semana = saldo.semana(numero);
    return semana == null || semana.paga ? semana?.devido : semana.falta;
  }
}
