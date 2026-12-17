import 'package:flutter_test/flutter_test.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';
import 'package:vaquinha_facil/core/errors/failure.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/obter_participante.dart';
import 'package:vaquinha_facil/features/participantes/domain/usecases/verificar_adicao_participante.dart';
import 'package:vaquinha_facil/features/vaquinhas/domain/usecases/obter_vaquinha.dart';

import '../../../helpers/fakes.dart';

void main() {
  late BancoFalso banco;
  setUp(() => banco = BancoFalso());
  tearDown(() => banco.fechar());

  test('ObterVaquinha diz se a recorrência está travada (RN-05)', () async {
    banco.semear(v: [vaquinhaDeTeste()], p: [participanteDeTeste()]);
    final obter = ObterVaquinha(banco.vaquinhaRepo);
    expect((await obter('v1')).valorOuNulo!.recorrenciaBloqueada, isFalse);
    banco.semear(g: [pagamentoDeTeste()]);
    expect((await obter('v1')).valorOuNulo!.recorrenciaBloqueada, isTrue);
    expect((await obter('x')).falhaOuNula, isA<NaoEncontrado>());
  });

  test('ObterParticipante', () async {
    banco.semear(
      v: [vaquinhaDeTeste(recorrencia: CalendarDate(2026, 11, 2))],
      p: [participanteDeTeste()],
      g: [pagamentoDeTeste()],
    );
    final obter = ObterParticipante(
      banco.participanteRepo,
      banco.vaquinhaRepo,
      banco.pagamentoRepo,
      relogio(),
    );
    final (:participante, :limites) = (await obter('p1')).valorOuNulo!;
    expect(participante.nome, 'Maria Souza');
    expect(limites.minima, CalendarDate(2026, 11, 1));
    expect(limites.maxima, limites.ultimoDiaPago);
    expect((await obter('x')).falhaOuNula, isA<NaoEncontrado>());
  });

  group('VerificarAdicaoParticipante (HU-03)', () {
    VerificarAdicaoParticipante verificar() => VerificarAdicaoParticipante(
      banco.vaquinhaRepo,
      banco.participanteRepo,
      relogio(),
    );

    test('aceita enquanto há vaga', () async {
      banco.semear(v: [vaquinhaDeTeste(limite: 2)], p: [participanteDeTeste()]);
      expect((await verificar()('v1')).valorOuNulo!.id, 'v1');
    });

    test('limite atingido, encerrada ou inexistente', () async {
      banco.semear(v: [vaquinhaDeTeste(limite: 1)], p: [participanteDeTeste()]);
      expect(
        ((await verificar()('v1')).falhaOuNula! as LimiteAtingido).limite,
        1,
      );
      banco.semear(
        v: [vaquinhaDeTeste(encerradaEm: CalendarDate(2026, 12, 1))],
      );
      expect((await verificar()('v1')).falhaOuNula, isA<VaquinhaEncerrada>());
      expect((await verificar()('x')).falhaOuNula, isA<NaoEncontrado>());
    });
  });
}
