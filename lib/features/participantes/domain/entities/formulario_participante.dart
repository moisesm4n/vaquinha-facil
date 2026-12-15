import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';

/// Campos do formulário de participante (RF-13, RF-14).
final class FormularioParticipante {
  /// Cria o formulário com o texto digitado.
  const new({required this.nome, required this.telefone, this.entradaEm});

  /// Campo do nome.
  static const campoNome = 'nome';

  /// Campo do telefone.
  static const campoTelefone = 'telefone';

  /// Campo da data de entrada ("Participa desde").
  static const campoEntrada = 'entradaEm';

  /// Data de entrada depois de hoje.
  static const entradaFutura = 'entradaFutura';

  /// Data de entrada antes do início da vaquinha.
  static const entradaAntesDoInicio = 'entradaAntesDoInicio';

  /// Data de entrada depois da saída da pessoa.
  static const entradaDepoisDaSaida = 'entradaDepoisDaSaida';

  /// Data de entrada depois do início do primeiro período pago (RF-17).
  static const entradaDepoisDePagamento = 'entradaDepoisDePagamento';

  /// Nome vazio.
  static const vazio = 'vazio';

  /// Nome com menos de 2 letras.
  static const curto = 'curto';

  /// Nome com mais de 60 caracteres.
  static const longo = 'longo';

  /// Nome digitado.
  final String nome;

  /// Telefone como foi digitado, com ou sem máscara.
  final String telefone;

  /// Desde quando a pessoa participa (RF-13, RF-17, RN-10).
  ///
  /// Ao adicionar, nulo = hoje; ao editar, nulo mantém a data gravada.
  final CalendarDate? entradaEm;

  /// Nome sem espaços nas pontas.
  String get nomeLimpo => nome.trim();

  /// Valida e devolve o telefone lido, ou os erros por campo.
  ({PhoneNumber? telefone, List<ErroCampo> erros}) validar() {
    final erros = <ErroCampo>[];
    final n = nomeLimpo;
    if (n.isEmpty) {
      erros.add(const ErroCampo(campoNome, vazio));
    } else if (n.length < 2) {
      erros.add(const ErroCampo(campoNome, curto));
    } else if (n.length > 60) {
      erros.add(const ErroCampo(campoNome, longo));
    }
    final erroTelefone = PhoneNumber.validar(telefone);
    if (erroTelefone != null) {
      erros.add(ErroCampo(campoTelefone, erroTelefone.name));
    }
    return (telefone: PhoneNumber.tryParse(telefone), erros: erros);
  }
}
