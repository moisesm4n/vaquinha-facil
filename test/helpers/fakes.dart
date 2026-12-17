import 'dart:async';

import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/calendar/clock.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/core/ids/gerador_id.dart';
import 'package:vaquinha_facil/core/money/money.dart';
import 'package:vaquinha_facil/core/phone/phone_number.dart';
import 'package:vaquinha_facil/features/cobranca/domain/gateways/cobranca_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/entities/tamanho_texto.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/arquivo_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/gateways/versao_gateway.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/backup_repository.dart';
import 'package:vaquinha_facil/features/configuracoes/domain/repositories/preferencias_repository.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/entities/pagamento.dart';
import 'package:vaquinha_facil/features/pagamentos/domain/repositories/pagamento_repository.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/gateways/contatos_gateway.dart';
import 'package:vaquinha_facil/features/participantes/domain/repositories/participante_repository.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/valor_vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/vaquinha.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/repositories/vaquinha_repository.dart';

/// Quarta-feira, 02/12/2026, 10h: o "hoje" dos testes de domínio.
final hojeDosTestes = CalendarDate(2026, 12, 2);

/// Relógio parado em [hojeDosTestes].
FixedClock relogio([CalendarDate? dia]) {
  final d = dia ?? hojeDosTestes;
  return FixedClock(DateTime(d.ano, d.mes, d.dia, 10));
}

/// Ids previsíveis: id-1, id-2...
final class IdsSequenciais implements GeradorId {
  var _n = 0;

  @override
  String novo() => 'id-${++_n}';
}

/// Telefone válido para os testes.
PhoneNumber telefone([String numero = '11987654321']) =>
    PhoneNumber.tryParse(numero)!;

/// Vaquinha de teste; sem recorrência, criada em 01/11/2026.
///
/// [valor] é por pessoa; [total], a dividir. Os dois valem desde o período 1.
Vaquinha vaquinhaDeTeste({
  String id = 'v1',
  String titulo = 'Oferta da igreja',
  CalendarDate? recorrencia,
  CalendarDate? finalizacao,
  CalendarDate? encerradaEm,
  CalendarDate? criacao,
  int? limite,
  Money? valor,
  Money? total,
  String? pix,
  int dias = 7,
}) => Vaquinha(
  id: id,
  titulo: titulo,
  dataRecorrencia: recorrencia,
  dataFinalizacao: finalizacao,
  encerradaEm: encerradaEm,
  limiteParticipantes: limite,
  valores: [
    if (valor != null)
      ValorVaquinha(aPartirDe: 1, modo: ModoValor.porPessoa, valor: valor)
    else if (total != null)
      ValorVaquinha(aPartirDe: 1, modo: ModoValor.total, valor: total),
  ],
  chavePix: pix,
  diasPorSemana: dias,
  dataCriacao: criacao ?? CalendarDate(2026, 11, 1),
  criadaEm: DateTime.utc(2026, 11, 1, 12),
);

/// Participante de teste, ativo desde 01/11/2026.
Participante participanteDeTeste({
  String id = 'p1',
  String vaquinhaId = 'v1',
  String nome = 'Maria Souza',
  String fone = '11987654321',
  CalendarDate? entrada,
  CalendarDate? saida,
}) => Participante(
  id: id,
  vaquinhaId: vaquinhaId,
  nome: nome,
  telefone: telefone(fone),
  entradaEm: entrada ?? CalendarDate(2026, 11, 1),
  saidaEm: saida,
);

/// Pagamento de teste.
///
/// [numero] nulo é pagamento de saldo, da vaquinha com valor (RN-21).
Pagamento pagamentoDeTeste({
  String id = 'g1',
  String participanteId = 'p1',
  int? numero = 1,
  CalendarDate? data,
  Money? valor,
  DateTime? registradoEm,
}) => Pagamento(
  id: id,
  participanteId: participanteId,
  numeroPeriodo: numero,
  dataPagamento: data ?? CalendarDate(2026, 11, 2),
  valor: valor,
  registradoEm: registradoEm ?? DateTime.utc(2026, 11, 2, 12),
);

/// Dados em memória compartilhados pelos repositórios falsos.
final class BancoFalso {
  final vaquinhas = <String, Vaquinha>{};
  final participantes = <String, Participante>{};
  final pagamentos = <String, Pagamento>{};
  final _mudou = StreamController<void>.broadcast(sync: true);

  late final vaquinhaRepo = VaquinhaRepositoryFalso(this);
  late final participanteRepo = ParticipanteRepositoryFalso(this);
  late final pagamentoRepo = PagamentoRepositoryFalso(this);

  /// Avisa os streams de que algo mudou.
  void avisar() => _mudou.add(null);

  /// Stream que relê [ler] a cada mudança.
  Stream<T> observar<T>(T Function() ler) async* {
    yield ler();
    yield* _mudou.stream.map((_) => ler());
  }

  /// Fecha os streams.
  Future<void> fechar() => _mudou.close();

  /// Guarda várias entidades de uma vez.
  void semear({
    List<Vaquinha> v = const [],
    List<Participante> p = const [],
    List<Pagamento> g = const [],
  }) {
    for (final x in v) {
      vaquinhas[x.id] = x;
    }
    for (final x in p) {
      participantes[x.id] = x;
    }
    for (final x in g) {
      pagamentos[x.id] = x;
    }
    avisar();
  }

  Iterable<Pagamento> pagamentosDaVaquinha(String id) => pagamentos.values
      .where((g) => participantes[g.participanteId]?.vaquinhaId == id);
}

class VaquinhaRepositoryFalso implements VaquinhaRepository {
  new(BancoFalso banco) : _b = banco;

  final BancoFalso _b;

  @override
  Stream<List<Vaquinha>> watchTodas() =>
      _b.observar(() => _b.vaquinhas.values.toList());

  @override
  Stream<Vaquinha?> watchPorId(String id) =>
      _b.observar(() => _b.vaquinhas[id]);

  @override
  Future<Vaquinha?> porId(String id) async => _b.vaquinhas[id];

  @override
  Future<void> salvar(Vaquinha vaquinha) async {
    _b.vaquinhas[vaquinha.id] = vaquinha;
    _b.avisar();
  }

  @override
  Future<void> excluir(String id) async {
    final dela = _b.participantes.values.where((p) => p.vaquinhaId == id);
    final ids = {for (final p in dela) p.id};
    _b.pagamentos.removeWhere((_, g) => ids.contains(g.participanteId));
    _b.participantes.removeWhere((k, _) => ids.contains(k));
    _b.vaquinhas.remove(id);
    _b.avisar();
  }

  @override
  Future<bool> temPagamentos(String id) async =>
      _b.pagamentosDaVaquinha(id).isNotEmpty;

  @override
  Future<int?> maiorPeriodoPago(String id) async {
    final numeros = _b
        .pagamentosDaVaquinha(id)
        .map((g) => g.numeroPeriodo)
        .whereType<int>();
    return numeros.isEmpty ? null : numeros.reduce((a, b) => a > b ? a : b);
  }
}

final class ParticipanteRepositoryFalso implements ParticipanteRepository {
  new(this._b);

  final BancoFalso _b;

  @override
  Stream<List<Participante>> watchDaVaquinha(String vaquinhaId) => _b.observar(
    () => _b.participantes.values
        .where((p) => p.vaquinhaId == vaquinhaId)
        .toList(),
  );

  @override
  Future<Participante?> porId(String id) async => _b.participantes[id];

  @override
  Future<int> contarAtivos(String vaquinhaId) async => _b.participantes.values
      .where((p) => p.vaquinhaId == vaquinhaId && p.ativo)
      .length;

  @override
  Future<Participante?> ativoComTelefone(
    String vaquinhaId,
    PhoneNumber telefone, {
    String? excetoId,
  }) async {
    for (final p in _b.participantes.values) {
      if (p.vaquinhaId == vaquinhaId &&
          p.ativo &&
          p.telefone == telefone &&
          p.id != excetoId) {
        return p;
      }
    }
    return null;
  }

  @override
  Future<void> salvar(Participante participante) async {
    _b.participantes[participante.id] = participante;
    _b.avisar();
  }

  @override
  Future<void> marcarSaida(String id, CalendarDate data) async {
    _b.participantes[id] = _b.participantes[id]!.copyWith(saidaEm: () => data);
    _b.avisar();
  }
}

class PagamentoRepositoryFalso implements PagamentoRepository {
  new(this._b);

  final BancoFalso _b;

  List<({Participante participante, Pagamento? pagamento})> _linhas(
    String vaquinhaId,
    Periodo periodo,
  ) => [
    for (final p in _b.participantes.values)
      if (p.vaquinhaId == vaquinhaId && p.participaDo(periodo))
        (
          participante: p,
          pagamento: _b.pagamentos.values
              .where(
                (g) =>
                    g.participanteId == p.id &&
                    g.numeroPeriodo == periodo.numero,
              )
              .firstOrNull,
        ),
  ];

  @override
  Stream<Map<String, ContagemPeriodo>> watchContagens(
    Map<String, Periodo> periodos,
  ) => _b.observar(
    () => {
      for (final MapEntry(key: id, value: periodo) in periodos.entries)
        id: (
          participantes: _linhas(id, periodo).length,
          pagos: _linhas(id, periodo).where((l) => l.pagamento != null).length,
          ultimoPagamento: _b
              .pagamentosDaVaquinha(id)
              .map((g) => g.registradoEm)
              .fold<DateTime?>(
                null,
                (m, d) => m == null || d.isAfter(m) ? d : m,
              ),
        ),
    },
  );

  @override
  Stream<Map<String, List<TotalPago>>> watchTotais(Set<String> vaquinhaIds) =>
      _b.observar(
        () => {
          for (final id in vaquinhaIds)
            id: [
              for (final p in _b.participantes.values)
                if (p.vaquinhaId == id)
                  (
                    participante: p,
                    total: _b.pagamentos.values
                        .where((g) => g.participanteId == p.id)
                        .fold(
                          Money.zero,
                          (s, g) => s + (g.valor ?? Money.zero),
                        ),
                    semValor: [
                      for (final g in _b.pagamentos.values)
                        if (g.participanteId == p.id && g.valor == null)
                          ?g.numeroPeriodo,
                    ],
                  ),
            ],
        },
      );

  @override
  Stream<List<ParticipanteComPagamentos>> watchPorParticipante(
    String vaquinhaId,
  ) => _b.observar(
    () => [
      for (final p in _b.participantes.values)
        if (p.vaquinhaId == vaquinhaId)
          (
            participante: p,
            pagamentos: [
              for (final g in _b.pagamentos.values)
                if (g.participanteId == p.id) g,
            ],
          ),
    ],
  );

  @override
  Future<List<Pagamento>> doParticipante(String participanteId) async => _b
      .pagamentos
      .values
      .where((g) => g.participanteId == participanteId)
      .toList();

  @override
  Future<Pagamento?> porId(String id) async => _b.pagamentos[id];

  @override
  Future<Pagamento?> doPeriodo(
    String participanteId,
    int numeroPeriodo,
  ) async => _b.pagamentos.values
      .where(
        (g) =>
            g.participanteId == participanteId &&
            g.numeroPeriodo == numeroPeriodo,
      )
      .firstOrNull;

  @override
  Future<Result<Pagamento>> inserir(Pagamento pagamento) async {
    final numero = pagamento.numeroPeriodo;
    final existente = numero == null
        ? null
        : await doPeriodo(pagamento.participanteId, numero);
    if (existente != null) return Falha(PagamentoJaExiste(existente.id));
    _b.pagamentos[pagamento.id] = pagamento;
    _b.avisar();
    return Sucesso(pagamento);
  }

  @override
  Future<void> atualizar(Pagamento pagamento) async {
    _b.pagamentos[pagamento.id] = pagamento;
    _b.avisar();
  }

  @override
  Future<void> remover(String id) async {
    _b.pagamentos.remove(id);
    _b.avisar();
  }
}

/// Gateway de cobrança que só anota o que recebeu.
final class CobrancaGatewayFalso implements CobrancaGateway {
  new({this.canal = CanalCobranca.whatsapp});

  final CanalCobranca canal;
  final enviados = <(PhoneNumber, String)>[];

  @override
  Future<CanalCobranca> enviar(PhoneNumber telefone, String mensagem) async {
    enviados.add((telefone, mensagem));
    return canal;
  }
}

/// Gateway de compartilhamento que só anota o texto.
final class CompartilhamentoGatewayFalso implements CompartilhamentoGateway {
  final textos = <String>[];

  @override
  Future<void> texto(String texto) async => textos.add(texto);
}

/// Preferências em memória, já com a apresentação vista.
final class PreferenciasRepositoryFalso implements PreferenciasRepository {
  new({this.tamanho = TamanhoTexto.normal, this.visto = true});

  TamanhoTexto tamanho;
  bool visto;

  @override
  Future<Preferencias> obter() async =>
      (tamanhoTexto: tamanho, onboardingVisto: visto);

  @override
  Future<void> salvarTamanhoTexto(TamanhoTexto tamanho) async =>
      this.tamanho = tamanho;

  @override
  Future<void> salvarOnboardingVisto({required bool visto}) async =>
      this.visto = visto;
}

/// Agenda falsa: devolve o [contato] e anota os pedidos de permissão.
final class ContatosGatewayFalso implements ContatosGateway {
  new({this.contato, this.acesso = false, this.negar = false});

  ContatoDaAgenda? contato;
  bool acesso;
  bool negar;
  int pedidos = 0;

  @override
  Future<bool> temAcesso() async => acesso;

  @override
  Future<ContatoDaAgenda?> escolher() async {
    pedidos++;
    if (negar) throw const AcessoContatosNegado();
    acesso = true;
    return contato;
  }
}

/// Arquivos falsos: anota o que foi salvo e devolve o [aberto].
final class ArquivoGatewayFalso implements ArquivoGateway {
  new({this.aberto, this.aceitarSalvar = true});

  ArquivoLido? aberto;

  /// O que [salvar] devolve: falso simula a folha fechada.
  bool aceitarSalvar;
  final salvos = <ArquivoLido>[];

  @override
  Future<bool> salvar(String nome, String conteudo) async {
    salvos.add((nome: nome, conteudo: conteudo));
    return aceitarSalvar;
  }

  @override
  Future<ArquivoLido?> abrir() async => aberto;
}

/// Cópia falsa: aceita só o texto "copia-valida".
final class BackupRepositoryFalso implements BackupRepository {
  static const valida = 'copia-valida';
  final restaurados = <String>[];

  @override
  Future<String> exportarJson(DateTime agora) async => valida;

  @override
  ResumoCopia ler(String json) {
    if (json != valida) throw const CopiaInvalida();
    return (
      exportadaEm: DateTime.utc(2026, 12, 1, 15),
      vaquinhas: 2,
      participantes: 5,
      pagamentos: 7,
    );
  }

  @override
  Future<void> restaurarJson(String json) async {
    ler(json);
    restaurados.add(json);
  }
}

/// Versão fixa do app nos testes.
final class VersaoGatewayFalso implements VersaoGateway {
  @override
  Future<String> versao() async => '1.0.0';
}
