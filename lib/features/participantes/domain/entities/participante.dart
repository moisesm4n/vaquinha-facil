import 'package:equatable/equatable.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

/// Pessoa que contribui com uma vaquinha (SDD 5.1).
final class Participante extends Equatable {
  /// Cria o participante.
  const new({
    required this.id,
    required this.vaquinhaId,
    required this.nome,
    required this.telefone,
    required this.entradaEm,
    this.saidaEm,
  });

  /// Identificador (UUID).
  final String id;

  /// Vaquinha da pessoa.
  final String vaquinhaId;

  /// Nome, de 2 a 60 caracteres (RF-13).
  final String nome;

  /// Telefone em E.164 (RN-15).
  final PhoneNumber telefone;

  /// Dia em que entrou (RN-10).
  final CalendarDate entradaEm;

  /// Dia em que foi removida (RN-09).
  final CalendarDate? saidaEm;

  /// Ainda está na vaquinha; só ativos contam no limite (RN-07).
  bool get ativo => saidaEm == null;

  /// Deve contribuir no [periodo] (RN-09, RN-10, SDD 5.3).
  ///
  /// A entrada vale até o fim do bloco, para a semana de 5 dias.
  bool participaDo(Periodo periodo) {
    final fim = periodo.fimBloco;
    final saida = saidaEm;
    final entrou = fim == null || !entradaEm.isAfter(fim);
    final ficou = saida == null || !saida.isBefore(periodo.inicio);
    return entrou && ficou;
  }

  /// Cópia com nome, telefone ou saída trocados.
  Participante copyWith({
    String? nome,
    PhoneNumber? telefone,
    CalendarDate? entradaEm,
    CalendarDate? Function()? saidaEm,
  }) {
    return Participante(
      id: id,
      vaquinhaId: vaquinhaId,
      nome: nome ?? this.nome,
      telefone: telefone ?? this.telefone,
      entradaEm: entradaEm ?? this.entradaEm,
      saidaEm: saidaEm == null ? this.saidaEm : saidaEm(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    vaquinhaId,
    nome,
    telefone,
    entradaEm,
    saidaEm,
  ];

  // Nomes e telefones nunca vão para logs (RNF-21).
  @override
  bool get stringify => false;
}
