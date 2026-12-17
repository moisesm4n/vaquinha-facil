# Vaquinha Fácil — Documento de Requisitos

2026-12-01 · Moises Martins

## 1. Introdução

O Vaquinha Fácil é um app Android, feito em Flutter, para quem organiza vaquinhas com cobrança semanal. Ele controla quem participa, quem já pagou em cada semana e ajuda a cobrar quem ainda não pagou. "Vaquinha Fácil" é um nome provisório.

**Objetivo do documento.** Definir o que o app deve fazer na versão 1.0 (MVP): requisitos funcionais e não funcionais, regras de negócio, histórias de usuário com critérios de aceite e o modelo conceitual de dados. Este documento é a base para a documentação de design e para o SDD.

**Problema.** Hoje quem organiza um rateio semanal (futebol, bolão, café do escritório, oferta da igreja, presente coletivo) controla os pagamentos em caderno, planilha ou grupo de WhatsApp. Fica difícil saber, a cada semana, quem pagou e quem está devendo, e cobrar dá trabalho.

**Escopo da versão 1.0.**

- Cadastro de vaquinhas com título, data de finalização, data de recorrência e limite de participantes (os três opcionais).

- Cadastro de participantes com nome e telefone.

- Registro de pagamento por participante, com a data do pagamento. Com valor na vaquinha, o pagamento vai para o saldo da pessoa: pode cobrir várias semanas, só uma parte ou deixar crédito.

- Relatório de pagamentos por período da recorrência, destacando quem não pagou.

- Cobrança de quem não pagou por mensagem de WhatsApp pronta.

**Glossário.**

| Termo               | Significado                                                                                                     |
|---------------------|-----------------------------------------------------------------------------------------------------------------|
| Vaquinha            | Rateio de dinheiro entre um grupo de pessoas, criado e gerenciado pelo organizador.                             |
| Organizador         | Pessoa que usa o app. Cria a vaquinha, cadastra participantes e registra pagamentos.                            |
| Participante        | Pessoa que contribui com a vaquinha. Não usa o app; existe só como cadastro (nome e telefone).                  |
| Recorrência         | Repetição semanal da cobrança. Cada semana é um novo período.                                                   |
| Data de recorrência | Data de início do primeiro período. Define também o dia da semana em que cada período começa.                   |
| Período             | Semana de cobrança em que cada participante deve pagar uma vez: 7 dias, ou 5 dias na semana de 5 dias. Vaquinha sem recorrência tem um único período. |
| Pagamento           | Registro de que um participante pagou, com a data em que pagou. Sem valor na vaquinha, é de um período; com valor, vai para o saldo dele. |
| Saldo               | Soma do que a pessoa pagou numa vaquinha com valor. Quita as semanas devidas da mais antiga para a mais nova (RN-21). |
| Crédito             | Parte do saldo que passa do que a pessoa devia até hoje. Cobre as semanas seguintes.                            |
| Pendente            | Participante ativo que ainda não tem pagamento registrado no período.                                           |
| Cobrança            | Mensagem enviada ao participante pendente lembrando do pagamento.                                               |

## 2. Público-alvo e personas

O app serve a qualquer pessoa que organize um rateio, com prioridade para usuários mais velhos e com pouca intimidade com tecnologia. Toda decisão de interface deve funcionar primeiro para a persona Dona Lúcia.

| Persona             | Perfil                                                                                                                                  | O que precisa                                                                                              | O que atrapalha                                                                                                           |
|---------------------|-----------------------------------------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------|
| Dona Lúcia, 68 anos | Aposentada, tesoureira da oferta semanal do grupo da igreja (25 pessoas). Usa WhatsApp e fotos no celular; enxerga mal letras pequenas. | Ver na hora quem já pagou na semana, marcar um pagamento com poucos toques, mandar lembrete pelo WhatsApp. | Letras pequenas, ícones sem texto, menus escondidos, gestos de arrastar, termos técnicos, medo de apagar algo sem querer. |
| Seu Carlos, 61 anos | Organiza o futebol de quinta com o mesmo grupo há anos (limite de 20 jogadores).                                                        | Saber quem está devendo, respeitar o limite de vagas, cobrar os atrasados.                                 | Telas cheias de opções, formulários longos.                                                                               |
| Juliana, 34 anos    | Organiza o café do escritório e presentes coletivos; usa bem o celular.                                                                 | Rapidez, vaquinhas sem recorrência (presente único) e com data de fim.                                     | Passos desnecessários.                                                                                                    |

**Contexto de uso.** Uso rápido e frequente, várias vezes por semana, muitas vezes logo após receber um Pix ou dinheiro em mãos. O celular costuma ser Android de entrada ou intermediário, às vezes com tela pequena e fonte do sistema aumentada.

## 3. Premissas e restrições

As premissas abaixo não vieram do pedido original; foram adotadas para fechar o escopo do MVP e devem ser confirmadas.

| ID   | Premissa                                                                                                                                                      | Impacto se mudar                                                                                    |
|------|---------------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------|
| P-01 | Apenas o organizador usa o app. Participantes não têm conta nem instalam o app.                                                                               | Participantes com acesso exigiriam backend, login e sincronização.                                  |
| P-02 | Confirmado: sem backend remoto. Os dados ficam em banco local no aparelho (offline-first, sem login).                                                         | Sincronização entre aparelhos ou co-organizadores exigiria backend (ex.: Firebase).                 |
| P-03 | O app não movimenta dinheiro. Ele só registra pagamentos feitos fora do app (Pix, dinheiro, transferência).                                                   | Cobrança integrada (geração de Pix, confirmação automática) exigiria PSP e regras do Banco Central. |
| P-04 | A recorrência é sempre semanal: uma semana nova começa a cada 7 dias. A semana tem 7 dias ou, se o organizador escolher, 5 dias (como de segunda a sexta).  | Outras frequências (quinzenal, mensal) mudariam o cálculo de períodos (RN-03).          |
| P-05 | A cobrança é feita abrindo o WhatsApp com a mensagem pronta; o organizador toca em Enviar. Sem WhatsApp, usa-se o compartilhamento do Android (SMS e outros). | Envio automático exigiria API do WhatsApp Business e custo por mensagem.                            |
| P-06 | Confirmado em 2026-12-16: sem valor, cada participante paga uma vez por período. Com valor, cada um tem um saldo, que aceita pagamento parcial e adiantado (RN-21). | Pagamentos com semana fixa e valor livre exigiriam escolher a semana a cada pagamento.              |
| P-07 | Idioma português do Brasil; moeda real (R\$); telefones brasileiros.                                                                                          | Internacionalização pede arquivos de tradução e outros formatos de telefone.                        |

**Restrições técnicas.**

- Framework Flutter (Dart), publicação somente para Android na v1.0. Gerenciamento de estado com Bloc (confirmado). Identidade visual definida no Documento de Design.

- Android 8.0 (API 26) ou superior; alvo na API exigida pela Google Play na data de publicação.

- Funciona 100% sem internet, exceto o envio de cobrança, que depende do WhatsApp ou do app escolhido.

**Questões em aberto.**

- [x] A vaquinha deve ter um valor de contribuição por participante? Sim, como campo opcional (RF-06): por pessoa ou total a dividir (RN-22).

- [x] A mensagem de cobrança deve incluir a chave Pix do organizador? Sim, como campo opcional (RF-07).

- [x] Precisa de cópia de segurança (backup) já na v1.0? Sim, manual: salvar e restaurar um arquivo em Ajustes (RF-35).

- [ ] Há necessidade de mais de um organizador por vaquinha no futuro? Afeta P-01 e P-02.

## 4. Requisitos funcionais

São 37 requisitos em seis módulos. Prioridade: **Essencial** (sem ele não há lançamento), **Importante** (entra na v1.0 se o prazo permitir) e **Desejável** (pode ir para a v1.1).

### 4.1 Vaquinhas

| ID    | Requisito                                                                                                                                    | Prioridade |
|-------|----------------------------------------------------------------------------------------------------------------------------------------------|------------|
| RF-01 | Criar vaquinha com título obrigatório, de 3 a 60 caracteres.                                                                                 | Essencial  |
| RF-02 | Informar data de finalização opcional, igual ou posterior à data de criação e à data de recorrência.                                         | Essencial  |
| RF-03 | Informar data de recorrência opcional. Com ela, a vaquinha passa a ter períodos semanais a partir dessa data, de 7 ou de 5 dias (RN-02); sem ela, tem um único período. | Essencial  |
| RF-04 | Informar limite de participantes opcional, de 1 a 500.                                                                                       | Essencial  |
| RF-05 | Listar as vaquinhas na tela inicial com título, período atual e resumo "X de Y pagaram".                                                     | Essencial  |
| RF-06 | Informar o valor da vaquinha (R\$), opcional: por pessoa ou total a dividir entre quem participa em cada período (RN-22). Mudar o valor vale da próxima semana em diante (RN-20). | Desejável  |
| RF-07 | Informar chave Pix do organizador, opcional, para incluir na mensagem de cobrança. Aceita CPF, CNPJ, celular, e-mail ou chave aleatória, com máscara conforme o tipo. | Desejável  |
| RF-08 | Editar todos os campos de uma vaquinha existente, respeitando RN-05, RN-06 e RN-19.                                                          | Essencial  |
| RF-09 | Encerrar a vaquinha manualmente antes da data de finalização, com confirmação.                                                               | Importante |
| RF-10 | Excluir a vaquinha com todos os seus dados, após confirmação explícita.                                                                      | Essencial  |
| RF-11 | Separar vaquinhas encerradas das ativas na tela inicial, mantendo-as consultáveis.                                                           | Importante |
| RF-12 | Exibir o detalhe da vaquinha: dados cadastrados, período atual, participantes e situação de pagamento de cada um.                            | Essencial  |

### 4.2 Participantes

| ID    | Requisito                                                                                           | Prioridade |
|-------|-----------------------------------------------------------------------------------------------------|------------|
| RF-13 | Adicionar participante à vaquinha com nome (2 a 60 caracteres) e telefone, ambos obrigatórios, e data de entrada opcional: hoje por padrão, ou um dia anterior (não antes do início da vaquinha), para vaquinhas que já estavam em andamento. | Essencial  |
| RF-14 | Aplicar máscara e validar telefone brasileiro: DDD + 8 ou 9 dígitos, com ou sem +55.                | Essencial  |
| RF-15 | Importar nome e telefone de um contato da agenda do aparelho.                                       | Desejável  |
| RF-16 | Impedir novo participante quando o limite da vaquinha for atingido, explicando o motivo.            | Essencial  |
| RF-17 | Editar nome, telefone e data de entrada de um participante. A data de entrada segue o RF-13 e não pode ficar depois da saída nem depois do último dia do primeiro período que ele já pagou (na semana de 5 dias, contando os 2 dias seguintes, RN-10). | Essencial  |
| RF-18 | Remover participante da vaquinha. O histórico de pagamentos dele é preservado (RN-09).              | Essencial  |
| RF-19 | Avisar quando o telefone já estiver cadastrado na mesma vaquinha, permitindo cancelar ou continuar. | Importante |
| RF-20 | Buscar participante por nome na lista da vaquinha.                                                  | Desejável  |

### 4.3 Pagamentos

| ID    | Requisito                                                                                                       | Prioridade |
|-------|-----------------------------------------------------------------------------------------------------------------|------------|
| RF-21 | Registrar o pagamento de um participante, com data de pagamento igual a hoje por padrão. Sem valor na vaquinha, o pagamento é do período exibido; com valor, vai para o saldo da pessoa (RN-21). | Essencial  |
| RF-22 | Permitir alterar a data do pagamento no registro e depois, sem aceitar data futura.                             | Essencial  |
| RF-23 | Registrar pagamento em período anterior (pagamento atrasado), mantendo a data real em que foi pago. Com valor, "Marcar como pago" numa semana sugere o total até ela e avisa das semanas em atraso, que são quitadas antes. | Essencial  |
| RF-24 | Desfazer um pagamento registrado: botão "Desfazer" por 10 s após o registro e, depois, remoção com confirmação. | Essencial  |
| RF-25 | Informar valor pago. Sem valor na vaquinha, é opcional. Com valor, é obrigatório e vem com o que falta até a semana escolhida. Em "Editar participante", a seção "Contribuições" lista os pagamentos e permite adicionar ou corrigir um. | Desejável  |
| RF-26 | Informar forma de pagamento (Pix, dinheiro, outro) e observação curta, opcionais.                               | Desejável  |
| RF-27 | Exibir o histórico de pagamentos de um participante, período a período, com a data de cada pagamento, incluindo os 3 períodos seguintes ao atual. Com valor, mostra no topo quanto ele pagou e o crédito ou o que está em aberto. | Importante |

### 4.4 Relatório da recorrência

| ID    | Requisito                                                                                                                            | Prioridade |
|-------|--------------------------------------------------------------------------------------------------------------------------------------|------------|
| RF-28 | Exibir, para um período, a lista de participantes em dois grupos: "Falta pagar" (primeiro) e "Já pagaram" (com a data de pagamento). Com valor, quem pagou só uma parte fica em "Falta pagar" com "Falta R\$ X". | Essencial  |
| RF-29 | Abrir no período atual e permitir navegar para períodos anteriores e para até 3 períodos depois do atual, para registrar pagamentos adiantados. | Essencial  |
| RF-30 | Exibir resumo do período: quantos pagaram, quantos faltam e, se houver valor, total arrecadado e total pendente.                     | Essencial  |
| RF-31 | Compartilhar o relatório do período como texto (WhatsApp ou outro app).                                                              | Importante |
| RF-38 | Exibir o relatório geral da vaquinha, de todos os períodos já começados: total arrecadado, quanto falta e, por participante (inclusive quem saiu), quanto pagou, quantos períodos pagou dos que devia e quanto está em atraso. Pagamento sem valor anotado conta o valor da sua semana. Com valor, mostra também o crédito de quem pagou adiantado. O relatório abre pelo botão "Relatórios" do Início, escolhendo a vaquinha. | Importante |

### 4.5 Cobrança

| ID    | Requisito                                                                                                                                                | Prioridade |
|-------|----------------------------------------------------------------------------------------------------------------------------------------------------------|------------|
| RF-32 | Cobrar um participante pendente: abrir o WhatsApp na conversa dele com a mensagem de cobrança pronta. Sem WhatsApp, abrir o compartilhamento do Android. | Essencial  |
| RF-33 | Cobrar todos os pendentes do período em sequência guiada: o app abre um por um e mostra "Próximo" ao voltar.                                             | Importante |
| RF-34 | Editar o modelo da mensagem de cobrança por vaquinha, com campos automáticos: nome, título, período, valor e chave Pix.                                  | Desejável  |

### 4.6 Dados e configurações

| ID    | Requisito                                                                                               | Prioridade |
|-------|---------------------------------------------------------------------------------------------------------|------------|
| RF-35 | Exportar todos os dados para um arquivo e restaurá-los a partir dele (backup manual).                   | Desejável  |
| RF-36 | Ajustar o tamanho do texto do app (Normal, Grande, Muito grande), além de respeitar a fonte do sistema. | Importante |
| RF-37 | Exibir na primeira abertura uma apresentação curta, de até 3 telas, que pode ser pulada.                | Importante |

## 5. Regras de negócio

A regra central: cada participante ativo deve pagar uma vez por semana, contada a partir da data de recorrência; a semana tem 7 ou 5 dias. Com valor na vaquinha, o que ele deve em cada semana sai do valor dela, e o que ele paga vai para um saldo (RN-20 a RN-22). As demais regras definem os períodos, o limite, as entradas e saídas de participantes e o encerramento.

### 5.1 Períodos e recorrência

| ID    | Regra                                                                                                                                                               |
|-------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| RN-01 | Sem data de recorrência, a vaquinha tem um único período, da data de criação até a data de finalização (ou sem fim).                                                |
| RN-02 | Com data de recorrência D e semana de K dias (K = 7 ou 5), o período n (n = 1, 2, 3...) vai de D + 7×(n−1) dias até D + 7×(n−1) + K − 1 dias, inclusive. O período atual é o último que já começou na data de hoje; na semana de 5 dias, os 2 dias seguintes ficam com a semana que acabou. |
| RN-03 | Com data de finalização F, o último período é o último que começa até F; se F cair dentro dele, ele termina em F (pode ficar mais curto). Nenhum período é gerado depois de F. |
| RN-04 | Se hoje é anterior a D, o período 1 aparece como "Começa em dd/mm". Pagamentos antecipados podem ser registrados nele.                                              |
| RN-05 | A data de recorrência só pode ser criada, alterada ou removida enquanto a vaquinha não tiver pagamentos. Depois disso o campo fica bloqueado, com explicação. Os dias da semana (5 ou 7) podem mudar a qualquer momento, porque não mudam os números dos períodos. |
| RN-19 | Com pagamentos registrados num período, a data de finalização não pode ficar antes do início do último período que tem pagamento. A tela explica a data mínima aceita. Pagamentos de saldo (RN-21) não têm período e não limitam a data. |
| RN-17 | Datas são comparadas pelo dia do calendário, no fuso do aparelho, e exibidas como dd/mm/aaaa. Um período é exibido como "Semana de dd/mm a dd/mm".                  |

### 5.2 Participantes e limite

| ID    | Regra                                                                                                                                                                                                                    |
|-------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| RN-06 | O limite não pode ser reduzido para menos que o número atual de participantes ativos.                                                                                                                                    |
| RN-07 | O limite conta apenas participantes ativos; removidos liberam vaga.                                                                                                                                                      |
| RN-09 | Remover um participante registra a data de saída. Ele deixa de ser cobrado nos períodos que começam depois dessa data e continua aparecendo, pago ou pendente, nos períodos anteriores. Seus pagamentos são preservados. |
| RN-10 | Um participante é devido a partir do período que contém sua data de entrada; na semana de 5 dias, os 2 dias seguintes contam como da semana que acabou (RN-02), então quem entra no sábado ou no domingo deve essa semana. Ele não aparece como pendente em períodos anteriores. |
| RN-15 | Telefones são armazenados no formato internacional (+55 DDD número) e exibidos com máscara: (11) 98765-4321.                                                                                                             |

### 5.3 Pagamentos e situação

| ID    | Regra                                                                                                                                                                                           |
|-------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| RN-08 | Sem valor na vaquinha, existe no máximo um pagamento por participante por período. Tentar registrar outro abre o pagamento existente para edição. Com valor, os pagamentos não têm período e podem ser vários (RN-21). |
| RN-11 | A data de pagamento não pode ser futura. Pode ficar fora do período (pagamento antecipado ou atrasado).                                                                                         |
| RN-12 | Situação de um participante em um período: **Pago** (há pagamento; com valor, o saldo cobre a semana inteira); **Pendente** (período em andamento, sem pagamento); **Atrasado** (período já terminado, sem pagamento). Na semana de 5 dias, o período termina no 5º dia: nos 2 dias seguintes, quem não pagou já aparece como Atrasado, inclusive quem entrou nesses dias. Com valor, quem pagou só uma parte continua Pendente ou Atrasado, com o que falta.                     |
| RN-16 | Mensagem padrão de cobrança, uma frase por linha. Vaquinha semanal: "Olá, {nome}!" / "Passando para lembrar da {vaquinha} da semana de {início} a {fim}." / "Valor: R\$ {valor}." / "Pix: {chave}." / "Obrigado!". Vaquinha sem recorrência: "Olá, {nome}!" / "Passando para lembrar da {vaquinha}." / "Prazo: até {fim}." / "Valor: R\$ {valor}." / "Pix: {chave}." / "Obrigado!". Linhas com campo vazio são omitidas; saudação e lembrete usam só campos sempre preenchidos. Com valor, {valor} é o que a pessoa ainda deve até aquela semana, somando as semanas em atraso, ou o valor da semana se ela já está paga. |
| RN-20 | O valor da vaquinha tem histórico: cada valor vale a partir de um período. Sem pagamentos, o valor novo vale desde o período 1. Com pagamentos, vale do período seguinte ao atual (ou do atual, se ainda não começou). O primeiro valor de uma vaquinha que não tinha vale para todos os períodos, e cada pagamento já marcado vale o devido do seu período. Com pagamentos, não dá para tirar o valor, só mudá-lo. Se o período em que o valor novo valeria não existe (a vaquinha termina no período atual, já começado), a troca é recusada. |
| RN-21 | Com valor, os pagamentos de uma pessoa formam um saldo. Um pagamento com período (marcado antes de a vaquinha ter valor) quita primeiro o seu período, e só o que sobra entra no saldo. Em ordem de data de pagamento (e de registro, no empate), o saldo quita os períodos devidos do mais antigo para o mais novo; o que passa do devido até hoje é crédito e cobre os períodos seguintes. Um período coberto em parte mostra o que falta. |
| RN-22 | O devido de um período é o valor por pessoa ou o total dividido pelo número de participantes devidos naquele período (RN-09, RN-10), com os centavos arredondados para cima. Sem recorrência, o total é do período único. |

### 5.4 Encerramento e exclusão

| ID    | Regra                                                                                                                                                                                                                                                          |
|-------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| RN-13 | A vaquinha fica **Encerrada** quando a data de finalização passa ou quando o organizador encerra manualmente. O encerramento manual grava a data de hoje como data de encerramento, sem mudar a data de finalização. O fim efetivo é a mais cedo das duas.  |
| RN-14 | Vaquinha encerrada: não gera períodos depois do fim efetivo nem aceita novos participantes; relatórios continuam consultáveis e pagamentos de períodos existentes podem ser registrados ou desfeitos. Reabrir apaga a data de encerramento; se a data de finalização já passou, o organizador informa uma nova data futura ou a remove. |
| RN-18 | Excluir a vaquinha apaga de forma definitiva seus participantes e pagamentos.                                                                                                                                                                                  |

## 6. Histórias de usuário e critérios de aceite

Treze histórias cobrem todos os requisitos essenciais. Os critérios estão no formato Dado / Quando / Então e viram testes de aceitação no SDD.

### HU-01 Criar vaquinha semanal (RF-01 a RF-04)

*Como organizador, quero criar uma vaquinha com recorrência semanal, para controlar os pagamentos de cada semana.*

1.  Dado que estou na tela inicial, quando toco em "Nova vaquinha", então vejo um formulário em que só o título é obrigatório.

2.  Dado que hoje é 01/12/2026 e informei título e data de recorrência 01/12/2026, quando salvo, então a vaquinha aparece na lista com "Semana de 01/12 a 07/12".

3.  Dado que hoje é 01/12/2026 e informei data de recorrência 05/01/2027, quando salvo, então o cartão da vaquinha mostra "Começa em 05/01" (RN-04).

4.  Dado que deixei o título vazio, quando toco em Salvar, então o campo mostra "Digite um nome para a vaquinha" e nada é salvo.

5.  Dado que a data de finalização é anterior à de recorrência, quando salvo, então vejo "A data de fim deve ser depois do início".

6.  Dado que hoje é 02/12/2026, quando escolho "5 dias" em "Quantos dias tem cada semana" e salvo, então a vaquinha aparece com "Semana de 02/12 a 06/12" e a semana seguinte começa em 09/12 (RN-02).

### HU-02 Criar vaquinha única (RF-01, RN-01)

*Como organizador, quero criar uma vaquinha sem recorrência, para um presente coletivo.*

1.  Dado que não informei data de recorrência, quando salvo, então a vaquinha tem um único período e não mostra navegação entre semanas.

### HU-03 Cadastrar participante (RF-13, RF-14, RF-16)

*Como organizador, quero cadastrar participantes com nome e telefone, para saber quem deve pagar e poder cobrar.*

1.  Dado que estou no detalhe da vaquinha, quando toco em "Adicionar participante" e informo "Maria Souza" e "11987654321", então ela aparece na lista com o telefone "(11) 98765-4321".

2.  Dado que digitei um telefone com menos de 10 dígitos, quando salvo, então vejo "Telefone incompleto. Inclua o DDD."

3.  Dado que a vaquinha tem limite 20 e 20 participantes ativos, quando toco em "Adicionar participante", então vejo "Esta vaquinha já tem 20 participantes, o limite máximo" e o formulário não abre.

4.  Dado que a vaquinha semanal começou em 02/11/2026 e hoje é 02/12/2026, quando adiciono "Maria Souza" com "Participa desde" 02/11/2026, então ela aparece nas semanas desde 02/11 e posso marcar os pagamentos dessas semanas.

### HU-04 Registrar pagamento (RF-21, RF-22, RF-24)

*Como organizador, quero marcar que um participante pagou, para manter o controle da semana em dia.*

1.  Dado que Maria está em "Falta pagar" na semana atual, quando toco em "Marcar como pago" ao lado do nome dela e confirmo, então ela passa para "Já pagaram" com a data de hoje.

2.  Dado que acabei de registrar, quando toco em "Desfazer" em até 10 s, então ela volta para "Falta pagar".

3.  Dado que Maria pagou ontem, quando altero a data no registro para ontem, então o pagamento é salvo com a data de ontem.

4.  Dado que escolho uma data futura, então o calendário não permite selecioná-la.

### HU-05 Registrar pagamento atrasado (RF-23, RF-29)

*Como organizador, quero registrar o pagamento de uma semana passada, para quem pagou com atraso.*

1.  Dado que João está "Atrasado" na semana anterior, quando navego até ela e marco o pagamento dele, então ele passa para "Já pagaram" naquela semana com a data de hoje.

### HU-06 Acompanhar a semana (RF-28, RF-30)

*Como organizador, quero ver quem já pagou e quem falta na semana, para saber quem cobrar.*

1.  Dado que 15 de 20 pagaram, quando abro a vaquinha, então vejo "15 de 20 pagaram" e, primeiro, a lista dos 5 que faltam.

2.  Dado que a vaquinha tem valor R\$ 10,00, então o resumo mostra "Arrecadado: R\$ 150,00 · Falta: R\$ 50,00".

3.  Dado que todos pagaram, então vejo a mensagem "Todos pagaram esta semana".

4.  Dado que a vaquinha tem valor R\$ 10,00 e Maria pagou R\$ 14,00 desde o início, na 2ª semana, então ela aparece em "Falta pagar" com "Falta R\$ 6,00" (RF-28, RN-21).

### HU-07 Consultar semanas anteriores (RF-29, RN-12)

*Como organizador, quero consultar semanas passadas, para ver quem ficou devendo.*

1.  Dado que estou na semana atual, quando toco em "Semana anterior", então vejo o relatório daquela semana, com os não pagantes marcados como "Atrasado".

2.  Dado que estou 3 semanas depois da atual, então o botão "Próxima semana" não aparece (RF-29).

### HU-08 Cobrar participante (RF-32, RN-16)

*Como organizador, quero mandar uma cobrança pelo WhatsApp, sem precisar digitar a mensagem.*

1.  Dado que Maria está pendente, quando toco em "Cobrar", então o WhatsApp abre na conversa com o número dela e a mensagem preenchida com nome, vaquinha e semana.

2.  Dado que o aparelho não tem WhatsApp, quando toco em "Cobrar", então abre o compartilhamento do Android com a mesma mensagem.

3.  Dado que a vaquinha tem valor R\$ 10,00 e Ana tem R\$ 3,00 de crédito na semana, quando toco em "Cobrar", então a mensagem diz "Valor: R\$ 7,00." (RN-16).

4.  Dado que a vaquinha tem valor R\$ 10,00 e Ana não pagou a semana passada nem a atual, quando toco em "Cobrar" na semana atual, então a mensagem diz "Valor: R\$ 20,00." (RN-16).

### HU-09 Remover participante (RF-18, RN-09)

*Como organizador, quero tirar alguém que saiu do grupo, sem perder o histórico.*

1.  Dado que removo João e confirmo, então ele não aparece nas próximas semanas, e as semanas anteriores continuam mostrando a situação dele.

### HU-10 Excluir vaquinha (RF-10, RN-18)

*Como organizador, quero excluir uma vaquinha que não uso mais.*

1.  Dado que toco em "Excluir vaquinha", então vejo "Apagar a vaquinha {título} e todos os pagamentos? Isso não pode ser desfeito." com os botões "Cancelar" e "Apagar".

2.  Dado que confirmo, então volto para a tela inicial e a vaquinha não aparece mais.

### HU-11 Editar vaquinha e participante (RF-08, RF-17, RN-05, RN-06, RN-10, RN-19)

*Como organizador, quero corrigir os dados de uma vaquinha ou de um participante, sem perder os pagamentos já marcados.*

1.  Dado que a vaquinha não tem pagamentos, quando mudo o título e a data de recorrência e salvo, então o detalhe mostra os dados novos.

2.  Dado que a vaquinha já tem pagamentos, quando abro "Editar vaquinha", então a data de início aparece bloqueada com "Não dá para mudar a data de início porque já há pagamentos marcados."

3.  Dado que a vaquinha tem 12 participantes ativos, quando informo limite 10 e salvo, então vejo "O limite não pode ser menor que 12, o número de participantes de hoje".

4.  Dado que há pagamento na semana de 12/01 a 18/01/2027, quando mudo a data de fim para 10/01/2027 e salvo, então vejo "A data de fim não pode ficar antes de 12/01/2027, porque já há pagamentos nessa semana."

5.  Dado que Maria está cadastrada, quando corrijo o telefone dela para "11912345678" em "Editar participante" e salvo, então a lista mostra "(11) 91234-5678" e o histórico de pagamentos dela continua igual.

6.  Dado que Maria entrou em 10/11/2026 e pagou a semana de 16/11 a 22/11, quando abro "Editar participante", então "Participa desde" aceita datas só até 22/11/2026, e a tela explica "Já há pagamento da semana que começa em 16/11/2026, então a data vai até 22/11/2026." (RF-17, RN-10).

### HU-12 Ver o total da vaquinha (RF-38, RN-09, RN-10)

*Como organizador, quero ver quanto a vaquinha já arrecadou e quanto cada pessoa pagou, para prestar contas.*

1.  Dado que a vaquinha tem valor R\$ 10,00 e está na 5ª semana, quando toco em "Relatórios" no Início e escolho a vaquinha, então vejo "Arrecadado até hoje: R\$ …", "Falta: R\$ …" e "5 semanas até hoje".

2.  Dado que Maria pagou 2 das 5 semanas, sem valor anotado, então a linha dela mostra "Pagou R\$ 20,00", "2 de 5 semanas pagas" e "Falta: R\$ 30,00".

3.  Dado que uma pessoa saiu da vaquinha, então ela continua na lista, com "Saiu em dd/mm/aaaa", e só deve as semanas em que participou.

4.  Dado que a lista aparece, então quem pagou mais vem primeiro, e tocar numa pessoa abre o histórico dela.

5.  Dado que Álvaro pagou R\$ 60,00 até a 5ª semana, então a linha dele mostra "Crédito: R\$ 10,00" (RN-21).

### HU-13 Pagar adiantado ou só uma parte (RF-06, RF-25, RF-27, RF-29, RN-20, RN-21, RN-22)

*Como organizador, quero anotar o valor que cada um pagou, mesmo que seja mais ou menos que o da semana, para saber quem tem crédito e quem está devendo.*

1.  Dado que a vaquinha tem valor R\$ 10,00, está na 2ª semana e Maria não pagou nada, quando toco em "Marcar como pago" na semana atual, então o valor vem com "20,00" e vejo "Inclui a semana de 23/11, em atraso, que é quitada primeiro."

2.  Dado que Maria pagou R\$ 35,00 na 2ª semana, quando abro o histórico dela, então vejo "Pagou R\$ 35,00 até agora", "Crédito: R\$ 15,00", a 3ª semana "Coberta pelo crédito" e a 4ª com "A pagar R\$ 5,00".

3.  Dado que estou na semana atual, quando toco em "Próxima semana" três vezes, então vejo a semana que começa 3 semanas depois, e o botão some.

4.  Dado que abro "Editar participante" de Maria, então vejo "Contribuições" com cada pagamento, posso tocar num para corrigir e tocar em "Adicionar contribuição" para registrar outro.

5.  Dado que a vaquinha já tem pagamentos, quando mudo o valor para R\$ 15,00, então a tela avisa "O novo valor vale a partir da semana de 07/12.", e as semanas anteriores continuam valendo R\$ 10,00.

6.  Dado que a vaquinha já tem pagamentos, quando apago o valor e salvo, então vejo "Não dá para tirar o valor porque já há pagamentos. Você pode mudar o valor."

7.  Dado que escolho "Total a dividir" com R\$ 100,00 e 3 pessoas participam na semana, então cada uma deve R\$ 33,34 nela.

8.  Dado que Maria tinha a 1ª e a 3ª semanas marcadas antes de a vaquinha ter valor, quando o valor é informado, então a 1ª e a 3ª continuam pagas e a 2ª aparece em aberto (RN-20, RN-21).

9.  Dado que a vaquinha termina na semana atual, já começada, e tem pagamentos, quando mudo o valor e salvo, então vejo "A vaquinha não tem próxima semana para o valor novo." (RN-20).

## 7. Requisitos não funcionais

Usabilidade para pessoas mais velhas é o requisito não funcional mais importante. Os itens abaixo são mensuráveis para poderem ser testados.

### 7.1 Usabilidade e acessibilidade

| ID     | Requisito                                                                                                                        | Como verificar                                    |
|--------|----------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------|
| RNF-01 | Texto de leitura com no mínimo 18 sp; títulos com no mínimo 22 sp.                                                               | Inspeção do tema e revisão de telas.              |
| RNF-02 | Áreas de toque com no mínimo 56 × 56 dp e 8 dp de espaço entre elas.                                                             | Accessibility Scanner do Android.                 |
| RNF-03 | Contraste mínimo de 4,5:1 para texto e 3:1 para ícones e bordas (WCAG 2.2 AA).                                                   | Accessibility Scanner e verificador de contraste. |
| RNF-04 | Layout sem cortes nem sobreposição com fonte do sistema até 200%. Exceção: a barra superior tem uma linha só; o título ganha reticências (lido inteiro pelo leitor de tela) e os textos da barra crescem só até a linha caber. | Testes de widget com textScaler 2.0.              |
| RNF-05 | Toda ação tem rótulo em texto; ícone sozinho não é permitido. Nenhuma ação depende só de gesto (arrastar, pressionar e segurar). | Revisão de design.                                |
| RNF-06 | Situação de pagamento indicada por texto e ícone, não só por cor.                                                                | Revisão de design.                                |
| RNF-07 | Registrar um pagamento no período atual em no máximo 3 toques a partir da tela inicial.                                          | Teste de usabilidade.                             |
| RNF-08 | Ações destrutivas (excluir, remover, desfazer pagamento) pedem confirmação com botões em texto claro ("Apagar", "Cancelar"). Exceção: o "Desfazer" da snackbar, nos 10 s após registrar o pagamento, não pede confirmação (RF-24). | Testes de widget.                                 |
| RNF-09 | Linguagem simples, sem termos técnicos: "Falta pagar" em vez de "Inadimplente", "Apagar" em vez de "Deletar".                    | Revisão de textos.                                |
| RNF-10 | Compatível com TalkBack: todo elemento interativo tem rótulo semântico e ordem de leitura lógica.                                | Teste manual com TalkBack.                        |
| RNF-11 | Em teste com 5 usuários acima de 60 anos, ao menos 4 concluem HU-01, HU-03, HU-04 e HU-08 sem ajuda.                             | Teste de usabilidade moderado.                    |

### 7.2 Desempenho

| ID     | Requisito                                                                                       |
|--------|-------------------------------------------------------------------------------------------------|
| RNF-12 | Abertura a frio em até 2 s em aparelho de entrada (2 GB de RAM, Android 8).                     |
| RNF-13 | Resposta visual a qualquer toque em até 100 ms; registro de pagamento persistido em até 300 ms. |
| RNF-14 | Listas rolam a 60 fps com 500 participantes e 104 períodos (2 anos).                            |
| RNF-15 | APK de release com até 25 MB.                                                                   |

### 7.3 Confiabilidade e dados

| ID     | Requisito                                                                                                   |
|--------|-------------------------------------------------------------------------------------------------------------|
| RNF-16 | Todas as funções, exceto o envio da cobrança, funcionam sem internet.                                       |
| RNF-17 | Nenhum dado confirmado é perdido se o app for fechado ou o aparelho desligar; gravações são transacionais.  |
| RNF-18 | Atualizações do app preservam os dados existentes por meio de migrações versionadas do banco.               |
| RNF-19 | Taxa de sessões sem falha acima de 99,5% (medida pelo Android vitals do Play Console; o Crashlytics não entra na v1.0). |

### 7.4 Segurança e privacidade (LGPD)

| ID     | Requisito                                                                                                               |
|--------|-------------------------------------------------------------------------------------------------------------------------|
| RNF-20 | Dados ficam apenas no armazenamento privado do app; nada é enviado a servidores.                                        |
| RNF-21 | Nomes e telefones de terceiros não são enviados a ferramentas de análise ou de registro de falhas.                      |
| RNF-22 | Permissão de contatos pedida só quando o organizador escolhe importar da agenda (RF-15), com explicação prévia.         |
| RNF-23 | Política de privacidade disponível no app e na Google Play, explicando que os dados ficam no aparelho e como apagá-los. |
| RNF-24 | Desinstalar o app ou excluir a vaquinha apaga os dados de forma definitiva.                                             |

### 7.5 Plataforma e manutenção

| ID     | Requisito                                                                                                              |
|--------|------------------------------------------------------------------------------------------------------------------------|
| RNF-25 | Flutter estável e Dart 3; Android 8.0 (API 26) ou superior; somente orientação retrato.                                |
| RNF-26 | Telas de 4,7" a 6,9", de 320 dp a 480 dp de largura, sem rolagem horizontal.                                           |
| RNF-27 | Cobertura de testes automatizados de no mínimo 80% nas camadas de domínio e dados.                                     |
| RNF-28 | Interface em português do Brasil, com textos centralizados em arquivos de tradução (ARB) para permitir outros idiomas. |

## 8. Modelo conceitual de dados

Três entidades são armazenadas: Vaquinha, Participante e Pagamento. A vaquinha guarda o histórico de valores (RN-20). O Período não é gravado; é calculado a partir da data de recorrência e do fim efetivo (data de finalização ou de encerramento, a mais cedo). Sem valor na vaquinha, o pagamento guarda o número do período; com valor, guarda só o valor, e os períodos que ele quita são calculados (RN-21).

![modelo conceitual · 3 entidades armazenadas, 1 calculada](img/requisitos-modelo-conceitual.png)

*Figura: modelo conceitual · 3 entidades armazenadas, 1 calculada*

A situação de cada participante em um período (Pago, Pendente, Atrasado) também é calculada: cruza os participantes ativos no período (entradaEm e saidaEm) com os pagamentos daquele número de período ou, com valor, com o saldo de cada um. Tipos, índices e tabelas físicas ficam no SDD.

## 9. Fora de escopo, evolução e rastreabilidade

**Fora de escopo na v1.0.** Pagamento dentro do app ou geração de QR Code Pix; confirmação automática de pagamento; contas de usuário e login; acesso de participantes; sincronização na nuvem; vários organizadores; recorrência diferente de semanal; versão iOS; notificações push.

**Candidatos para versões seguintes.**

| Ideia                                                                         | Versão sugerida | Depende de                  |
|-------------------------------------------------------------------------------|-----------------|-----------------------------|
| Lembrete local no dia de início do período ("Hoje começa a semana da Oferta") | v1.1            | Permissão de notificações   |
| Recorrência quinzenal e mensal                                                | v1.1            | Revisão de RN-02 e RN-03    |
| Backup automático no Google Drive                                             | v1.2            | Login Google                |
| QR Code Pix "copia e cola" na mensagem de cobrança                            | v1.2            | Geração de BR Code estático |
| Sincronização e co-organizadores                                              | v2.0            | Backend e autenticação      |
| Versão iOS                                                                    | v2.0            | Conta Apple Developer       |

**Matriz de rastreabilidade.** Liga cada história aos requisitos e regras que ela valida.

| História                           | Requisitos funcionais             | Regras                     | Requisitos não funcionais |
|------------------------------------|-----------------------------------|----------------------------|---------------------------|
| HU-01 Criar vaquinha semanal       | RF-01, RF-02, RF-03, RF-04, RF-05 | RN-02, RN-03, RN-17        | RNF-01, RNF-05            |
| HU-02 Criar vaquinha única         | RF-01, RF-03                      | RN-01                      | RNF-09                    |
| HU-03 Cadastrar participante       | RF-13, RF-14, RF-16, RF-19        | RN-06, RN-07, RN-10, RN-15 | RNF-02, RNF-04            |
| HU-04 Registrar pagamento          | RF-21, RF-22, RF-24               | RN-08, RN-11               | RNF-07, RNF-08, RNF-13    |
| HU-05 Registrar pagamento atrasado | RF-23, RF-29                      | RN-08, RN-12               | RNF-07                    |
| HU-06 Acompanhar a semana          | RF-12, RF-28, RF-30               | RN-02, RN-12, RN-21        | RNF-06, RNF-14            |
| HU-07 Consultar semanas anteriores | RF-29                             | RN-02, RN-12               | RNF-06                    |
| HU-08 Cobrar participante          | RF-32, RF-33, RF-34               | RN-15, RN-16, RN-21        | RNF-16                    |
| HU-09 Remover participante         | RF-18                             | RN-07, RN-09               | RNF-08                    |
| HU-10 Excluir vaquinha             | RF-10                             | RN-18                      | RNF-08, RNF-24            |
| HU-11 Editar vaquinha e participante | RF-08, RF-17                    | RN-05, RN-06, RN-10, RN-15, RN-19 | RNF-09             |
| HU-12 Ver o total da vaquinha      | RF-38                             | RN-09, RN-10, RN-21        | RNF-04, RNF-10            |
| HU-13 Pagar adiantado ou só uma parte | RF-06, RF-25, RF-27, RF-29     | RN-20, RN-21, RN-22        | RNF-04                    |
