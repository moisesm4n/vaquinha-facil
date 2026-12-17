# Vaquinha Fácil — Software Design Document (SDD)

2026-12-01 · Moises Martins

## 1. Visão geral

O Vaquinha Fácil será um app Flutter só para Android, offline-first, com banco SQLite local, Clean Architecture em três camadas e estado gerenciado por Bloc. Este SDD descreve como construir o que o Documento de Requisitos pede e o que o Documento de Design desenha.

**Documentos de referência.**

- [Documento de Requisitos](requisitos.md): RF-01 a RF-37, RN-01 a RN-19, RNF-01 a RNF-28, HU-01 a HU-11.

- [Documento de Design (UX/UI)](design.md): telas, design system, microcopy e tokens.

**Decisões-chave.**

| ID    | Decisão                                                                                                           | Motivo                                                                                                                                                                                        | Alternativa descartada                                                          |
|-------|-------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------|
| AD-01 | Banco SQLite local via Drift, sem backend remoto (confirmado).                                                    | P-01 e P-02: só o organizador usa o app e os dados ficam no aparelho; consultas relacionais por período; streams reativas; migrações tipadas (RNF-18).                                        | Firebase (exige conta e internet); Hive/Isar (fracos em consultas relacionais). |
| AD-02 | Períodos calculados, não armazenados. O pagamento guarda só `numeroPeriodo` (sem valor na vaquinha) ou nada (com valor: o saldo decide os períodos, RN-21). | RN-02 e RN-03 tornam o período uma função pura das datas; evita sincronizar tabelas de período. RN-05 trava a data de recorrência quando há pagamentos, então o número nunca muda de sentido. | Tabela de períodos gerada por job.                                              |
| AD-03 | Clean Architecture com camadas domain, data e presentation, organizadas por feature.                              | Domínio puro em Dart, testável sem Flutter (RNF-27); troca futura do armazenamento por backend (roadmap v2.0) sem mexer no domínio.                                                           | MVC simples (mistura regra com UI).                                             |
| AD-04 | flutter_bloc: Cubit para telas simples, Bloc para telas com eventos concorrentes.                                 | Escolha confirmada pelo time: estados explícitos e testáveis com bloc_test.                                                                                                                   | Riverpod.                                                                       |
| AD-05 | Datas de calendário gravadas como texto ISO `AAAA-MM-DD`; instantes como inteiro UTC em milissegundos.            | RN-17: comparação por dia, sem erro de fuso horário.                                                                                                                                          | DateTime único para tudo.                                                       |
| AD-06 | Cobrança por deep link `https://wa.me/<número>?text=<mensagem>`, com fallback para o compartilhamento do Android. | P-05: sem API paga e sem permissões extras.                                                                                                                                                   | WhatsApp Business API.                                                          |

## 2. Stack tecnológica e dependências

A base é Flutter estável com Dart 3, mais 15 pacotes de produção. As versões exatas ficam travadas no `pubspec.lock` na criação do projeto, sempre na última versão estável compatível.

| Pacote                           | Uso                                                                                   | Camada               |
|----------------------------------|---------------------------------------------------------------------------------------|----------------------|
| `flutter_bloc`                   | Cubits e Blocs, `BlocBuilder`, `BlocListener`                                         | presentation         |
| `equatable`                      | Igualdade de estados e entidades                                                      | domain, presentation |
| `drift` + `drift_flutter`        | SQLite tipado, consultas reativas (`watch`), migrações                                | data                 |
| `go_router`                      | Rotas declarativas e parâmetros (`/vaquinhas/:id`)                                    | presentation         |
| `get_it`                         | Injeção de dependências (composition root em `main.dart`)                             | app                  |
| `intl` + `flutter_localizations` | Textos em ARB (RNF-28), datas dd/mm/aaaa e moeda R\$                                  | presentation         |
| `url_launcher`                   | Abrir `wa.me` para cobrança (RF-32)                                                   | data (gateway)       |
| `share_plus`                     | Compartilhar relatório e fallback de cobrança (RF-31, RF-32); exportar backup (RF-35) | data (gateway)       |
| `flutter_contacts`               | Escolher contato da agenda (RF-15)                                                    | data (gateway)       |
| `file_picker`                    | Escolher arquivo de backup para restaurar (RF-35)                                     | data (gateway)       |
| `shared_preferences`             | Preferências: tamanho de texto, onboarding visto (RF-36, RF-37)                       | data                 |
| `package_info_plus`              | Versão instalada em "Sobre o app" (Design 5.10)                                       | data (gateway)       |
| `uuid`                           | Identificadores das entidades                                                         | domain               |

**Desenvolvimento e testes.** `drift_dev` e `build_runner` (geração de código do banco), `bloc_test`, `mocktail`, `integration_test`, `very_good_analysis` (lint estrito), `flutter_launcher_icons`.

**Fora da v1.0.** `firebase_crashlytics` não é adotado: o app segue sem rede e sem coleta de dados. A taxa de sessões sem falha (RNF-19) é acompanhada pelo Android vitals do Play Console. O `ErrorReporter` (seção 10.2) permite adotá-lo depois sem mudar o domínio.

## 3. Arquitetura

O app segue Clean Architecture: a apresentação chama casos de uso do domínio, e a camada de dados implementa as interfaces que o domínio declara. As setas apontam no sentido da dependência.

![arquitetura · 3 camadas do app e o aparelho](img/sdd-arquitetura.png)

*Figura: arquitetura · 3 camadas do app e o aparelho*

O `app/di.dart` é o composition root: registra as implementações da camada de dados no `get_it` e entrega os casos de uso aos Cubits. Telas reagem a `Stream`s do Drift, então um pagamento gravado aparece em todas as telas abertas sem recarga manual.

## 4. Estrutura de pastas e módulos

O código é organizado por feature, e cada feature tem as três camadas, na árvore da skill `clean-architecture-flutter` (com `presentation/cubit/` no lugar de `providers/`, por causa de AD-04). `core` guarda o que é transversal: tudo nele é Dart puro, exceto `core/database`, que depende do Drift e só é importado pela camada `data`. `shared/ui` guarda os componentes do design system.

    lib/
      main.dart                      # ganchos de erro, get_it, runApp(montarApp())
      app/
        app.dart                     # MaterialApp.router, tema, localização, textScaler
        inicializacao.dart           # montarApp(): preferências + router, usado no main e na integração
        router.dart                  # go_router: rotas e redirect do onboarding
        di.dart                      # registro de dependências
        observabilidade/             # ganchos de erro do Flutter, BlocObserver, tela atual
        theme/                       # ColorScheme, TextTheme, espaçamentos, raios
      core/
        calendar/                    # CalendarDate, Clock (injetável nos testes)
        phone/                       # PhoneNumber (normalização +55, máscara)
        money/                       # Money em centavos, formatação R$
        errors/                      # Failure, Result<T>, ErrorReporter (Dart puro)
        stream/                      # switchMap e primeiro(): leitura única sem esperar o cancelamento
        text/                        # ordenação de nomes sem acento
        ids/                         # GeradorId (uuid)
        database/
          app_database.dart          # @DriftDatabase, migrações versionadas
          tables/                    # vaquinhas, participantes, pagamentos
      features/
        vaquinhas/        {domain, data, presentation}
        participantes/    {domain, data, presentation}
        pagamentos/       {domain, data, presentation}
        relatorio/        {domain, presentation}      # períodos, situação, resumo
        cobranca/         {domain, data, presentation} # mensagem, wa.me, sequência
        configuracoes/    {domain, data, presentation} # tamanho de texto, backup, onboarding
      shared/ui/                     # componentes do design system e máscaras de campo
      l10n/app_pt.arb                # todos os textos da interface (pt = pt-BR)
    test/                            # espelha lib/
    integration_test/                # jornadas HU-01 a HU-11

Cada feature segue o mesmo formato:

    features/participantes/
      domain/
        entities/participante.dart
        repositories/participante_repository.dart   # interface abstrata
        usecases/adicionar_participante.dart
      data/
        datasources/participante_dao.dart           # @DriftAccessor
        models/participante_model.dart              # linha do banco <-> entidade
        repositories/participante_repository_impl.dart
      presentation/
        cubit/participante_form_cubit.dart
        pages/participante_form_page.dart           # tela de rota
        widgets/erros_participante.dart             # código de erro → texto, só desta feature

Features sem rota própria, como `pagamentos` (a folha modal é um widget), não têm `pages/`.

**Regras de dependência** (verificadas por revisão e por teste de importações no CI):

1.  `domain` não importa Flutter, Drift nem pacotes de plataforma, nem de forma indireta (o teste segue os imports locais até o fim).

2.  `data` importa `domain` e implementa suas interfaces.

3.  `presentation` importa `domain` (casos de uso e entidades), nunca `data`.

4.  Uma feature só usa outra pela camada `domain` dela. Quando uma tela precisa abrir a interface de outra feature, o `app/router.dart` entrega uma função às páginas: a folha de pagamento chega ao Detalhe e ao Histórico pelo typedef `AbrirPagamento` (`shared/ui/avisos_pagamento.dart`), e o resultado (`ResultadoPagamento`) fica no domain de `pagamentos`.

5.  `app/di.dart` é o único lugar que conhece as implementações concretas.

## 5. Domínio

O domínio é Dart puro: três entidades, quatro value objects, um calendário de períodos e 22 casos de uso. Toda regra RN-xx mora aqui e é testada sem Flutter.

### 5.1 Entidades e value objects

```dart
final class Vaquinha extends Equatable {
  final String id;
  final String titulo;                 // 3..60 (RF-01)
  final CalendarDate? dataRecorrencia; // RF-03
  final int diasPorSemana;             // 7 ou 5 (RN-02); a semana seguinte começa 7 dias depois
  final CalendarDate? dataFinalizacao; // RF-02
  final int? limiteParticipantes;      // 1..500 (RF-04)
  final List<ValorVaquinha> valores;   // RF-06, RN-20; vazia = sem valor
  final String? chavePix;              // RF-07
  final String? modeloMensagem;        // RF-34; null = padrão RN-16
  final CalendarDate dataCriacao;      // dia local da criação (RN-01, RN-17)
  final CalendarDate? encerradaEm;     // encerramento manual (RF-09, RN-13)
  final DateTime criadaEm;             // instante UTC, só para ordenação

  /// Fim efetivo (RN-13): a mais cedo entre finalização e encerramento.
  CalendarDate? get fimEfetivo => switch ((dataFinalizacao, encerradaEm)) {
        (final f?, final e?) => f.isBefore(e) ? f : e,
        (final f, final e) => f ?? e,
      };

  bool get temValor => valores.isNotEmpty;
  ValorVaquinha? get valorAtual => valores.lastOrNull; // o mais novo
}

enum ModoValor { porPessoa, total } // total = dividido entre quem participa (RN-22)

final class ValorVaquinha extends Equatable {
  final int aPartirDe;                 // 1º período em que vale (RN-20)
  final ModoValor modo;
  final Money valor;                   // > 0
}

final class Participante extends Equatable {
  final String id, vaquinhaId, nome;   // nome 2..60 (RF-13)
  final PhoneNumber telefone;          // E.164 (RN-15)
  final CalendarDate entradaEm;        // RN-10
  final CalendarDate? saidaEm;         // RN-09
}

final class Pagamento extends Equatable {
  final String id, participanteId;
  final int? numeroPeriodo;            // AD-02; nulo = pagamento de saldo (RN-21)
  final CalendarDate dataPagamento;    // nunca futura (RN-11)
  final Money? valor;                  // RF-25
  final FormaPagamento? forma;         // pix | dinheiro | outro (RF-26)
  final String? observacao;            // até 140 caracteres
  final DateTime registradoEm;
}
```

| Value object   | Responsabilidade                                                                                                                      |
|----------------|---------------------------------------------------------------------------------------------------------------------------------------|
| `CalendarDate` | Data sem hora (ano, mês, dia). `addDays`, `daysSince`, comparação, `toIso()`. Criada a partir do `Clock` no fuso do aparelho (RN-17). |
| `PhoneNumber`  | Recebe dígitos com ou sem +55, valida DDD + 8 ou 9 dígitos, guarda E.164 e expõe `formatado` e `paraWhatsApp` (RF-14, RN-15).         |
| `Money`        | Valor em centavos (`int`), sem `double`; formatação `R$ 10,00`.                                                                       |
| `Periodo`      | `numero`, `inicio`, `fim?` (nulo só em vaquinha única sem data de fim).                                                               |
| `TabelaDevidos` | Devido de cada pessoa em cada período (RN-22): o `ValorVaquinha` de maior `aPartirDe` ≤ número; por pessoa, ou o total `dividido` pelos participantes do período, com os centavos arredondados para cima. |
| `SaldoParticipante` | Saldo de uma pessoa (RN-21): `SemanaDoSaldo` por período (devido, coberto, falta, `quitadaPor`), `totalPago`, `emAberto` até hoje, `credito`, `faltaAte(n)`, `abertosAntesDe(n)`. `calcular` usa os pagamentos; `doTotal`, só a soma (Início). |

**Refinamento do modelo conceitual.** Dois campos foram acrescentados à Vaquinha. `encerradaEm` guarda o encerramento manual sem apagar a data de finalização escolhida, então reabrir (RN-14) não perde essa informação. `dataCriacao` guarda o dia da criação no fuso do aparelho, pelo `Clock`: derivá-lo de `criadaEm` (UTC) faria uma vaquinha criada depois das 21h (UTC−3) começar no dia seguinte. Na v3, o valor único `valorContribuicao` virou a lista `valores`, para guardar o histórico (RN-20) e o modo (RN-22).

### 5.2 Calendário de períodos (RN-01 a RN-04, RN-13)

```dart
class CalendarioVaquinha {
  const CalendarioVaquinha(this.v);
  final Vaquinha v;

  int numeroNaData(CalendarDate data) {
    final d = v.dataRecorrencia;
    if (d == null || data.isBefore(d)) return 1;       // RN-01, RN-04
    return data.daysSince(d) ~/ 7 + 1;                  // RN-02
  }

  int? get ultimoNumero {                               // RN-03, RN-13
    final f = v.fimEfetivo;
    return f == null ? null : numeroNaData(f);
  }

  int numeroAtual(CalendarDate hoje) {
    final n = numeroNaData(hoje);
    final u = ultimoNumero;
    return u == null ? n : min(n, u);
  }

  Periodo periodo(int n) {
    final d = v.dataRecorrencia;
    if (d == null) return Periodo(1, v.dataCriacao, v.fimEfetivo); // RN-01
    final inicio = d.addDays(7 * (n - 1));
    final fim = _truncar(inicio, inicio.addDays(v.diasPorSemana - 1)); // RN-02
    // Bloco de 7 dias: quem entra no fim de semana participa dela (RN-10).
    final bloco = _truncar(inicio, inicio.addDays(6));
    return Periodo(n, inicio, fim, fimBloco: bloco == fim ? null : bloco);
  }

  // Trunca no fim efetivo; um encerramento antes do início não encolhe a semana.
  CalendarDate _truncar(CalendarDate inicio, CalendarDate fimSemana) {
    final f = v.fimEfetivo;
    final trunca = f != null && f.isBefore(fimSemana) && !f.isBefore(inicio);
    return trunca ? f : fimSemana;
  }
}
```

Exemplos verificados nos testes: recorrência 05/01/2027 e fim 30/01/2027 geram 4 períodos: 05–11/01, 12–18/01, 19–25/01 e 26–30/01 (o último com 5 dias). Com semana de 5 dias e recorrência 02/12/2026 (quarta), a semana 1 vai de 02 a 06/12 e a 2 começa em 09/12; 07 e 08/12 continuam no número 1, então `numeroNaData` não muda e trocar entre 5 e 7 dias não renumera pagamentos. O `fimBloco` da semana 1 é 08/12: `fim` marca o vencimento (RN-12) e a exibição, e `fimBloco` decide quem participa, para a troca de 7 para 5 dias não tirar ninguém de uma semana já paga. Com a mesma vaquinha encerrada manualmente em 20/01/2027, `ultimoNumero` passa a 3 e o último período vai de 19 a 20/01; reabrir em 22/01 limpa `encerradaEm` e devolve o período 3 inteiro (19 a 25/01) e o período 4 (26 a 30/01).

### 5.3 Situação e participação

- **Data de entrada aceita** (`LimitesEntrada`, RF-13, RF-17, RN-10): de `menorData(dataCriacao, periodo(1).inicio)` até a menor entre hoje, `saidaEm` e o `fimBloco` do primeiro período pago (sem limite se ele for nulo). A mesma regra serve à adição, à edição e ao calendário da tela, que explica a data máxima.

- **Participa do período** se `entradaEm <= periodo.fimBloco` (ou nulo; é o `fim`, exceto na semana de 5 dias, em que inclui os 2 dias seguintes) e (`saidaEm == null` ou `saidaEm >= periodo.inicio`) (RN-09, RN-10).

- **Situação** (RN-12): sem valor, `pago` se existe pagamento com aquele `numeroPeriodo`; com valor, se `SaldoParticipante.semana(n).paga`. Senão `atrasado` se `periodo.fim` não é nulo e `hoje > periodo.fim`; senão `pendente`.

- **Saldo** (RN-20 a RN-22): `SaldoParticipante.calcular` percorre os períodos de 1 até o maior pedido (atual + 3, ou o fim), só os que a pessoa participa, com o devido da `TabelaDevidos`. Primeiro, cada pagamento com `numeroPeriodo` (de antes do saldo) cobre o seu período, até o devido; sem valor anotado, vale o devido. Depois, em ordem de `dataPagamento` e `registradoEm`, o resto de cada pagamento quita o período em aberto mais antigo e passa ao seguinte. `credito = totalPago − devido até o período atual`, se positivo.

- **Vaquinha encerrada** (RN-13): `encerradaEm != null` ou `hoje > dataFinalizacao`.

- **Resumo do período** (RF-30): sempre `pagos` e `faltam`. Com valor, `arrecadado` soma o `coberto` de cada pessoa no período e `pendente`, a `falta`. Sem valor, `arrecadado` soma o `valor` anotado dos pagamentos do período e aparece quando é maior que zero; não há `pendente`, então o resumo mostra no máximo "Arrecadado", nunca "Falta".

### 5.4 Casos de uso

Cada caso de uso é uma classe com `call()` que devolve `Result<T>` (sucesso ou `Failure`). Os que alimentam telas devolvem `Stream`.

| Caso de uso                                | Requisitos                 | Validações e efeitos                                                                                                                 |
|--------------------------------------------|----------------------------|--------------------------------------------------------------------------------------------------------------------------------------|
| `CriarVaquinha`                            | RF-01 a RF-07              | Título 3..60; fim ≥ recorrência e ≥ hoje; limite 1..500; valor \> 0, gravado como `[ValorVaquinha(1, modo, valor)]`.                 |
| `EditarVaquinha`                           | RF-08                      | Bloqueia mudança de recorrência se há pagamentos (RN-05), mas não a de `diasPorSemana`, que não muda os números; limite ≥ ativos (RN-06); data de fim ≥ início do último período com pagamento (RN-19, devolve `Validacao` com a data mínima; só pagamentos com `numeroPeriodo` contam). Valor (RN-20, `HistoricoValores`): igual ao atual não mexe; sem pagamentos, vale desde o 1; com pagamentos, do atual se ainda não começou, senão do seguinte, e substitui os que começam a partir dele; apagar o valor com pagamentos devolve `valorObrigatorio`; valor novo que começaria depois do último período (com o fim do formulário) devolve `valorSemSemana`. |
| `EncerrarVaquinha` / `ReabrirVaquinha`     | RF-09, RN-13, RN-14        | Encerrar grava `encerradaEm = hoje` e não toca em `dataFinalizacao`. Reabrir limpa `encerradaEm`; se `dataFinalizacao` já passou, recebe na mesma operação uma nova data futura ou nula. |
| `ExcluirVaquinha`                          | RF-10, RN-18               | Exclusão em cascata numa transação.                                                                                                  |
| `ObservarVaquinhas`                        | RF-05, RF-11               | Stream de `VaquinhaResumo` (período atual, X de Y), separando ativas e encerradas. Sem valor, conta por `watchContagens`; com valor, por `watchTotais` e `SaldoParticipante.doTotal` (6.2). |
| `AdicionarParticipante`                    | RF-13, RF-14, RF-16, RF-19 | Nome 2..60; telefone válido; entrada opcional, ≤ hoje e ≥ início da vaquinha (padrão hoje, RN-10); limite (RN-07); vaquinha não encerrada (RN-14); devolve aviso `TelefoneDuplicado` sem bloquear. |
| `EditarParticipante`                       | RF-17                      | Mesmas validações de nome e telefone; a entrada, se mudou, segue `LimitesEntrada` (5.3), que devolve a data máxima no erro.          |
| `ObterParticipante`                        | RF-17                      | Devolve o participante e os `LimitesEntrada` da edição; `NaoEncontrado` sem participante ou vaquinha.                                |
| `RemoverParticipante`                      | RF-18, RN-09               | Grava `saidaEm = hoje`; não apaga pagamentos.                                                                                        |
| `RegistrarPagamento`                       | RF-21, RF-23, RF-25, RF-26 | Data ≤ hoje (RN-11). Sem valor: período de 1 a `numeroMaximo` (atual + 3, RF-29); participante participa do período; se já existe, devolve `PagamentoJaExiste` com o id (RN-08). Com valor: `valor` obrigatório (`valorObrigatorio`) e gravado sem período (RN-21). |
| `EditarPagamento`                          | RF-22                      | Mesmas validações de data; pagamento de saldo exige valor.                                                                           |
| `DesfazerPagamento`                        | RF-24                      | Remove o registro; o "Desfazer" de 10 s usa o mesmo caso de uso.                                                                     |
| `ObservarRelatorioPeriodo`                 | RF-12, RF-28, RF-29, RF-30 | Stream de `RelatorioPeriodo` (período, faltam, pagaram, resumo, `numeroMaximo`) para o número pedido; com valor, cada linha traz a `falta`. |
| `ObservarRelatorioGeral`                   | RF-38                      | Stream de `RelatorioGeral`: períodos já começados, total arrecadado, quanto falta e uma linha por pessoa (quem saiu inclusive), da que pagou mais para a que pagou menos. |
| `ObterHistoricoParticipante`               | RF-27                      | Lista período a período, de `numeroMaximo` ao 1, com a situação; com valor, cada período traz `falta` e `futuro`, e o resumo do saldo (pago, crédito, em aberto). |
| `ObservarContribuicoes`                    | RF-25, RN-21               | Stream dos pagamentos da pessoa, mais recente primeiro, com pago, crédito e em aberto; `Sucesso(null)` se a vaquinha não tem valor. |
| `GerarMensagemCobranca`                    | RF-34, RN-16               | Escolhe o modelo padrão semanal ou de período único; substitui `{nome}`, `{vaquinha}`, `{inicio}`, `{fim}`, `{valor}`, `{chave}`; remove linhas com campo vazio. Com valor, `{valor}` é `faltaAte` do período, atrasos inclusive, ou o devido se já está pago. |
| `CobrarParticipante`                       | RF-32                      | Monta a mensagem e chama `CobrancaGateway.enviar`.                                                                                   |
| `MontarFilaCobranca`                       | RF-33                      | Lista ordenada de `RelatorioPeriodo.cobraveis`: quem falta, numa semana que já começou, sem quem saiu da vaquinha. A mesma regra decide o "Cobrar" de cada linha. |
| `ObterModeloMensagem` / `SalvarModeloMensagem` | RF-34                  | Lê o modelo em uso, o primeiro participante ativo para a prévia e a semana atual; salvar grava `null` quando o texto está vazio ou é igual ao padrão. |
| `ObterPagamentoDoPeriodo`                  | RF-21, RF-22, RF-23        | Pessoa, período (opcional), pagamento existente (pelo período ou pelo id) e hoje, para a folha. Com valor, num pagamento novo: `sugestao` = `faltaAte(n)` (ou `emAberto`, sem período) e `atrasadas` = `abertosAntesDe(n)`. |
| `EscolherContato`                          | RF-15, RNF-22              | Diz se já há acesso à agenda; abre o seletor e devolve o nome e o primeiro celular válido, formatado. Permissão negada vira `ContatosNegado`. |
| `CompartilharRelatorio`                    | RF-31                      | Gera texto do relatório e chama `CompartilhamentoGateway`.                                                                           |
| `ExportarBackup`                           | RF-35                      | Lê as três tabelas numa transação e gera o JSON versionado; oferece o arquivo pelo `ArquivoGateway`.                                 |
| `EscolherBackup` / `RestaurarBackup`       | RF-35                      | Escolher abre o arquivo e valida formato, tipos, datas, telefones e referências, sem gravar, e devolve um resumo (data e contagens) para a confirmação. Restaurar substitui tudo numa transação; só uma violação de regra do banco vira `BackupInvalido`. |
| `ObterPreferencias` / `SalvarPreferencias` | RF-36, RF-37               | Tamanho de texto e onboarding visto.                                                                                                 |
| `ObterVersao`                              | Design 5.10                | Versão instalada, para "Sobre o app".                                                                                                |

## 6. Dados

O armazenamento é um arquivo SQLite no diretório privado do app, acessado via Drift, com três tabelas, chaves estrangeiras ligadas e exclusão em cascata. Preferências simples ficam no `shared_preferences`.

### 6.1 Esquema (versão 3)

```sql
CREATE TABLE vaquinhas (
  id                    TEXT PRIMARY KEY,           -- UUID v4
  titulo                TEXT NOT NULL CHECK (length(titulo) BETWEEN 3 AND 60),
  data_recorrencia      TEXT,                       -- 'AAAA-MM-DD'
  dias_por_semana       INTEGER NOT NULL DEFAULT 7 CHECK (dias_por_semana IN (5, 7)), -- v2
  data_finalizacao      TEXT,
  limite_participantes  INTEGER CHECK (limite_participantes BETWEEN 1 AND 500),
  valores               TEXT NOT NULL DEFAULT '[]', -- v3: [{"aPartirDe": 1, "modo": "porPessoa", "centavos": 1000}]
  chave_pix             TEXT,
  modelo_mensagem       TEXT,
  data_criacao          TEXT NOT NULL,              -- 'AAAA-MM-DD', fuso do aparelho
  criada_em             INTEGER NOT NULL,           -- epoch ms UTC
  encerrada_em          TEXT                        -- 'AAAA-MM-DD'
);

CREATE TABLE participantes (
  id           TEXT PRIMARY KEY,
  vaquinha_id  TEXT NOT NULL REFERENCES vaquinhas(id) ON DELETE CASCADE,
  nome         TEXT NOT NULL,
  telefone     TEXT NOT NULL,                       -- E.164: +5511987654321
  entrada_em   TEXT NOT NULL,
  saida_em     TEXT
);
CREATE INDEX idx_participantes_vaquinha ON participantes(vaquinha_id, saida_em);

CREATE TABLE pagamentos (
  id               TEXT PRIMARY KEY,
  participante_id  TEXT NOT NULL REFERENCES participantes(id) ON DELETE CASCADE,
  numero_periodo   INTEGER CHECK (numero_periodo >= 1), -- v3: nulo = saldo (RN-21)
  data_pagamento   TEXT NOT NULL,
  valor_centavos   INTEGER,
  forma            TEXT CHECK (forma IN ('pix','dinheiro','outro')),
  observacao       TEXT,
  registrado_em    INTEGER NOT NULL,
  UNIQUE (participante_id, numero_periodo)          -- RN-08; aceita vários nulos
);
-- o índice criado pela UNIQUE (participante_id, numero_periodo) atende o JOIN do relatório
```

- `PRAGMA foreign_keys = ON` é ativado em `beforeOpen`.

- A restrição `UNIQUE` garante RN-08 mesmo com toques duplos; o repositório converte a violação em `PagamentoJaExiste`. No SQLite, nulos não se repetem na `UNIQUE`, então os pagamentos de saldo podem ser vários.

- `valores` é JSON em texto: a lista é curta (um item por mudança de valor) e sempre lida inteira com a vaquinha. O backup confere a ordem, os modos e os centavos.

- A ordenação de nomes é feita só no Dart, sem acentos e sem diferença de maiúsculas (normalização em `core/`), para "Álvaro" ficar junto de "Alberto". O SQL não ordena: `COLLATE NOCASE` só ignora caixa em ASCII e poria "Álvaro" depois de "Z".

### 6.2 Consultas

O Detalhe (RF-28), o Histórico (RF-27), as Contribuições e o relatório geral (RF-38) usam o mesmo `watch`: cada participante da vaquinha, quem saiu inclusive, com todos os pagamentos dele. Vem uma linha por pagamento, e quem nunca pagou vem uma vez, sem pagamento; o repositório agrupa por participante. O domínio aplica o filtro de participação (5.3) e, com valor, calcula o saldo (RN-21), que precisa de todos os pagamentos da pessoa, não só os do período.

```sql
SELECT p.*, g.*
FROM participantes p
LEFT JOIN pagamentos g ON g.participante_id = p.id
WHERE p.vaquinha_id = :vaquinhaId
ORDER BY g.data_pagamento DESC, g.registrado_em DESC;
-- os nomes o domínio ordena (6.1)
```

Com 500 participantes e 104 semanas, são até 52 mil linhas, lidas pelo índice de `participante_id`; o saldo é uma passada por pessoa. Medido em 2026-12-17 nesse pior caso (desktop, banco em memória): cerca de 0,5 s para ler e montar a semana, quase tudo na consulta. O registro em si (RNF-13) é um `INSERT` e não espera essa leitura; a lista se atualiza depois.

O Início (RF-05) observa várias vaquinhas de uma vez. Sem valor, `watchContagens` conta os pagamentos com o número do período atual de cada uma. Com valor, `watchTotais` traz a soma dos pagamentos sem período de cada pessoa e os com período (`numero:centavos`), e `SaldoParticipante.doTotal` decide quem cobre o período atual:

```sql
SELECT p.*,
       coalesce(sum(CASE WHEN g.numero_periodo IS NULL THEN g.valor_centavos END), 0) AS livre,
       group_concat(CASE WHEN g.numero_periodo IS NOT NULL
                    THEN g.numero_periodo || ':' || ifnull(g.valor_centavos, '') END) AS marcados
FROM participantes p
LEFT JOIN pagamentos g ON g.participante_id = p.id
WHERE p.vaquinha_id IN (:ids)
GROUP BY p.id;
```

### 6.3 Repositórios

| Interface (domain)       | Implementação (data)                            | Métodos principais                                                                                 |
|--------------------------|-------------------------------------------------|----------------------------------------------------------------------------------------------------|
| `VaquinhaRepository`     | `VaquinhaRepositoryImpl(VaquinhaDao)`           | `watchTodas()`, `watchPorId()`, `salvar()`, `excluir()`, `temPagamentos()`, `maiorPeriodoPago()`   |
| `ParticipanteRepository` | `ParticipanteRepositoryImpl(ParticipanteDao)`   | `watchDaVaquinha()`, `contarAtivos()`, `existeTelefone()`, `salvar()`, `marcarSaida()`             |
| `PagamentoRepository`    | `PagamentoRepositoryImpl(PagamentoDao)`         | `watchPorParticipante(vaquinhaId)`, `watchContagens(periodos)`, `watchTotais(vaquinhaIds)`, `doParticipante()`, `porId()`, `doPeriodo()`, `inserir()`, `atualizar()`, `remover()` |
| `PreferenciasRepository` | `PreferenciasRepositoryImpl(SharedPreferences)` | `tamanhoTexto`, `onboardingVisto`                                                                  |
| `BackupRepository`       | `BackupRepositoryImpl(AppDatabase)`             | `exportarJson()`, `restaurarJson()`                                                                |

### 6.4 Migrações e backup

- `schemaVersion` começou em 1 e está em 3. Toda mudança cria um passo em `MigrationStrategy.onUpgrade` (`stepByStep`, gerado por `drift_dev make-migrations`) e um teste com `drift_dev schema` comparando o banco migrado ao esperado (RNF-18). A v2 acrescenta `dias_por_semana` com padrão 7, então as vaquinhas existentes seguem com semanas de 7 dias. A v3 troca `vaquinhas.valor_centavos` por `valores` (o valor antigo vira `[{"aPartirDe": 1, "modo": "porPessoa", ...}]`), preenche o valor dos pagamentos sem valor com o da vaquinha e deixa `numero_periodo` aceitar nulo. As tabelas são refeitas com `TableMigration`; por isso `onUpgrade` desliga `foreign_keys` e roda numa transação, para a recriação não apagar em cascata. Antes de gravar, `PRAGMA foreign_key_check` procura linhas órfãs; se achar, a transação é desfeita e o banco fica na versão anterior.

- O backup é um JSON `{ "formato": 3, "exportadoEm": ..., "vaquinhas": [...], "participantes": [...], "pagamentos": [...] }`. Restaurar valida `formato`, recusa arquivo inválido com mensagem clara e substitui todos os dados numa única transação. Aceita o formato 1 (sem `diasPorSemana`, lido como 7), o 2 e o 3; formatos 1 e 2 convertem `valorCentavos` em `valores` e preenchem o valor dos pagamentos, como a migração. Uma versão antiga do app recusa o formato 3 em vez de perder o histórico de valores.

## 7. Apresentação

A apresentação implementa o Documento de Design: navegação em pilha plana com go_router, um Cubit por tela e um tema Material 3 com os tokens definidos pelo design. Registrar pagamento não é rota; é uma folha modal.

### 7.1 Rotas

Esta tabela é a fonte única das rotas (nomes, caminhos e parâmetros); o Documento de Design, seção 8.2, só aponta para cá.

| Nome                    | Caminho                                                       | Tela                                   | Requisitos           |
|-------------------------|---------------------------------------------------------------|----------------------------------------|----------------------|
| `boasVindas`            | `/boas-vindas`                                                | Onboarding (até 3 passos, pulável)     | RF-37                |
| `inicio`                | `/`                                                           | Lista de vaquinhas ativas e encerradas | RF-05, RF-11         |
| `vaquinhaNova`          | `/vaquinhas/nova`                                             | Formulário de vaquinha                 | RF-01 a RF-07        |
| `vaquinhaDetalhe`       | `/vaquinhas/:vaquinhaId?semana=n`                             | Relatório da semana                    | RF-12, RF-28 a RF-31 |
| `vaquinhaEditar`        | `/vaquinhas/:vaquinhaId/editar`                               | Formulário de vaquinha                 | RF-08 a RF-10        |
| `mensagemCobranca`      | `/vaquinhas/:vaquinhaId/mensagem`                             | Modelo da mensagem de cobrança         | RF-34                |
| `participanteNovo`      | `/vaquinhas/:vaquinhaId/participantes/novo`                   | Formulário de participante             | RF-13 a RF-16        |
| `participanteHistorico` | `/vaquinhas/:vaquinhaId/participantes/:participanteId`        | Histórico do participante              | RF-27                |
| `participanteEditar`    | `/vaquinhas/:vaquinhaId/participantes/:participanteId/editar` | Formulário de participante             | RF-17, RF-18         |
| `cobrarTodos`           | `/vaquinhas/:vaquinhaId/cobrar?semana=n`                      | Cobrança em sequência                  | RF-33                |
| `relatorios`            | `/relatorios`                                                 | Escolha da vaquinha para o relatório   | RF-38                |
| `relatorioGeral`        | `/vaquinhas/:vaquinhaId/relatorio`                            | Total arrecadado e quanto cada um pagou | RF-38               |
| `ajustes`               | `/ajustes`                                                    | Tamanho de texto, apresentação, backup, sobre | RF-35 a RF-37 |

- `redirect` envia para `/boas-vindas` enquanto `onboardingVisto` for falso. O destino original não é guardado: sem deep link externo na v1.0, a primeira abertura sempre segue para o Início.

- A semana exibida vive no parâmetro `semana` (o número do período, RN-02); sem ele, abre a semana atual. Assim o botão Voltar do Android e o estado restaurado após o sistema encerrar o app mantêm a semana certa. O router aceita só inteiros a partir de 1; o `VaquinhaDetalheCubit` e o `CobrarTodosCubit` tratam um número sem período correspondente (mais de 3 depois da semana atual, RF-29, ou da última numa vaquinha encerrada) como ausente e abrem a semana atual.

- A folha de pagamento não é rota: abre por `showPagamentoSheet(context, participanteId: …, numeroPeriodo: …, pagamentoId: …)` (período e id opcionais: sem período, é contribuição de saldo; com id, edita aquele pagamento), com `isScrollControlled: true` para crescer com fonte grande, e chega às páginas pelo router (regra 4 da seção 4). O `PagamentoSheetCubit` procura o pagamento daquele período; se existir (RN-08), a folha abre em modo edição.

### 7.2 Estado (Bloc)

Cada tela tem um Cubit criado pelo `BlocProvider` da rota, recebendo casos de uso do `get_it`. Telas de leitura assinam `Stream`s e emitem estados imutáveis (`Equatable`).

| Cubit                                                | Estado principal                                                                           | Casos de uso                                                                                   |
|------------------------------------------------------|--------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------|
| `InicioCubit`                                        | `carregando | pronto(ativas, encerradas) | erro`                                           | `ObservarVaquinhas`                                                                            |
| `VaquinhaDetalheCubit`                               | `RelatorioPeriodo`, número da semana exibida, `podeAvancar`, `podeVoltar`, `encerrada`     | `ObservarRelatorioPeriodo`, `CobrarParticipante`, `CompartilharRelatorio`, `DesfazerPagamento` |
| `VaquinhaFormCubit`                                  | campos, erros por campo, `temPagamentos`, `salvando | salvo`                        | `CriarVaquinha`, `EditarVaquinha`, `EncerrarVaquinha`, `ReabrirVaquinha`, `ExcluirVaquinha`    |
| `ParticipanteFormCubit`                              | campos, erros, `limites` da entrada, `avisoTelefoneDuplicado`, `limiteAtingido`            | `AdicionarParticipante`, `EditarParticipante`, `ObterParticipante`, `RemoverParticipante`, `EscolherContato`        |
| `RelatoriosCubit`                                    | `carregando | pronto(ativas, encerradas) | erro`                                           | `ObservarVaquinhas`                                                                            |
| `RelatorioGeralCubit`                                | `carregando | pronto(RelatorioGeral) | naoEncontrado | erro`                                 | `ObservarRelatorioGeral`                                                                       |
| `HistoricoCubit`                                     | histórico do participante                                                                  | `ObterHistoricoParticipante`, `CobrarParticipante`, `DesfazerPagamento`                        |
| `PagamentoSheetCubit`                                | modo (novo ou edição), data, valor, forma, `salvando`, operação que falhou (`salvar | desfazer`) | `ObterPagamentoDoPeriodo`, `RegistrarPagamento`, `EditarPagamento`, `DesfazerPagamento`  |
| `CobrarTodosCubit`                                   | fila congelada no início, índice atual, `abrindo`, estado por pessoa (`aguardando | aberta | pulada`) | `MontarFilaCobranca`, `GerarMensagemCobranca`, `CobrarParticipante`                  |
| `MensagemCobrancaCubit`                              | modelo, texto, `alterado`, `salvando`                                                      | `ObterModeloMensagem`, `SalvarModeloMensagem`                                                  |
| `AjustesCubit`                                       | operação da cópia (`nenhuma | exportando | restaurando`)                                   | `ExportarBackup`, `EscolherBackup`, `RestaurarBackup`                                          |
| `PreferenciasCubit` (global, acima do `MaterialApp`) | tamanho de texto (fator 1,0 / 1,15 / 1,3) e onboarding visto; lido antes do primeiro quadro | `ObterPreferencias`, `SalvarPreferencias`                                                     |

**Desfazer em 10 s (RF-24).** Ao fechar a folha com `salvo(pagamentoId)`, o `VaquinhaDetalhePage` chama `mostrarSnackDesfazer()`. A ação "Desfazer" chama `VaquinhaDetalheCubit.desfazer(pagamentoId)`. Depois dos 10 s, desfazer só pelo `ConfirmacaoDialog`.

**Cobrar todos (RF-33).** O cubit marca o item como `aberta` assim que o gateway abre a conversa, sem esperar a volta ao app: quando a pessoa volta do WhatsApp, a tela já mostra "Próximo: {nome}" e "Abrir de novo". Enquanto abre (`abrindo`), "Próximo" e "Pular" ficam desativados, e o resultado vai para a posição guardada antes da espera. O `OnboardingListenable` avisa o router quando a flag de onboarding muda.

### 7.3 Tema e tamanho de texto

- `app/theme/` monta `ThemeData(useMaterial3: true)` claro e escuro a partir dos hex do design: primária `#1F4FA3`, fundo `#F7F8FB`, texto `#1B1C1F`, borda `#74777F`.

- As cores de situação ficam em `ThemeExtension<StatusColors>`: Pago `#1B6B32` (selo `#D7F2DD` / `#0F4A22`), Pendente `#8A4B00` (`#FFEDCC` / `#5C3200`), Atrasado `#B3261E` (`#FCE3E0` / `#7A1712`).

- `TextTheme` sem estilo abaixo de 18 sp: títulos 22, nome do participante 20, resumo 28, onboarding 26.

- Tokens em `AppSpacing` (4, 8, 16, 24, 32, 48; margem lateral 16) e `AppRadius` (selo 8, botão e campo 12, cartão 16, diálogo e folha 28). `minimumSize: Size(56, 56)` em todos os botões.

- Em `MaterialApp.builder`, o `MediaQuery` recebe um `AppTextScaler` que envolve o `TextScaler` do sistema: `scale(f) = min(sistema.scale(f × fatorApp), f × 2,6)`. O fator do app entra antes da escala do sistema, que no Android 14+ não é linear, e não há mínimo, então quem usa fonte menor no sistema é respeitado (RF-36, RNF-04).

### 7.4 Componentes do design system

Os componentes ficam em `lib/shared/ui/`, cada um com teste de widget e golden em texto Normal e Muito grande:

`TelaBase` (barra superior que sai ao rolar para baixo e volta ao rolar para cima quando ocupa até metade da altura; maior que isso, só rola, para nunca cortar o "Voltar"), `BotaoVoltar`, `BarraAcaoInferior`, `VaquinhaCard`, `BarraPeriodo`, `ResumoPeriodoCard`, `SecaoCabecalho`, `ParticipanteTile.pendente` / `.pago`, `StatusChip(SituacaoPagamento)`, `PagamentoSheet`, `SeletorDataPagamento` ("Dia anterior" / "Dia seguinte" + calendário com `lastDate` = hoje), `CampoData`, `CampoFormulario`, `ConfirmacaoDialog` + `confirmar()`, `mostrarSnackDesfazer()`, `AvisoCard`, `EstadoVazio`, `CobrancaPassoCard`, `SeletorTamanhoTexto`.

Todos os rótulos vêm do ARB. Botões vizinhos quebram o rótulo em 2 linhas e, se ainda não couberem, empilham (implementado com `LayoutBuilder` em `BarraAcaoInferior` e `ParticipanteTile`).

## 8. Integrações

O app só fala com outros apps do aparelho, nunca com servidores. Cada integração fica atrás de uma interface (gateway) no domínio, para os casos de uso serem testados com dublês.

| Gateway (domain)                             | Implementação                                 | Comportamento                                                                                                                                                                                                      | Requisitos    |
|----------------------------------------------|-----------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------|
| `CobrancaGateway.enviar(telefone, mensagem)` | `url_launcher` + `share_plus`                 | (1) `canLaunchUrl(whatsapp://send)` verifica se há WhatsApp ou WhatsApp Business; se não houver, vai direto para `Share.share(mensagem)`. (2) Se houver, abre `https://wa.me/5511987654321?text=<mensagem codificada em URL>` com `LaunchMode.externalNonBrowserApplication`; se `launchUrl` devolver `false`, usa `Share.share(mensagem)`. O passo 1 é o que protege as APIs 26 a 29: lá a flag de não abrir navegador (Android 11+) não existe e o `wa.me` cairia no navegador com `true`. Validar em API 26, 29 e 35. | RF-32, P-05   |
| `CompartilhamentoGateway.texto(texto)`       | `share_plus`                                  | Folha de compartilhamento do Android com o relatório em texto.                                                                                                                                                     | RF-31         |
| `ContatosGateway.temAcesso / escolher`       | `flutter_contacts`                            | A explicação aparece só se ainda não há acesso. Pede a permissão `READ_CONTACTS` só nesse momento, abre o seletor nativo e devolve nome e telefones. Permissão negada vira `ContatosNegado`, e o formulário segue manual; contato sem nome não apaga o nome digitado. | RF-15, RNF-22 |
| `ArquivoGateway.salvar / abrir`              | `share_plus` (salvar) e `file_picker` (abrir) | Exporta `vaquinha-facil-backup-AAAA-MM-DD.json`; abre só arquivos `.json`.                                                                                                                                         | RF-35         |
| `VersaoGateway.versao()`                     | `package_info_plus`                           | Versão instalada, como `1.0.0`.                                                                                                                                                                                    | Design 5.10   |

**Cobrança em sequência (RF-33).** `CobrarTodosCubit` guarda a fila de pendentes e o índice atual. Ao tocar em "Abrir WhatsApp", o cubit chama o gateway e marca o item como `aberta` assim que a conversa abre; a tela mostra "Próximo: {nome}" (ou "Terminar", na última pessoa) e "Abrir de novo". O app não tem como saber se a mensagem foi enviada de fato, então a lista mostra "Aberto", nunca "Enviado" (Documento de Design, 5.8).

**AndroidManifest.** Declara `<queries>` para o esquema `whatsapp`, para `https` e para os pacotes `com.whatsapp` e `com.whatsapp.w4b` (exigência do Android 11+ para `canLaunchUrl`) e a permissão `READ_CONTACTS`. Nenhuma permissão de internet é necessária: o Crashlytics não entra na v1.0.

## 9. Fluxo de registrar pagamento

Registrar um pagamento (HU-04) passa por todas as camadas uma única vez. A tela de detalhe não recebe o resultado diretamente: ela se atualiza porque observa o banco.

![sequência · registrar pagamento (HU-04), 13 passos](img/sdd-sequencia-registrar-pagamento.png)

*Figura: sequência · registrar pagamento (HU-04), 13 passos*

Setas cheias são chamadas; tracejadas são respostas e eventos. Se a validação do passo 5 falhar, o caso de uso devolve a `Failure` ao `PagamentoSheetCubit`, que mostra o erro no campo de data. Se já houver pagamento na semana (RN-08), a folha passa para o modo edição. Com valor, o passo 5 grava o pagamento sem período, e o `watch` recalcula o saldo de todas as semanas (RN-21). "Desfazer" (passo 13) chama `DesfazerPagamento`, e o mesmo `watch` devolve o participante para "Falta pagar".

## 10. Erros, observabilidade, segurança e privacidade

Nenhum erro chega ao usuário como exceção ou texto técnico: o domínio devolve uma `Failure` tipada, e a apresentação a traduz para uma frase do arquivo ARB.

### 10.1 Falhas

```dart
sealed class Failure { const Failure(); }
final class Validacao extends Failure { final String campo; final String codigo; }
final class LimiteAtingido extends Failure { final int limite; }          // RF-16
final class VaquinhaEncerrada extends Failure {}                          // RN-14
final class RecorrenciaBloqueada extends Failure {}                       // RN-05
final class PagamentoJaExiste extends Failure { final String pagamentoId; } // RN-08
final class ContatosNegado extends Failure {}
final class BackupInvalido extends Failure {}
final class ErroInesperado extends Failure { final Object erro; final StackTrace stack; }
```

| Tipo de falha                                                                    | Como aparece                                                            | Exemplo                                                   |
|----------------------------------------------------------------------------------|-------------------------------------------------------------------------|-----------------------------------------------------------|
| `Validacao`                                                                      | Texto de erro abaixo do campo; foco vai para o primeiro campo inválido. | "Telefone incompleto. Inclua o DDD."                      |
| Regra de negócio (`LimiteAtingido`, `VaquinhaEncerrada`, `RecorrenciaBloqueada`) | Diálogo com explicação e um botão "Entendi".                            | "Esta vaquinha já tem 20 participantes, o limite máximo." |
| `PagamentoJaExiste`                                                              | Abre o pagamento existente para edição.                                 | —                                                         |
| `ErroInesperado`                                                                 | Snackbar "Não foi possível salvar. Tente de novo." e registro no log.   | —                                                         |

### 10.2 Observabilidade

- `FlutterError.onError`, `PlatformDispatcher.instance.onError` e o `protegido` dos casos de uso encaminham para um `ErrorReporter`. O núcleo (`core/errors`) é Dart puro, para o domain poder registrar; os ganchos do Flutter ficam em `app/observabilidade`. Em debug o reporter imprime no console; em release não envia nada (sem Crashlytics na v1.0), e o handler padrão do Flutter não é chamado, porque ele imprimiria a mensagem do erro no logcat.

- O `ErrorReporter` recebe só tipo do erro, stack trace e nome da rota aberta (`TelaAtualObserver`). Nomes, telefones, títulos e valores nunca são registrados (RNF-21). Um teste unitário garante que `toString()` das entidades não é usado em logs.

- `BlocObserver` registra transições só em debug, e só com os tipos dos estados.

### 10.3 Segurança e privacidade (LGPD)

- Banco e preferências ficam no armazenamento privado do app (`/data/data/<pacote>`), inacessível a outros apps (RNF-20).

- `android:allowBackup="false"` e `dataExtractionRules` excluindo o banco, para que o backup automático do Google não copie dados de terceiros sem o organizador saber. O backup é sempre manual (RF-35).

- O arquivo de backup não é criptografado na v1.0; a tela de exportação avisa que ele contém nomes e telefones e deve ser guardado com cuidado.

- Build de release com `--obfuscate --split-debug-info` e R8 ativado.

- Política de privacidade acessível em Ajustes e na ficha da Google Play (texto e endereço pendentes até o lançamento); o formulário de Segurança de Dados da Play declara "nenhum dado coletado ou compartilhado" (RNF-23).

## 11. Estratégia de testes

A maior parte dos testes fica no domínio, onde estão as regras; cada história de usuário tem ao menos um teste de integração ponta a ponta. A meta de cobertura é 80% em domain e data (RNF-27), medida no CI.

| Nível              | Ferramentas                                       | O que cobre                                                                                                                                                                                                           |
|--------------------|---------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Unitário — domínio | `test`, `mocktail`                                | `CalendarioVaquinha` (bordas: início antes da recorrência, último período truncado, semana de 5 dias, virada de ano, horário de verão), `PhoneNumber`, `Money`, situação, todos os casos de uso com repositórios falsos e `Clock` fixo. |
| Unitário — dados   | Drift com `NativeDatabase.memory()`               | DAOs, cascata, `UNIQUE` de RN-08, consultas de 6.2, saldo, migrações com `drift_dev schema`, ida e volta do backup.                                                                                                     |
| Bloc/Cubit         | `bloc_test`                                       | Sequências de estados, "Desfazer" em 10 s com `fake_async`, fila de cobrança.                                                                                                                                         |
| Widget             | `flutter_test`                                    | Telas com estados vazio, erro e cheio; `textScaler` 2.0 sem overflow (RNF-04); rótulos semânticos (RNF-10); `meetsGuideline(androidTapTargetGuideline)` e `textContrastGuideline` (RNF-02, RNF-03).                   |
| Golden             | `matchesGoldenFile`                               | Componentes do design system em texto Normal e Muito grande; cada tela em claro e escuro, Normal e Muito grande.                                                                                                      |
| Auditoria          | `flutter_test`                                    | Cada tela e a folha em 320 e 480 dp com escala 2,0 e 2,6 sem overflow; alvos, rótulos e contraste; palavras proibidas no ARB (Design 7.3).                                                                            |
| Integração         | `integration_test` em emulador API 26 e API 35    | Jornadas principais com o SQLite em arquivo (nome próprio) e a mesma montagem do `main` (`montarApp`); gateways de WhatsApp e contatos substituídos por dublês.                                                       |
| Manual             | TalkBack, Accessibility Scanner, aparelho de 2 GB | RNF-10, RNF-12, RNF-14 e teste com 5 usuários 60+ (RNF-11).                                                                                                                                                           |

**Mapeamento das histórias.** Cada critério de aceite vira um `testWidgets` ou caso de integração com o mesmo identificador no nome, por exemplo `HU-04.2 desfaz pagamento em até 10 s`. O relatório do CI lista os IDs aprovados, fechando a matriz de rastreabilidade do Documento de Requisitos.

**Tempo controlado.** Nenhum código chama `DateTime.now()` direto; tudo usa o `Clock` injetado, o que permite testar "hoje" em qualquer data.

## 12. Build, CI/CD e publicação

O CI roda no GitHub Actions em todo pull request, e a publicação na Google Play sai de uma tag `v*`, sempre passando pela faixa de teste interno antes da produção.

**Flavors.**

| Flavor | applicationId                    | Nome no aparelho | Uso                                                                     |
|--------|----------------------------------|------------------|-------------------------------------------------------------------------|
| `dev`  | `com.mmn_slt.vaquinha_facil.dev` | Vaquinha (dev)   | Desenvolvimento e testes; pode ficar instalado junto com o de produção. |
| `prod` | `com.mmn_slt.vaquinha_facil`     | Vaquinha Fácil   | Google Play.                                                            |

**Pipelines.**

1.  **PR** (`ci.yml`): `flutter pub get` → `dart run build_runner build` → `dart format --set-exit-if-changed` → `flutter analyze` → `flutter test --coverage` (falha se domain e data ficarem abaixo de 80%) → `flutter build apk --flavor dev --debug`.

2.  **master** (`integration.yml`): testes de integração em emulador Android (API 26 e 35) e APK `dev` publicado como artefato para testes manuais. Também pode ser disparado à mão (`workflow_dispatch`) para rodar numa branch sem usar o computador local.

3.  **Tag `v*`** (`release.yml`): `flutter build appbundle --flavor prod --release --obfuscate --split-debug-info=build/symbols` → assinatura com keystore guardada em GitHub Secrets (codificada em base64), no ambiente `producao` → conferência do limite de 25 MB → envio como rascunho para a faixa interna da Google Play pela API do Play Console → símbolos de depuração anexados ao release. Actions de terceiros desse workflow ficam fixadas por SHA. Sem as variáveis da keystore, o build de release local sai com a chave de debug e um aviso; no CI, falha.

**Versionamento.** `versionName` segue SemVer da tag (`1.0.0`); `versionCode` = 100 + número da execução do workflow, sempre crescente. De 1 a 100 ficam para envios manuais, como o primeiro AAB, que cria o app no Play Console.

**Promoção.** Interno (time) → teste fechado com 12+ testadores por 14 dias, regra da Play para contas pessoais novas (confirmar os números vigentes antes do envio) → produção em lançamento gradual (20% → 50% → 100%), acompanhando falhas e avaliações.

**Configuração Android.** `minSdk 26`, `targetSdk` igual ao exigido pela Play na data do envio, somente retrato (`screenOrientation="portrait"`), R8 com `minifyEnabled` e `shrinkResources` para manter o AAB abaixo de 25 MB (RNF-15).

## 13. Plano de implementação e riscos

A implementação segue seis fases, cada uma terminando com algo instalável e testado. Os requisitos Essenciais ficam prontos na fase 4; Importantes e Desejáveis entram na fase 5 conforme o prazo.

1.  **Fundação.** Projeto Flutter com flavors, lint, CI de PR, `get_it`, `go_router`, tema e componentes base do design system, ARB, `Clock`.

2.  **Domínio e dados.** Entidades, value objects, `CalendarioVaquinha`, banco Drift v1, DAOs, repositórios e casos de uso com testes unitários. Sai com a cobertura de 80% no domínio.

3.  **Vaquinhas e participantes.** Telas de início, nova/editar vaquinha, detalhe e participante (HU-01, HU-02, HU-03, HU-09, HU-10, HU-11).

4.  **Pagamentos, relatório e cobrança individual.** Registrar, editar e desfazer pagamento; navegação entre períodos; resumo; cobrança por WhatsApp (HU-04 a HU-08). Fecha o escopo Essencial.

5.  **Complementos.** Cobrança em sequência, modelo de mensagem, histórico do participante, compartilhar relatório, tamanho de texto, onboarding, importar contato, backup.

6.  **Qualidade e lançamento.** Teste de usabilidade com 5 pessoas 60+, ajustes, auditoria de acessibilidade, política de privacidade, ficha da Play, teste fechado e produção gradual.

| Risco                                                                      | Probabilidade | Impacto | Mitigação                                                                                                               |
|----------------------------------------------------------------------------|---------------|---------|-------------------------------------------------------------------------------------------------------------------------|
| Usuários mais velhos não entendem "período" ou "recorrência"               | Alta          | Alto    | Interface fala "semana"; teste de usabilidade já na fase 3 com protótipo navegável.                                     |
| Perda de dados ao trocar ou perder o celular                               | Média         | Alto    | Backup manual na v1.0 com lembrete em Configurações; backup no Google Drive no roadmap v1.2.                            |
| WhatsApp muda o comportamento do link `wa.me`                              | Baixa         | Médio   | Fallback para compartilhamento do Android já previsto (AD-06).                                                          |
| Mudança de regra de período depois de haver dados                          | Média         | Alto    | RN-05 trava a recorrência; qualquer nova frequência (v1.1) entra como campo novo, sem reinterpretar pagamentos antigos. |
| Layout quebra com fonte do sistema muito grande                            | Alta          | Médio   | Testes de widget com `textScaler` 2.0 no CI e goldens em "Muito grande".                                                |
| Exigências da Google Play (target SDK, teste fechado) atrasam o lançamento | Média         | Médio   | Teste fechado começa no fim da fase 4, em paralelo com a fase 5.                                                        |

**Decisões tomadas.** Crashlytics fora da v1.0; valor por participante, chave Pix e backup manual entram na v1.0 (RF-06, RF-07, RF-35); "Sobre o app" com a versão pelo `package_info_plus`.

**Em aberto.** Texto e endereço da política de privacidade (RNF-23), até o lançamento.
