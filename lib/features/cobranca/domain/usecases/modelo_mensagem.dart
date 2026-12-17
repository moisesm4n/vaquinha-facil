import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/stream/switch_map.dart';
import 'package:vaquinha_facil/core/text/ordenacao.dart';
import 'package:vaquinha_facil/features/cobranca/domain/entities/mensagem_cobranca.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/saldo.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// O que o editor da mensagem precisa (Design 5.9).
///
/// `exemplo` é o primeiro participante ativo, em ordem alfabética, para a
/// prévia; nulo se a vaquinha ainda não tem ninguém. `valor` é a parte de
/// cada um no período (RN-22).
typedef ModeloParaEdicao = ({
  Vaquinha vaquinha,
  String modelo,
  String? exemplo,
  Periodo periodo,
  Money? valor,
});

/// Lê o modelo em uso para o editor (RF-34).
final class ObterModeloMensagem {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._participantes, this._clock);

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final Clock _clock;

  /// Modelo da vaquinha [vaquinhaId], com o período atual para a prévia.
  Future<Result<ModeloParaEdicao>> call(String vaquinhaId) {
    return protegido(() async {
      final vaquinha = await _vaquinhas.porId(vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());
      final calendario = CalendarioVaquinha(vaquinha);
      final hoje = CalendarDate.hoje(_clock);
      final todos = await _participantes.watchDaVaquinha(vaquinhaId).primeiro();
      final ativos = [
        for (final p in todos)
          if (p.ativo) p.nome,
      ]..sort(compararNomes);
      final periodo = calendario.periodo(calendario.numeroValido(null, hoje));
      return Sucesso((
        vaquinha: vaquinha,
        modelo: MensagemCobranca.modeloDe(vaquinha),
        exemplo: ativos.firstOrNull,
        periodo: periodo,
        valor: TabelaDevidos(vaquinha, todos).porPessoa(periodo),
      ));
    });
  }
}

/// Guarda o modelo da vaquinha; vazio ou igual ao padrão volta ao padrão.
final class SalvarModeloMensagem {
  /// Cria o caso de uso.
  const new(this._vaquinhas);

  final VaquinhaRepository _vaquinhas;

  /// Guarda [texto] como modelo da vaquinha [vaquinhaId] (RF-34).
  Future<Result<Vaquinha>> call(String vaquinhaId, String texto) {
    return protegido(() async {
      final vaquinha = await _vaquinhas.porId(vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());
      final modelo = MensagemCobranca.paraGuardar(vaquinha, texto);
      final editada = vaquinha.copyWith(modeloMensagem: () => modelo);
      await _vaquinhas.salvar(editada);
      return Sucesso(editada);
    });
  }
}
