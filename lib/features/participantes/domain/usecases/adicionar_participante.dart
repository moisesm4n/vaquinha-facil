import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Adiciona um participante (RF-13, RF-14, RF-16, RF-19).
///
/// A entrada pode ser anterior a hoje, mas não ao início da vaquinha.
final class AdicionarParticipante {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._participantes, this._clock, this._ids);

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final Clock _clock;
  final GeradorId _ids;

  /// Grava o participante na vaquinha [vaquinhaId].
  ///
  /// Telefone repetido devolve [TelefoneDuplicado]; a tela pergunta e chama
  /// de novo com [confirmarDuplicado] verdadeiro.
  Future<Result<Participante>> call(
    String vaquinhaId,
    FormularioParticipante formulario, {
    bool confirmarDuplicado = false,
  }) {
    return protegido(() async {
      final vaquinha = await _vaquinhas.porId(vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());
      final hoje = CalendarDate.hoje(_clock);
      if (vaquinha.encerradaEmDia(hoje)) {
        return const Falha(VaquinhaEncerrada());
      }

      final (:telefone, :erros) = formulario.validar();
      final entrada = formulario.entradaEm ?? hoje;
      final inicio = menorData(
        vaquinha.dataCriacao,
        CalendarioVaquinha(vaquinha).periodo(1).inicio,
      );
      if (entrada.isAfter(hoje)) {
        erros.add(
          ErroCampo(
            FormularioParticipante.campoEntrada,
            FormularioParticipante.entradaFutura,
            dataMinima: hoje,
          ),
        );
      } else if (entrada.isBefore(inicio)) {
        erros.add(
          ErroCampo(
            FormularioParticipante.campoEntrada,
            FormularioParticipante.entradaAntesDoInicio,
            dataMinima: inicio,
          ),
        );
      }
      if (erros.isNotEmpty) return Falha(Validacao(erros));

      final limite = vaquinha.limiteParticipantes;
      if (limite != null &&
          await _participantes.contarAtivos(vaquinhaId) >= limite) {
        return Falha(LimiteAtingido(limite));
      }

      if (!confirmarDuplicado) {
        final outro = await _participantes.ativoComTelefone(
          vaquinhaId,
          telefone!,
        );
        if (outro != null) return Falha(TelefoneDuplicado(outro.nome));
      }

      final participante = Participante(
        id: _ids.novo(),
        vaquinhaId: vaquinhaId,
        nome: formulario.nomeLimpo,
        telefone: telefone!,
        entradaEm: entrada,
      );
      await _participantes.salvar(participante);
      return Sucesso(participante);
    });
  }
}
