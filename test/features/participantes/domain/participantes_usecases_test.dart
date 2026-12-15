import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/core/errors/result.dart';
import 'package:vaquinha_facil/features/participantes/domain/entities/formulario_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/adicionar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/editar_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/remover_participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/entities/periodo.dart';

import '../../../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

const maria = FormularioParticipante(
  nome: ' Maria ',
  telefone: '(11) 98765-4321',
);

void main() {
  late BancoFalso banco;
  setUp(() => banco = BancoFalso());
  tearDown(() => banco.fechar());

  group('Participante.participaDo (RN-09, RN-10)', () {
    final semana = Periodo(2, d(2026, 11, 9), d(2026, 11, 15));

    test('entrou até o fim e não saiu antes do início', () {
      expect(
        participanteDeTeste(entrada: d(2026, 11, 15)).participaDo(semana),
        isTrue,
      );
      expect(
        participanteDeTeste(entrada: d(2026, 11, 16)).participaDo(semana),
        isFalse,
      );
      expect(
        participanteDeTeste(saida: d(2026, 11, 9)).participaDo(semana),
        isTrue,
      );
      expect(
        participanteDeTeste(saida: d(2026, 11, 8)).participaDo(semana),
        isFalse,
      );
    });

    test('período sem fim aceita qualquer entrada', () {
      final unico = Periodo(1, d(2026, 11, 1), null);
      expect(
        participanteDeTeste(entrada: d(2030, 1, 1)).participaDo(unico),
        isTrue,
      );
    });

    test('toString não expõe nome nem telefone (RNF-21)', () {
      expect(participanteDeTeste().toString(), isNot(contains('Maria')));
    });
  });

  group('AdicionarParticipante', () {
    AdicionarParticipante adicionar() => AdicionarParticipante(
      banco.vaquinhaRepo,
      banco.participanteRepo,
      relogio(),
      IdsSequenciais(),
    );

    test('grava com nome limpo, E.164 e entrada hoje', () async {
      banco.semear(v: [vaquinhaDeTeste()]);
      final p = (await adicionar()('v1', maria)).valorOuNulo!;
      expect(p.nome, 'Maria');
      expect(p.telefone.e164, '+5511987654321');
      expect(p.entradaEm, hojeDosTestes);
      expect(banco.participantes['id-1'], p);
    });

    test('valida nome e telefone (RF-13, RF-14)', () async {
      banco.semear(v: [vaquinhaDeTeste()]);
      final r = await adicionar()(
        'v1',
        const FormularioParticipante(nome: 'A', telefone: '1198765'),
      );
      final v = r.falhaOuNula! as Validacao;
      expect(v.codigosDe(FormularioParticipante.campoNome), [
        FormularioParticipante.curto,
      ]);
      expect(v.codigosDe(FormularioParticipante.campoTelefone), ['incompleto']);

      for (final (nome, codigo) in [
        ('', FormularioParticipante.vazio),
        ('x' * 61, FormularioParticipante.longo),
      ]) {
        final r2 = await adicionar()(
          'v1',
          FormularioParticipante(nome: nome, telefone: '10 98765-4321'),
        );
        final v2 = r2.falhaOuNula! as Validacao;
        expect(v2.codigosDe(FormularioParticipante.campoNome), [codigo]);
        expect(v2.codigosDe(FormularioParticipante.campoTelefone), [
          'invalido',
        ]);
      }
    });

    test('entrada anterior a hoje, para vaquinha já em andamento', () async {
      banco.semear(v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))]);
      final r = await adicionar()(
        'v1',
        FormularioParticipante(
          nome: 'Maria',
          telefone: '11987654321',
          entradaEm: d(2026, 11, 2),
        ),
      );
      expect(r.valorOuNulo!.entradaEm, d(2026, 11, 2));
    });

    test('entrada futura ou antes do início da vaquinha', () async {
      // Criada em 01/11, primeira semana em 25/10: o início é 25/10.
      banco.semear(v: [vaquinhaDeTeste(recorrencia: d(2026, 10, 25))]);
      Future<ErroCampo> erro(CalendarDate entrada) async {
        final r = await adicionar()(
          'v1',
          FormularioParticipante(
            nome: 'Maria',
            telefone: '11987654321',
            entradaEm: entrada,
          ),
        );
        return (r.falhaOuNula! as Validacao).erros.single;
      }

      final futura = await erro(d(2026, 12, 3));
      expect(futura.campo, FormularioParticipante.campoEntrada);
      expect(futura.codigo, FormularioParticipante.entradaFutura);
      expect(futura.dataMinima, hojeDosTestes);

      final antes = await erro(d(2026, 10, 24));
      expect(antes.codigo, FormularioParticipante.entradaAntesDoInicio);
      expect(antes.dataMinima, d(2026, 10, 25));

      final ok = await adicionar()(
        'v1',
        FormularioParticipante(
          nome: 'Maria',
          telefone: '11987654321',
          entradaEm: d(2026, 10, 25),
        ),
      );
      expect(ok, isA<Sucesso<Object?>>());
    });

    test('limite conta só ativos (RF-16, RN-07)', () async {
      banco.semear(
        v: [vaquinhaDeTeste(limite: 1)],
        p: [participanteDeTeste(id: 'p0', saida: d(2026, 11, 20))],
      );
      expect(await adicionar()('v1', maria), isA<Sucesso<Object?>>());
      final cheio = await adicionar()(
        'v1',
        const FormularioParticipante(nome: 'João', telefone: '11912345678'),
      );
      expect((cheio.falhaOuNula! as LimiteAtingido).limite, 1);
    });

    test('vaquinha encerrada não aceita participantes (RN-14)', () async {
      banco.semear(v: [vaquinhaDeTeste(encerradaEm: d(2026, 12, 1))]);
      expect(
        (await adicionar()('v1', maria)).falhaOuNula,
        isA<VaquinhaEncerrada>(),
      );
      expect((await adicionar()('x', maria)).falhaOuNula, isA<NaoEncontrado>());
    });

    test('telefone repetido avisa e grava com a confirmação (RF-19)', () async {
      banco.semear(
        v: [vaquinhaDeTeste()],
        p: [participanteDeTeste(id: 'p0', nome: 'Ana')],
      );
      final aviso = await adicionar()('v1', maria);
      expect((aviso.falhaOuNula! as TelefoneDuplicado).nome, 'Ana');
      final ok = await adicionar()('v1', maria, confirmarDuplicado: true);
      expect(ok, isA<Sucesso<Object?>>());
    });

    test('telefone de quem saiu ou de outra vaquinha não conta', () async {
      banco.semear(
        v: [vaquinhaDeTeste()],
        p: [
          participanteDeTeste(id: 'p0', saida: d(2026, 11, 20)),
          participanteDeTeste(id: 'p9', vaquinhaId: 'v2'),
        ],
      );
      expect(await adicionar()('v1', maria), isA<Sucesso<Object?>>());
    });
  });

  group('EditarParticipante', () {
    EditarParticipante editar() => EditarParticipante(
      banco.participanteRepo,
      banco.vaquinhaRepo,
      banco.pagamentoRepo,
      relogio(),
    );

    test('troca nome e telefone', () async {
      banco.semear(v: [vaquinhaDeTeste()], p: [participanteDeTeste()]);
      final p = (await editar()(
        'p1',
        const FormularioParticipante(
          nome: 'Maria S.',
          telefone: '21 3456-7890',
        ),
      )).valorOuNulo!;
      expect(p.nome, 'Maria S.');
      expect(p.telefone.e164, '+552134567890');
      expect(p.entradaEm, d(2026, 11, 1));
    });

    test('o próprio telefone não é duplicado; o de outro avisa', () async {
      banco.semear(
        v: [vaquinhaDeTeste()],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', nome: 'João', fone: '11912345678'),
        ],
      );
      expect(await editar()('p1', maria), isA<Sucesso<Object?>>());
      final aviso = await editar()(
        'p1',
        const FormularioParticipante(nome: 'Maria', telefone: '11912345678'),
      );
      expect((aviso.falhaOuNula! as TelefoneDuplicado).nome, 'João');
      final ok = await editar()(
        'p1',
        const FormularioParticipante(nome: 'Maria', telefone: '11912345678'),
        confirmarDuplicado: true,
      );
      expect(ok, isA<Sucesso<Object?>>());
    });

    group('data de entrada (RF-17, RN-10)', () {
      // Semanas desde 02/11; a semana 3 (16/11 a 22/11) está paga.
      setUp(() {
        banco.semear(
          v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
          p: [participanteDeTeste(entrada: d(2026, 11, 10))],
          g: [pagamentoDeTeste(numero: 3)],
        );
      });

      Future<ErroCampo?> entrar(CalendarDate entrada) async {
        final r = await editar()(
          'p1',
          FormularioParticipante(
            nome: 'Maria Souza',
            telefone: '11987654321',
            entradaEm: entrada,
          ),
        );
        return switch (r) {
          Falha(failure: Validacao(:final erros)) => erros.single,
          _ => null,
        };
      }

      test('muda para antes ou até o início da semana paga', () async {
        expect(await entrar(d(2026, 11, 2)), isNull);
        expect(banco.participantes['p1']!.entradaEm, d(2026, 11, 2));
        expect(await entrar(d(2026, 11, 16)), isNull);
        expect(banco.participantes['p1']!.entradaEm, d(2026, 11, 16));
      });

      test('depois do início da semana paga é bloqueada', () async {
        final erro = await entrar(d(2026, 11, 17));
        expect(erro!.codigo, FormularioParticipante.entradaDepoisDePagamento);
        expect(erro.dataMaxima, d(2026, 11, 16));
        expect(banco.participantes['p1']!.entradaEm, d(2026, 11, 10));
      });

      test(
        'não passa da saída nem de hoje, nem vem antes da vaquinha',
        () async {
          banco.semear(
            p: [
              participanteDeTeste(
                entrada: d(2026, 11, 3),
                saida: d(2026, 11, 5),
              ),
            ],
          );
          banco.pagamentos.clear();
          final saida = await entrar(d(2026, 11, 6));
          expect(saida!.codigo, FormularioParticipante.entradaDepoisDaSaida);
          expect(saida.dataMaxima, d(2026, 11, 5));
          final futura = await entrar(d(2026, 12, 3));
          expect(futura!.codigo, FormularioParticipante.entradaFutura);
          final antes = await entrar(d(2026, 10, 31));
          expect(antes!.codigo, FormularioParticipante.entradaAntesDoInicio);
          expect(antes.dataMinima, d(2026, 11, 1));
        },
      );

      test('sem data no formulário, mantém a gravada', () async {
        final r = await editar()('p1', maria);
        expect(r.valorOuNulo!.entradaEm, d(2026, 11, 10));
      });
    });

    test('valida e acusa participante inexistente', () async {
      banco.semear(p: [participanteDeTeste()]);
      final r = await editar()(
        'p1',
        const FormularioParticipante(nome: '', telefone: ''),
      );
      expect((r.falhaOuNula! as Validacao).erros, hasLength(2));
      expect((await editar()('x', maria)).falhaOuNula, isA<NaoEncontrado>());
    });
  });

  group('RemoverParticipante', () {
    RemoverParticipante remover() =>
        RemoverParticipante(banco.participanteRepo, relogio());

    test('grava a saída hoje e mantém pagamentos (RN-09)', () async {
      banco.semear(p: [participanteDeTeste()], g: [pagamentoDeTeste()]);
      expect(await remover()('p1'), isA<Sucesso<void>>());
      expect(banco.participantes['p1']!.saidaEm, hojeDosTestes);
      expect(banco.pagamentos, hasLength(1));
    });

    test('quem já saiu mantém a data original', () async {
      banco.semear(p: [participanteDeTeste(saida: d(2026, 11, 20))]);
      await remover()('p1');
      expect(banco.participantes['p1']!.saidaEm, d(2026, 11, 20));
      expect((await remover()('x')).falhaOuNula, isA<NaoEncontrado>());
    });
  });
}
