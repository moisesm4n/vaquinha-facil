import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/formulario_pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/calendario_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Registra o pagamento de um participante (RF-21, RF-23).
///
/// Sem valor na vaquinha, o pagamento é do período (RN-08); com valor, entra
/// no saldo, sem período, e quita a semana mais antiga em aberto (RN-21).
final class RegistrarPagamento {
  /// Cria o caso de uso.
  const new(
    this._vaquinhas,
    this._participantes,
    this._pagamentos,
    this._clock,
    this._ids,
  );

  final VaquinhaRepository _vaquinhas;
  final ParticipanteRepository _participantes;
  final PagamentoRepository _pagamentos;
  final Clock _clock;
  final GeradorId _ids;

  /// Grava o pagamento; [numeroPeriodo] só vale sem valor na vaquinha.
  ///
  /// Se já houver um no período, devolve [PagamentoJaExiste] para a tela
  /// editar (RN-08).
  Future<Result<Pagamento>> call(
    String participanteId,
    int? numeroPeriodo,
    FormularioPagamento formulario,
  ) {
    return protegido(() async {
      final participante = await _participantes.porId(participanteId);
      if (participante == null) return const Falha(NaoEncontrado());
      final vaquinha = await _vaquinhas.porId(participante.vaquinhaId);
      if (vaquinha == null) return const Falha(NaoEncontrado());

      final hoje = CalendarDate.hoje(_clock);
      final calendario = CalendarioVaquinha(vaquinha);
      final erros = formulario.validar(hoje);
      if (vaquinha.temValor) {
        if (formulario.valor == null) {
          erros.add(
            const ErroCampo(
              FormularioPagamento.campoValor,
              FormularioPagamento.valorObrigatorio,
            ),
          );
        }
        if (erros.isNotEmpty) return Falha(Validacao(erros));
        return await _pagamentos.inserir(
          _novo(participanteId, null, formulario),
        );
      }

      final n = numeroPeriodo;
      if (n == null || n < 1 || n > calendario.numeroMaximo(hoje)) {
        erros.add(
          const ErroCampo(
            FormularioPagamento.campoPeriodo,
            FormularioPagamento.periodoFuturo,
          ),
        );
      } else if (!participante.participaDo(calendario.periodo(n))) {
        erros.add(
          const ErroCampo(
            FormularioPagamento.campoPeriodo,
            FormularioPagamento.foraDoPeriodo,
          ),
        );
      }
      if (n == null || erros.isNotEmpty) return Falha(Validacao(erros));

      final existente = await _pagamentos.doPeriodo(participanteId, n);
      if (existente != null) return Falha(PagamentoJaExiste(existente.id));
      return await _pagamentos.inserir(_novo(participanteId, n, formulario));
    });
  }

  Pagamento _novo(
    String participanteId,
    int? numeroPeriodo,
    FormularioPagamento formulario,
  ) => Pagamento(
    id: _ids.novo(),
    participanteId: participanteId,
    numeroPeriodo: numeroPeriodo,
    dataPagamento: formulario.dataPagamento,
    valor: formulario.valor,
    forma: formulario.forma,
    observacao: formulario.observacaoLimpa,
    registradoEm: _clock.now().toUtc(),
  );
}
