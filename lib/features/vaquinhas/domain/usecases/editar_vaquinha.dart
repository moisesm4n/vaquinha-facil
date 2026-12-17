import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/formulario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/historico_valores.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/inicio_da_ultima_semana_paga.dart';

/// Edita uma vaquinha (RF-08), respeitando RN-05, RN-06, RN-19 e RN-20.
final class EditarVaquinha {
  /// Cria o caso de uso.
  const new(this._vaquinhas, this._participantes, this._clock);

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final Clock _clock;

  /// Aplica o [formulario] à vaquinha [id].
  Future<Result<Vaquinha>> call(String id, FormularioVaquinha formulario) {
    return protegido(() async {
      final atual = await _vaquinhas.porId(id);
      if (atual == null) return const Falha(NaoEncontrado());

      final temPagamentos = await _vaquinhas.temPagamentos(id);
      final recorrenciaMudou =
          formulario.dataRecorrencia != atual.dataRecorrencia;
      if (recorrenciaMudou && temPagamentos) {
        return const Falha(RecorrenciaBloqueada());
      }

      final erros = formulario.validarCampos(inicio: atual.dataCriacao);

      // Sem valor, os pagamentos com valor ficariam sem semana (RN-20).
      if (formulario.valor == null && atual.temValor && temPagamentos) {
        erros.add(
          const ErroCampo(
            FormularioVaquinha.campoValor,
            FormularioVaquinha.valorObrigatorio,
          ),
        );
      }

      final limite = formulario.limiteParticipantes;
      if (limite != null &&
          !erros.any((e) => e.campo == FormularioVaquinha.campoLimite)) {
        final ativos = await _participantes.contarAtivos(id);
        if (limite < ativos) {
          erros.add(
            ErroCampo(
              FormularioVaquinha.campoLimite,
              FormularioVaquinha.limiteAbaixoDosAtivos,
              numero: ativos,
            ),
          );
        }
      }

      final fim = formulario.dataFinalizacao;
      final minimo = await inicioDaUltimaSemanaPaga(_vaquinhas, atual);
      if (fim != null &&
          minimo != null &&
          fim.isBefore(minimo) &&
          !erros.any((e) => e.campo == FormularioVaquinha.campoFinalizacao)) {
        erros.add(
          ErroCampo(
            FormularioVaquinha.campoFinalizacao,
            FormularioVaquinha.fimAntesDeSemanaPaga,
            dataMinima: minimo,
          ),
        );
      }
      final hoje = CalendarDate.hoje(_clock);
      final semValores = atual.copyWith(
        titulo: formulario.tituloLimpo,
        dataRecorrencia: () => formulario.dataRecorrencia,
        dataFinalizacao: () => formulario.dataFinalizacao,
        limiteParticipantes: () => formulario.limiteParticipantes,
        chavePix: () => formulario.chavePixLimpa,
        // Muda o fim das semanas, não os números: pode mesmo com pagamentos.
        diasPorSemana: formulario.diasGravados,
      );
      // Com o fim do formulário: estender a vaquinha abre a semana que falta.
      if (semValores.valorNovoSemPeriodo(
            formulario.modoValor,
            formulario.valor,
            temPagamentos: temPagamentos,
            hoje: hoje,
          ) &&
          !erros.any((e) => e.campo == FormularioVaquinha.campoValor)) {
        erros.add(
          const ErroCampo(
            FormularioVaquinha.campoValor,
            FormularioVaquinha.valorSemSemana,
          ),
        );
      }
      if (erros.isNotEmpty) return Falha(Validacao(erros));

      final editada = semValores.copyWith(
        valores: semValores.comValor(
          formulario.modoValor,
          formulario.valor,
          temPagamentos: temPagamentos,
          hoje: hoje,
        ),
      );
      await _vaquinhas.salvar(editada);
      return Sucesso(editada);
    });
  }
}
