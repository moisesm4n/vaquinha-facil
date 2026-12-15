import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vaquinha_facil/app/router.dart';
import 'package:vaquinha_facil/core/calendar/calendar_date.dart';

import '../helpers/di_falso.dart';
import '../helpers/fakes.dart';

CalendarDate d(int a, int m, int dia) => CalendarDate(a, m, dia);

/// Jornadas das HUs da fase 3 nas telas reais, sobre repositórios falsos.
void main() {
  late BancoFalso banco;
  setUp(() async => banco = await configurarComFakes());
  tearDown(() => banco.fechar());

  Future<void> abrir(WidgetTester tester, [String local = '/']) async {
    tester.view
      ..physicalSize = const Size(412, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = criarRouter(
      onboardingVisto: () => true,
      localInicial: local,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appDeTeste(router));
    await tester.pumpAndSettle();
  }

  Future<void> digitar(WidgetTester tester, int campo, String texto) async {
    await tester.enterText(find.byType(TextField).at(campo), texto);
    await tester.pump();
  }

  Future<void> tocar(WidgetTester tester, String texto) async {
    // Só rola se precisar: rolar à toa esconde a barra superior.
    if (find.text(texto).hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(find.text(texto).last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(texto).last);
    await tester.pumpAndSettle();
  }

  group('HU-01 Criar vaquinha semanal', () {
    testWidgets('só o título é obrigatório e a vaquinha aparece na lista', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, 'Criar minha primeira vaquinha');
      expect(find.text('Nova vaquinha'), findsOneWidget);

      await tocar(tester, 'Salvar vaquinha');
      expect(find.text('Digite um nome para a vaquinha'), findsOneWidget);
      expect(banco.vaquinhas, isEmpty);

      await digitar(tester, 0, 'Oferta da igreja');
      await tocar(tester, 'Salvar vaquinha');
      expect(find.text('Minhas vaquinhas'), findsOneWidget);
      expect(find.text('Oferta da igreja'), findsOneWidget);
      expect(find.text('Semana de 02/12 a 08/12'), findsOneWidget);
      expect(find.text('Vaquinha salva.'), findsOneWidget);
      expect(find.text('Nova vaquinha'), findsOneWidget);
    });

    testWidgets('semana de 5 dias: de quarta a domingo (RN-02)', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, 'Criar minha primeira vaquinha');
      await digitar(tester, 0, 'Lanche do time');
      expect(
        find.text('A cada 7 dias começa uma nova semana de pagamento.'),
        findsOneWidget,
      );
      await tocar(tester, '5 dias');
      expect(
        find.text(
          'Cada semana tem 5 dias, como de segunda a sexta. A próxima '
          'começa 7 dias depois.',
        ),
        findsOneWidget,
      );
      await tocar(tester, 'Salvar vaquinha');
      expect(banco.vaquinhas.values.single.diasPorSemana, 5);
      expect(find.text('Semana de 02/12 a 06/12'), findsOneWidget);
    });

    testWidgets('fim antes da recorrência mostra o erro (HU-01.5)', (
      tester,
    ) async {
      banco.semear(
        v: [
          vaquinhaDeTeste(
            recorrencia: d(2026, 12, 2),
            finalizacao: d(2026, 12, 20),
          ),
        ],
      );
      await abrir(tester, '/vaquinhas/v1/editar');
      await tocar(tester, '02/12/2026');
      await tester.tap(find.text('10'));
      await tocar(tester, 'OK');
      await tocar(tester, '20/12/2026');
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      await tester.tap(find.text('25'));
      await tocar(tester, 'OK');
      await tocar(tester, 'Salvar vaquinha');
      expect(
        find.text('A data de fim deve ser depois do início'),
        findsOneWidget,
      );
    });
  });

  testWidgets('HU-02 vaquinha única sem navegação entre semanas', (
    tester,
  ) async {
    await abrir(tester, '/vaquinhas/nova');
    await digitar(tester, 0, 'Presente da professora');
    await tocar(tester, 'Uma vez só');
    expect(find.text('Primeira semana começa em'), findsNothing);
    await tocar(tester, 'Salvar vaquinha');
    expect(banco.vaquinhas.values.single.dataRecorrencia, isNull);

    await abrir(tester, '/vaquinhas/id-1');
    expect(find.text('Período único'), findsOneWidget);
    expect(find.text('Semana anterior'), findsNothing);
    expect(find.text('Ninguém na vaquinha ainda'), findsOneWidget);
  });

  group('HU-03 Cadastrar participante', () {
    testWidgets('aparece na lista com o telefone formatado', (tester) async {
      banco.semear(v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 30))]);
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, 'Adicionar participante');
      expect(find.text('Participa desde'), findsOneWidget);

      await digitar(tester, 1, '1198765');
      await tocar(tester, 'Salvar participante');
      expect(find.text('Telefone incompleto. Inclua o DDD.'), findsOneWidget);
      expect(find.text('Digite o nome da pessoa'), findsOneWidget);

      await digitar(tester, 0, 'Maria Souza');
      await digitar(tester, 1, '11987654321');
      await tocar(tester, 'Salvar participante');
      expect(find.text('Participante adicionado.'), findsOneWidget);
      expect(find.text('Maria Souza'), findsOneWidget);
      expect(find.text('(11) 98765-4321'), findsOneWidget);
      expect(find.text('Falta pagar (1)'), findsOneWidget);
    });

    testWidgets('limite atingido: diálogo e o formulário não abre', (
      tester,
    ) async {
      banco.semear(
        v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 30), limite: 1)],
        p: [participanteDeTeste()],
      );
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, 'Adicionar participante');
      expect(
        find.text('Esta vaquinha já tem 1 participantes, o limite máximo.'),
        findsOneWidget,
      );
      await tocar(tester, 'Entendi');
      expect(find.text('Salvar participante'), findsNothing);

      await tocar(tester, 'Adicionar participante');
      await tocar(tester, 'Mudar o limite');
      expect(find.text('Editar vaquinha'), findsOneWidget);
    });

    testWidgets('telefone repetido pergunta antes de gravar (RF-19)', (
      tester,
    ) async {
      banco.semear(
        v: [vaquinhaDeTeste()],
        p: [participanteDeTeste(nome: 'Ana')],
      );
      await abrir(tester, '/vaquinhas/v1/participantes/novo');
      await digitar(tester, 0, 'Maria');
      await digitar(tester, 1, '11987654321');
      await tocar(tester, 'Salvar participante');
      expect(find.text('Telefone já cadastrado'), findsOneWidget);
      await tocar(tester, 'Cadastrar mesmo assim');
      expect(banco.participantes, hasLength(2));
    });
  });

  testWidgets('HU-09 remover participante pelo histórico', (tester) async {
    banco.semear(
      v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
      p: [participanteDeTeste()],
      g: [pagamentoDeTeste(numero: 4, data: d(2026, 11, 25))],
    );
    await abrir(tester, '/vaquinhas/v1');
    await tocar(tester, 'Maria Souza');
    expect(find.text('Participa desde 01/11/2026'), findsOneWidget);
    expect(find.text('Pago em 25/11/2026'), findsOneWidget);
    await tocar(tester, 'Editar');
    await tocar(tester, 'Remover da vaquinha');
    expect(find.text('Remover Maria Souza da vaquinha?'), findsOneWidget);
    await tocar(tester, 'Remover');
    expect(banco.participantes['p1']!.saidaEm, hojeDosTestes);
    expect(find.text('Saiu em 02/12/2026'), findsOneWidget);
  });

  testWidgets('HU-10 apagar a vaquinha volta ao Início', (tester) async {
    banco.semear(v: [vaquinhaDeTeste()]);
    await abrir(tester, '/vaquinhas/v1');
    await tocar(tester, 'Editar');
    await tocar(tester, 'Apagar vaquinha');
    expect(
      find.text('Apagar a vaquinha Oferta da igreja e todos os pagamentos?'),
      findsOneWidget,
    );
    expect(find.text('Isso não pode ser desfeito.'), findsOneWidget);
    await tocar(tester, 'Apagar');
    expect(find.text('Você ainda não tem vaquinhas'), findsOneWidget);
    expect(banco.vaquinhas, isEmpty);
  });

  group('HU-11 Editar vaquinha e participante', () {
    testWidgets('com pagamentos, a data de início fica bloqueada', (
      tester,
    ) async {
      banco.semear(
        v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
        p: [participanteDeTeste()],
        g: [pagamentoDeTeste()],
      );
      await abrir(tester, '/vaquinhas/v1/editar');
      expect(
        find.text(
          'Não dá para mudar a data de início porque já há pagamentos '
          'marcados.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.lock_rounded), findsWidgets);
      // O tamanho da semana segue livre: muda o fim, não os números.
      await tocar(tester, '5 dias');
      await tocar(tester, 'Salvar vaquinha');
      expect(banco.vaquinhas['v1']!.diasPorSemana, 5);
    });

    testWidgets('limite menor que os ativos mostra o erro', (tester) async {
      banco.semear(
        v: [vaquinhaDeTeste()],
        p: [
          participanteDeTeste(),
          participanteDeTeste(id: 'p2', fone: '11912345678'),
        ],
      );
      await abrir(tester, '/vaquinhas/v1/editar');
      await digitar(tester, 1, '1');
      await tocar(tester, 'Salvar vaquinha');
      expect(
        find.text(
          'O limite não pode ser menor que 2, o número de participantes '
          'de hoje',
        ),
        findsOneWidget,
      );
    });

    testWidgets('editar título volta ao detalhe com os dados novos', (
      tester,
    ) async {
      banco.semear(v: [vaquinhaDeTeste()]);
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, 'Editar');
      await digitar(tester, 0, 'Rateio do churrasco');
      await tocar(tester, 'Salvar vaquinha');
      expect(find.text('Alterações salvas.'), findsOneWidget);
      expect(find.text('Rateio do churrasco'), findsOneWidget);
    });

    testWidgets('corrigir o telefone de Maria', (tester) async {
      banco.semear(v: [vaquinhaDeTeste()], p: [participanteDeTeste()]);
      await abrir(tester, '/vaquinhas/v1/participantes/p1/editar');
      expect(find.text('Participa desde'), findsOneWidget);
      expect(
        find.text('A pessoa deve as semanas a partir desta data.'),
        findsOneWidget,
      );
      await digitar(tester, 1, '11912345678');
      await tocar(tester, 'Salvar participante');
      expect(banco.participantes['p1']!.telefone.formatado, '(11) 91234-5678');
      expect(banco.participantes['p1']!.entradaEm, d(2026, 11, 1));
    });

    testWidgets('com semana paga, a entrada vai até o início dela (RF-17)', (
      tester,
    ) async {
      banco.semear(
        v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
        p: [participanteDeTeste(entrada: d(2026, 11, 10))],
        g: [pagamentoDeTeste(numero: 3)],
      );
      await abrir(tester, '/vaquinhas/v1/participantes/p1/editar');
      expect(
        find.text(
          'Já há pagamento da semana que começa em 16/11/2026, então a data '
          'vai até esse dia.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('10/11/2026'), findsWidgets);
    });

    testWidgets('sair com alterações pergunta "Sair sem salvar?"', (
      tester,
    ) async {
      banco.semear(v: [vaquinhaDeTeste()]);
      await abrir(tester, '/vaquinhas/v1');
      await tocar(tester, 'Editar');
      await digitar(tester, 0, 'Outro nome');
      await tocar(tester, 'Voltar');
      expect(find.text('Sair sem salvar?'), findsOneWidget);
      await tocar(tester, 'Continuar editando');
      expect(find.text('Editar vaquinha'), findsOneWidget);
      await tocar(tester, 'Voltar');
      await tocar(tester, 'Sair sem salvar');
      expect(find.text('Oferta da igreja'), findsOneWidget);
      expect(banco.vaquinhas['v1']!.titulo, 'Oferta da igreja');
    });
  });

  group('Detalhe da vaquinha', () {
    testWidgets('navega entre semanas e mostra atrasados (RF-29)', (
      tester,
    ) async {
      banco.semear(
        v: [vaquinhaDeTeste(recorrencia: d(2026, 11, 2))],
        p: [participanteDeTeste()],
        g: [pagamentoDeTeste(numero: 5, data: d(2026, 12, 1))],
      );
      await abrir(tester, '/vaquinhas/v1');
      expect(find.text('Semana de 30/11 a 06/12'), findsOneWidget);
      expect(find.text('Já pagaram (1)'), findsOneWidget);
      expect(find.text('Todos pagaram esta semana'), findsOneWidget);

      await tocar(tester, 'Semana anterior');
      expect(find.text('Semana de 23/11 a 29/11'), findsOneWidget);
      expect(find.text('Semana passada'), findsOneWidget);
      expect(find.text('Atrasado'), findsOneWidget);

      await tocar(tester, 'Voltar para esta semana');
      expect(find.text('Semana de 30/11 a 06/12'), findsOneWidget);
    });

    testWidgets('encerrada: aviso e reabrir pedindo novo fim (RN-14)', (
      tester,
    ) async {
      banco.semear(v: [vaquinhaDeTeste(finalizacao: d(2026, 11, 30))]);
      await abrir(tester, '/vaquinhas/v1');
      expect(
        find.textContaining('Esta vaquinha foi encerrada em 30/11/2026'),
        findsOneWidget,
      );
      await tocar(tester, 'Reabrir vaquinha');
      expect(find.text('A data de fim já passou'), findsOneWidget);
      await tocar(tester, 'Ficar sem data de fim');
      expect(find.text('Vaquinha reaberta.'), findsOneWidget);
      expect(banco.vaquinhas['v1']!.dataFinalizacao, isNull);
      expect(find.text('Adicionar participante'), findsOneWidget);
    });

    testWidgets('Início mostra encerradas sob demanda', (tester) async {
      banco.semear(
        v: [
          vaquinhaDeTeste(),
          vaquinhaDeTeste(
            id: 'v2',
            titulo: 'Bolão',
            encerradaEm: d(2026, 11, 1),
          ),
        ],
      );
      await abrir(tester);
      expect(find.text('Bolão'), findsNothing);
      await tocar(tester, 'Mostrar encerradas (1)');
      expect(find.text('Bolão'), findsOneWidget);
      await tocar(tester, 'Bolão');
      expect(find.text('Reabrir vaquinha'), findsOneWidget);
    });
  });
}
