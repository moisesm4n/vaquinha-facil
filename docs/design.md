# Vaquinha Fácil — Documento de Design (UX/UI)

2026-12-01 · Moises Martins

## 1. Princípios de design para usuários mais velhos

O app é desenhado para a Dona Lúcia, 68 anos: se funciona para ela, funciona para todos. Oito princípios guiam cada tela e servem de critério de revisão; cada um aponta os requisitos que atende.

| \#  | Princípio                       | Decisão concreta                                                                                                                                                                                                                                                                         | Requisitos                    |
|-----|---------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-------------------------------|
| P1  | Uma ação principal por tela     | Um único botão cheio (FilledButton) de 56 dp de altura por tela, com verbo claro ("Nova vaquinha", "Salvar vaquinha", "Confirmar pagamento"). As demais ações são botões contornados ou de texto. Exceção: no relatório, cada linha de "Falta pagar" tem seu próprio "Marcar como pago". | RNF-05, RNF-07                |
| P2  | Tudo que se toca tem texto      | Nenhum botão só com ícone, nem o de voltar ("Voltar" escrito). Sem menu de três pontos, sem menu lateral, sem barra inferior de abas.                                                                                                                                                    | RNF-05, RNF-09                |
| P3  | Grande por padrão               | Texto mínimo de 18 sp, títulos de 22 sp ou mais, alvos de 56 × 56 dp com 8 dp entre eles. O layout cresce para baixo e quebra linhas; nunca corta texto, exceto o título da barra superior, que tem uma linha só (seção 7.2). | RNF-01, RNF-02, RNF-04, RF-36 |
| P4  | Situação sempre em três sinais  | Pago, Pendente e Atrasado aparecem com ícone + palavra + cor, nunca só a cor.                                                                                                                                                                                                            | RNF-03, RNF-06, RN-12         |
| P5  | Sem gestos obrigatórios         | Nada depende de arrastar, deslizar ou pressionar e segurar. Folhas inferiores fecham pelo botão "Cancelar"; o onboarding avança pelo botão "Próximo".                                                                                                                                    | RNF-05                        |
| P6  | Errar sem medo                  | Ações destrutivas ficam longe das ações frequentes (na tela de edição), pedem confirmação com verbo explícito ("Apagar", "Remover") e o pagamento tem "Desfazer" por 10 s.                                                                                                               | RNF-08, RF-24, RF-10, RF-18   |
| P7  | Caminho curto para o uso diário | Registrar pagamento: tocar na vaquinha, tocar em "Marcar como pago", tocar em "Confirmar pagamento" = 3 toques. Data de hoje já vem preenchida.                                                                                                                                          | RNF-07, RF-21, HU-04          |
| P8  | Palavras do dia a dia           | "Falta pagar", "Já pagaram", "Apagar", "Semana de 30/11 a 06/12". Nada de "inadimplente", "deletar", "período 12" ou "recorrência" na interface.                                                                                                                                         | RNF-09, RN-17                 |

Navegação plana em pilha (cada tela abre por cima da anterior e volta com "Voltar" ou o botão Voltar do Android): o app tem só uma tarefa central, e abas ou menu lateral esconderiam opções da persona. Somente retrato, larguras de 320 a 480 dp (RNF-25, RNF-26).

## 2. Arquitetura de informação: mapa de telas e navegação

A navegação é uma pilha plana de 12 telas e 1 folha modal, com o Detalhe da vaquinha no centro; não há menu lateral nem barra de abas, porque o app tem uma só tarefa central e menus escondidos são o que mais atrapalha a persona.

![mapa de telas · 12 telas, 1 folha modal, 1 app externo](img/design-mapa-de-telas.png)

*Figura: mapa de telas · 12 telas, 1 folha modal, 1 app externo*

Tracejado = não é tela própria (a folha de pagamento abre por cima do Detalhe ou do Histórico; o WhatsApp também abre direto pelo botão Cobrar de cada linha). O botão Voltar do Android e o Voltar escrito fazem a mesma coisa; nenhuma tela fica a mais de 3 toques do Início.

## 3. Jornadas principais: criar vaquinha, registrar pagamento, cobrar

As três jornadas têm 4 passos cada e nenhuma pede mais do que um formulário curto; registrar pagamento, a mais frequente, fecha em 3 toques a partir do Início (RNF-07).

![jornadas principais · 3 trilhas de 4 passos](img/design-jornadas.png)

*Figura: jornadas principais · 3 trilhas de 4 passos*

A trilha B é a que define a arquitetura: a folha modal mantém o relatório visível atrás, e o Desfazer de 10 s substitui um diálogo de confirmação extra. Na trilha C, o app não sabe se a mensagem foi enviada; ele só avança para a próxima pessoa quando a Dona Lúcia toca em Próximo.

## 4. Design system

O design system é Material 3 com quatro ajustes para a persona: texto mínimo de 18 sp, alvos de 56 dp, um azul único para ação e três cores de situação (verde, âmbar, vermelho) que sempre andam com ícone e palavra. Todos os pares abaixo foram calculados pela fórmula de contraste da WCAG 2.2.

### 4.0 Identidade visual

A marca é confiável, acolhedora e simples: deve parecer o caderno de tesouraria bem cuidado da Dona Lúcia, não um banco nem um jogo. Ela vive em quatro decisões.

| Elemento                           | Decisão                                                                                                                                                                                                                                                                                                   | Por quê                                                                                                                               |
|------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------|
| Personalidade e tom                | Confiável (nada some sem aviso), acolhedora (fala como uma vizinha prestativa, trata por "você"), simples (uma coisa por vez). Sem gírias, sem exclamações em erro, sem infantilizar                                                                                                                      | A persona tem medo de errar; o tom calmo reduz esse medo                                                                              |
| Paleta da marca                    | Azul \#1F4FA3 como cor única da marca e da ação, sobre branco e cinza-azulado claro (#F7F8FB). Verde, âmbar e vermelho ficam reservados para situação de pagamento e nunca entram na marca                                                                                                                | Azul passa confiança e é a cor menos confundida em daltonismo; separar marca de situação evita que "azul" pareça "pago" ou "atrasado" |
| Tipografia                         | Roboto do sistema, títulos em 700 e texto em 400; logotipo "Vaquinha" em 700 e "Fácil" em 400, ambos em \#1F4FA3                                                                                                                                                                                          | Fonte já familiar no Android, ótima em tamanhos grandes, sem custo no APK (RNF-15)                                                    |
| Ícone do app                       | Cabeça de vaquinha vista de frente, com chifres curtos, em traço branco arredondado sobre fundo azul \#1F4FA3; uma das manchas tem a forma de um sinal de "pago" (check). Ícone adaptativo: primeiro plano dentro da zona segura de 66 dp do quadro de 108 dp, mais camada monocromática para ícones temáticos do Android 13+; tudo vetorial (minSdk 26), gerado por `tool/icone/gerar_icone.py`, que também exporta o PNG de 512 px da Play Store | Liga o nome ("vaquinha" = rateio) à tarefa (marcar quem pagou); duas cores e formas grossas continuam legíveis a 48 dp                |
| Nome "Vaquinha Fácil" (provisório) | Diz o que é e promete simplicidade em português comum. Rótulo no launcher: "Vaquinha Fácil"; se truncar em launchers de uma linha, usar "Vaquinha"                                                                                                                                                        | Validar disponibilidade na Google Play e no INPI antes do lançamento                                                                  |
| Ilustrações                        | Só no onboarding e nos estados vazios: pictogramas planos de 2 cores (#1F4FA3 e \#D9E2FF), sem fotos nem personagens                                                                                                                                                                                      | Decoração mínima mantém o foco nos nomes e botões                                                                                     |

### 4.1 Paleta (tema claro, padrão)

| Token                                 | Hex                 | Uso                                       | Contraste verificado                            |
|---------------------------------------|---------------------|-------------------------------------------|-------------------------------------------------|
| primary                               | \#1F4FA3            | Botões principais, links, foco            | 7,76:1 com branco; 7,31:1 sobre a página        |
| onPrimary                             | \#FFFFFF            | Texto em botão principal                  | 7,76:1                                          |
| primaryContainer / onPrimaryContainer | \#D9E2FF / \#0A2A66 | Botão tonal, selo "Semana atual"          | 10,59:1                                         |
| surface (página)                      | \#F7F8FB            | Fundo das telas                           | base                                            |
| surfaceContainerLowest (cartão)       | \#FFFFFF            | Cartões, linhas, folhas                   | base                                            |
| surfaceContainer                      | \#EEF0F5            | Barra de período, barra inferior fixa     | base                                            |
| onSurface                             | \#1B1C1F            | Texto principal                           | 16,04:1 na página; 14,94:1 em \#EEF0F5          |
| onSurfaceVariant                      | \#44474F            | Texto secundário (telefone, datas)        | 8,75:1 na página; 8,15:1 em \#EEF0F5            |
| outline                               | \#74777F            | Borda de campo e de botão contornado      | 4,48:1 no branco; 3,93:1 em \#EEF0F5 (mín. 3:1) |
| outlineVariant                        | \#C4C6D0            | Divisórias decorativas apenas             | sem exigência                                   |
| success (extensão)                    | \#1B6B32            | Ícone e texto "Pago"                      | 6,57:1 no branco                                |
| successContainer / onSuccessContainer | \#D7F2DD / \#0F4A22 | Selo "Pago"                               | 8,72:1                                          |
| warning (extensão)                    | \#8A4B00            | Ícone "Pendente"                          | 6,80:1 no branco                                |
| warningContainer / onWarningContainer | \#FFEDCC / \#5C3200 | Selo "Pendente"                           | 9,54:1                                          |
| error                                 | \#B3261E            | "Atrasado", erro de campo, botão "Apagar" | 6,54:1 com branco                               |
| errorContainer / onErrorContainer     | \#FCE3E0 / \#7A1712 | Selo "Atrasado"                           | 8,78:1                                          |
| inverseSurface / onInverseSurface     | \#303034 / \#F2F0F4 | Snackbar                                  | 11,61:1                                         |
| inversePrimary                        | \#ADC6FF            | Ação "Desfazer" na snackbar               | 7,70:1 sobre \#303034                           |

Tema escuro (segue o sistema; mesmos papéis): surface \#121316, surfaceContainer \#1E2023, onSurface \#E3E2E6 (14,41:1), onSurfaceVariant \#C4C6D0 (10,91:1), outline \#8E9099 (5,84:1), primary \#ADC6FF com onPrimary \#002E6B (10,88:1 na página; 7,67:1 no botão), success \#8CD9A0 (11,10:1), successContainer \#0F3D1C / \#B6F0C3 (9,53:1), warning \#FFB95C (10,92:1), warningContainer \#4A2A00 / \#FFDDB0 (10,00:1), error \#FFB4AB com onError \#690005 (10,94:1 / 7,72:1), errorContainer \#5C1410 / \#FFDAD5 (10,39:1), inverseSurface \#E3E2E6 / \#303034 (10,19:1), inversePrimary \#1F4FA3 (6,02:1).

### 4.2 Tipografia

Fonte Roboto do sistema (sem fonte embarcada, RNF-15), algarismos tabulares nos valores e datas. Nenhum estilo fica abaixo de 18 sp (RNF-01); títulos começam em 22 sp.

| Estilo M3      | Tamanho / altura de linha | Peso | Uso                                                                                                   |
|----------------|---------------------------|------|-------------------------------------------------------------------------------------------------------|
| headlineMedium | 28 / 36 sp                | 700  | Número do resumo ("15 de 20 pagaram")                                                                 |
| headlineSmall  | 26 / 32 sp                | 700  | Títulos do onboarding e de estado vazio                                                               |
| titleLarge     | 22 / 28 sp                | 700  | Título da barra superior, título do cartão de vaquinha, cabeçalho de seção, título de diálogo e folha |
| titleMedium    | 20 / 28 sp                | 600  | Nome do participante                                                                                  |
| bodyLarge      | 18 / 26 sp                | 400  | Texto corrido, valores de campo                                                                       |
| bodyMedium     | 18 / 26 sp                | 400  | Texto secundário (telefone, "Pago em 28/11/2026")                                                     |
| bodySmall      | 18 / 24 sp                | 400  | Texto de ajuda e de erro de campo                                                                     |
| labelLarge     | 18 / 24 sp                | 600  | Rótulos de botão                                                                                      |
| labelMedium    | 18 / 24 sp                | 600  | Selos de situação, rótulo acima do campo                                                              |

Tamanho do texto do app (RF-36): Normal = 1,0; Grande = 1,15; Muito grande = 1,3. O fator do app multiplica o tamanho antes da escala do sistema (que no Android 14+ não é linear), e o resultado nunca passa de 2,6 vezes o tamanho base. Sem mínimo: quem usa fonte menor no sistema é respeitado. Exemplo: texto de 18 sp em "Muito grande" com o sistema a 200% em escala linear renderiza a 46,8 sp.

### 4.3 Espaçamento, formas e elevação

- Grade de 8 dp: tokens 4 (só ícone e texto), 8, 16, 24, 32, 48 dp.

- Margem lateral da tela: 16 dp (cabe em 320 dp). Espaço interno de cartão e folha: 16 dp. Entre cartões: 16 dp. Entre alvos de toque vizinhos: 16 dp, nunca menos de 8 dp (RNF-02).

- Raios: 8 dp (selos), 12 dp (botões e campos), 16 dp (cartões), 28 dp (diálogos e topo da folha inferior).

- Elevação: telas e cartões em nível 0 (cartão separado da página pelo tom branco e borda \#C4C6D0 de 1 dp); barra inferior fixa nível 2; folha inferior nível 1; diálogo e snackbar nível 3. Sem gradientes.

- Ícones Material Symbols Rounded de 24 dp em botões e 20 dp nos selos, sempre ao lado de texto.

### 4.4 Componentes

| Componente                       | Anatomia e medidas                                                                                                                                                                                                                                                                                                    | Estados e regras                                                                                                                                                                                                                                                    |
|----------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Botão principal                  | FilledButton, altura 56 dp, raio 12, texto 18 sp/600, ícone 24 dp à esquerda, padding horizontal 24 dp; largura total quando fica na barra inferior fixa                                                                                                                                                              | Pressionado: sobreposição 12%. Nunca desabilitado sem explicação: em vez de cinza, o toque abre o motivo (ex.: limite atingido)                                                                                                                                     |
| Botão secundário                 | OutlinedButton, 56 dp, borda 1,5 dp outline \#74777F, texto primary                                                                                                                                                                                                                                                   | Usado em "Cobrar", "Semana anterior", "Cobrar todos"                                                                                                                                                                                                                |
| Botão de texto                   | TextButton, alvo mínimo 56 × 56 dp                                                                                                                                                                                                                                                                                    | "Cancelar", "Voltar", "Ver pagamento"                                                                                                                                                                                                                               |
| Botão destrutivo                 | OutlinedButton com texto e borda error na tela de edição; FilledButton error (#B3261E, texto branco) dentro do diálogo de confirmação                                                                                                                                                                                 | Só aparece em telas de edição e diálogos (P6)                                                                                                                                                                                                                       |
| Botão Voltar                     | TextButton na barra superior: seta 24 dp + "Voltar" 18 sp, 56 dp de altura                                                                                                                                                                                                                                            | Substitui o ícone sozinho do AppBar (RNF-05)                                                                                                                                                                                                                        |
| Cartão de vaquinha               | Card branco, raio 16, padding 16; título 22 sp (quebra em até 3 linhas, sem reticências), "Semana de 30/11 a 06/12" 18 sp, barra de progresso 8 dp, "15 de 20 pagaram" 18/600, linha de situação com ícone ("Faltam 5" ou "Todos pagaram"), "Abrir" + seta à direita; altura mínima 120 dp; o cartão inteiro é o alvo | Variante "Encerrada": selo neutro com cadeado; variante "Começa em 05/01"                                                                                                                                                                                           |
| Linha de participante (pendente) | Padding 16; nome 20/600 + telefone 18 sp; selo de situação; com valor e pagamento parcial, "Falta R\$ 6,00" 18 sp abaixo do selo (RN-21); abaixo, "Marcar como pago" (FilledButton, flex 3) e "Cobrar" (OutlinedButton, flex 2) lado a lado com 16 dp entre eles                                                                                                                                    | Rótulos podem quebrar em 2 linhas (o botão cresce a partir de 56 dp); se ainda não couberem, os dois botões empilham em largura total. Tocar no nome abre o histórico                                                                                               |
| Linha de participante (pago)     | Nome 20/600, selo "Pago", "Pago em 28/11/2026" 18 sp, TextButton "Ver pagamento"                                                                                                                                                                                                                                      | Sem botão de cobrança                                                                                                                                                                                                                                               |
| Selo de situação                 | Altura 36 dp, raio 8, padding 12, ícone 20 + palavra 18/600                                                                                                                                                                                                                                                           | Pago: check_circle, \#D7F2DD / \#0F4A22. Pendente: schedule, \#FFEDCC / \#5C3200. Atrasado: error, \#FCE3E0 / \#7A1712. Encerrada: lock, \#E3E2E6 / \#1B1C1F. Não é tocável                                                                                         |
| Barra de período                 | Faixa \#EEF0F5, padding 16; "Semana de 24/11 a 30/11" 22/700 centralizado; selo "Semana atual" ou "Semana passada"; abaixo, "Semana anterior" e "Próxima semana" (OutlinedButton, metade da largura cada, 56 dp ou mais; o rótulo quebra em 2 linhas, "Semana / anterior", e os botões empilham se ainda não couber)  | "Próxima semana" não aparece 3 semanas depois da atual (RF-29) e "Semana anterior" não aparece na primeira semana; o outro botão não muda de lugar. Fora da semana atual, antes ou depois, aparece "Voltar para esta semana". Vaquinha sem recorrência: barra mostra "Período único" sem botões (HU-02) |
| Resumo do período                | Card; "15 de 20 pagaram" 28/700; barra de progresso 12 dp (verde sobre \#C4C6D0); "Faltam 5 pessoas"; com valor na vaquinha, "Arrecadado: R\$ 150,00 · Falta: R\$ 50,00" (arrecadado é o que os saldos cobrem na semana, RN-21); sem valor na vaquinha, só "Arrecadado", e apenas se algum pagamento tiver valor; "Compartilhar resumo" fica no fim da lista, para o resumo caber na primeira tela                                                                        | Todos pagaram: ícone check + "Todos pagaram esta semana"                                                                                                                                                                                                            |
| Diálogo de confirmação           | AlertDialog raio 28, padding 24; título em forma de pergunta 22/700; texto 18 sp; botões empilhados em largura total, ação destrutiva por cima e "Cancelar" embaixo                                                                                                                                                   | Toque fora = cancelar. Verbo explícito no botão ("Apagar", "Remover", "Encerrar"), nunca "OK" ou "Sim"                                                                                                                                                              |
| Snackbar com Desfazer            | Flutuante, margem 16, fundo \#303034, texto 18 sp \#F2F0F4, ação "Desfazer" \#ADC6FF 18/700 com alvo de 56 dp; duração 10 s                                                                                                                                                                                           | Aparece acima da barra inferior fixa; uma por vez (a nova substitui a anterior)                                                                                                                                                                                     |
| Campo de formulário              | Rótulo fixo acima do campo (18/600, com "(opcional)" quando for o caso), campo contornado de 56 dp mín., raio 12, borda 1,5 dp \#74777F, foco 2,5 dp primary, texto 18 sp; ajuda e erro abaixo, 18 sp                                                                                                                 | Erro: borda 2 dp error + ícone + frase de correção. Sem rótulo flutuante (encolheria a 12 sp)                                                                                                                                                                       |
| Seletor de data do pagamento     | Caixa com a data por extenso ("Hoje, terça, 01/12/2026") 20/600; botões "Dia anterior" e "Dia seguinte" de 56 dp; TextButton "Escolher no calendário"                                                                                                                                                                 | "Dia seguinte" some quando a data é hoje (RN-11). O calendário M3 abre com lastDate = hoje e firstDate = um ano antes do início da semana (ou de hoje, o que vier antes)                                                                                                                                                                          |
| Campo de data da vaquinha        | Campo somente leitura que abre o calendário M3 (pt_BR, dd/mm/aaaa), de um ano antes a um ano depois de hoje para o início (até cinco anos depois para o fim); TextButton "Tirar data" quando opcional                                                                                                                                                                                                           | Bloqueado com cadeado e explicação quando há pagamentos (RN-05)                                                                                                                                                                                                     |
| Aviso na tela                    | Card errorContainer, warningContainer ou primaryContainer com ícone 24, texto 18 sp e botão de texto opcional                                                                                                                                                                                                         | Vaquinha encerrada, limite atingido, data bloqueada                                                                                                                                                                                                                 |
| Estado vazio                     | Ícone 48 dp, título 26 sp, texto 18 sp, um botão principal                                                                                                                                                                                                                                                            | Uma frase que diz o próximo passo                                                                                                                                                                                                                                   |

## 5. Especificação de telas

São 12 telas e 1 folha modal; o Detalhe da vaquinha é o coração do app, porque é nele que a Dona Lúcia vê quem falta, marca e cobra. Regras comuns a todas: barra superior de uma linha só, com "Voltar" escrito à esquerda, título de 22 sp no meio (com reticências se não couber) e as ações, como "Editar", no canto direito; ação principal na barra inferior fixa; carregando = nada nos primeiros 300 ms, depois indicador circular com "Carregando…"; erro = aviso com "Tentar de novo"; sucesso = snackbar de 4 s (10 s quando tem "Desfazer").

### 5.1 Onboarding (/boas-vindas)

Objetivo: explicar o app em 3 telas na primeira abertura, sem bloquear quem tem pressa (RF-37).

- **Conteúdo**: "1 de 3" em texto no topo; pictograma de 160 dp; título de 26 sp; uma frase de 18 sp. Telas: "Saiba quem já pagou", "Marque com um toque", "Lembre pelo WhatsApp".

- **Ações**: "Pular" (TextButton, canto superior direito) e "Próximo" (principal); na 3ª tela, "Começar". Deslizar também troca, mas nunca é necessário.

- **Estados**: só aparece uma vez; reaparece por "Ver a apresentação de novo" em Ajustes.

### 5.2 Início — Minhas vaquinhas (/)

Objetivo: mostrar todas as vaquinhas e, em cada uma, quantos pagaram nesta semana (RF-05, RF-11).

- **Conteúdo em ordem**: barra superior "Minhas vaquinhas" + "Ajustes"; cartões das vaquinhas ativas, ordem da mais recente usada para a menos; botão "Mostrar encerradas (n)" que expande os cartões encerrados abaixo; no fim da lista, botão contornado "Relatórios" (abre a 5.12). Ele fica fora da barra porque, com duas ações, o título viraria "Minh…" numa tela de 360 dp.

- **Ação principal**: "Nova vaquinha" na barra inferior fixa. Tocar no cartão abre o Detalhe (1º dos 3 toques do RNF-07).

- **Estados**: vazio = "Você ainda não tem vaquinhas" + "Criar minha primeira vaquinha" (a barra inferior some para não duplicar); cartão "Começa em 05/01" (RN-04); cartão "Encerrada"; todos pagaram = linha verde "Todos pagaram".

- **Requisitos**: RF-05, RF-11, HU-01, RNF-07.

![wireframe · Início (Minhas vaquinhas)](img/design-wireframe-inicio.png)

*Figura: wireframe · Início (Minhas vaquinhas)*

Com duas vaquinhas, a Dona Lúcia vê as duas inteiras na primeira tela; com mais, a lista rola e o botão Nova vaquinha continua no mesmo lugar.

### 5.3 Nova vaquinha / Editar vaquinha (/vaquinhas/nova, /vaquinhas/:vaquinhaId/editar)

Objetivo: criar uma vaquinha preenchendo só o nome; o resto é opcional e fica visível, mas recolhido (RF-01 a RF-04, RF-06 a RF-10).

- **Conteúdo em ordem**: "Nome da vaquinha"; "Como é a cobrança?" com dois botões segmentados "Toda semana" / "Uma vez só" (padrão: Toda semana); se Toda semana, "Primeira semana começa em" (padrão hoje) e "Quantos dias tem cada semana" com dois botões segmentados "7 dias" / "5 dias" (padrão: 7 dias; com 5, a ajuda vira "Cada semana tem 5 dias, como de segunda a sexta. A próxima começa 7 dias depois.", RN-02); expansor "Mais opções (data de fim, limite, valor e Pix)" com Data de fim, Limite de pessoas (até 3 dígitos), "Como é o valor" com dois botões segmentados "Por pessoa" / "Total a dividir" (padrão: Por pessoa), e o campo de valor, com rótulo "Valor por pessoa", "Total de cada semana" (semanal) ou "Valor total" (uma vez só) (RF-06, RN-22; com total, a ajuda diz "Dividido entre quem participa de cada semana. Os centavos são arredondados para cima."; teclado numérico, prefixo "R\$ " e máscara que enche pelos centavos, como em banco: 1500 vira 15,00; na edição com pagamentos, ao mudar o valor, a ajuda diz "O novo valor vale a partir da semana de {dd/mm}.", RN-20), Chave Pix (máscara que acompanha o que se digita: CPF, CNPJ e celular ganham pontuação; e-mail e chave aleatória ficam como foram digitados; é gravada no formato do tipo reconhecido). Na edição: expansor aberto, botão "Mensagem de cobrança" (RF-34) e, no fim, separados por 48 dp, "Encerrar vaquinha" e "Apagar vaquinha" (contornados).

- **Ação principal**: "Salvar vaquinha" na barra inferior. Validação ao salvar, com foco e rolagem no primeiro campo com erro.

- **Estados**: data de início bloqueada com cadeado e aviso quando já há pagamentos (RN-05), mas os dias da semana seguem livres; limite menor que o atual = erro no campo (RN-06); vaquinha encerrada = aviso no topo com "Reabrir" (apaga o encerramento manual; se a data de fim já passou, pede uma nova data de fim ou nenhuma, RN-14); data de fim antes de uma semana com pagamento = erro no campo (RN-19); valor apagado quando já há pagamentos = erro no campo "Não dá para tirar o valor porque já há pagamentos. Você pode mudar o valor." (RN-20); valor novo quando a vaquinha termina na semana atual, já começada = erro no campo "A vaquinha não tem próxima semana para o valor novo." (RN-20); chave Pix que não é CPF, CNPJ, celular, e-mail nem chave aleatória = erro no campo (RF-07); sair com alterações = diálogo "Sair sem salvar?".

- **Requisitos**: HU-01, HU-02, HU-10, HU-11, HU-13, RN-05, RN-06, RN-13, RN-14, RN-19, RN-20, RN-22.

### 5.4 Detalhe da vaquinha — relatório do período (/vaquinhas/:vaquinhaId?semana=n)

Objetivo: mostrar, para uma semana, quem falta pagar e quem já pagou, e deixar marcar e cobrar ali mesmo (RF-12, RF-28 a RF-31).

- **Conteúdo em ordem**: barra superior com "Voltar", o título da vaquinha (22 sp, na mesma linha, com reticências se não couber) e "Editar" no canto superior direito; barra de período; resumo ("15 de 20 pagaram", progresso, valores); busca "Buscar pelo nome" só com mais de 10 participantes (RF-20); seção "Falta pagar (n)" com "Cobrar todos (n)" (n conta só quem pode ser cobrado: semana já começada e pessoa que não saiu) e as linhas pendentes, ordem alfabética; seção "Já pagaram (n)" com as linhas pagas, ordem de data de pagamento mais recente primeiro; ao fim, "Compartilhar resumo". Com valor, quem pagou só parte da semana fica em "Falta pagar" com "Falta R\$ X", e "Já pagaram" mostra a data do pagamento que quitou a semana (RN-21).

- **Ações**: "Marcar como pago" (abre a folha, 2º toque); "Cobrar" (abre o WhatsApp direto, RF-32); "Ver pagamento" (folha em edição); tocar no nome (Histórico); "Adicionar participante" na barra inferior fixa.

- **Estados**: sem participantes = estado vazio com "Adicionar participante"; todos pagaram = "Todos pagaram esta semana" no lugar da seção Falta pagar; semana passada = selos "Atrasado" e "Voltar para esta semana"; período único = sem botões de semana (HU-02); começa no futuro = "Começa em 05/01" e marcação antecipada permitida (RN-04), sem "Cobrar" nem "Cobrar todos"; o mesmo vale para as até 3 semanas depois da atual (RF-29); pessoa que saiu = sem "Cobrar"; encerrada = aviso no topo e barra inferior troca para "Reabrir vaquinha" (RN-14); limite atingido = "Adicionar participante" continua visível e, ao tocar, abre o diálogo de limite (HU-03), nunca um botão cinza; busca ativa = só esconde as linhas que não batem com o nome (sem diferenciar acentos nem maiúsculas), com "Limpar busca" abaixo do campo; cabeçalhos, contagens e "Cobrar todos" seguem a semana inteira, mesmo sem linhas visíveis abaixo; nenhum nome bate = "Ninguém com esse nome." (lido pelo TalkBack); "Limpar busca" devolve o foco ao campo; se o campo some (semana com 10 pessoas ou menos), a busca é apagada.

- **Requisitos**: HU-04 a HU-08, HU-12, HU-13, RF-12, RF-20, RF-28 a RF-33, RF-38, RN-12, RN-21, RNF-06, RNF-07.

![wireframe · Detalhe da vaquinha, semana atual](img/design-wireframe-detalhe.png)

*Figura: wireframe · Detalhe da vaquinha, semana atual*

Na primeira tela cabem a semana, o resumo e a primeira pessoa de Falta pagar com os dois botões; o resto rola, com a ação Adicionar participante sempre fixa embaixo.

### 5.5 Registrar pagamento (folha inferior modal)

Objetivo: confirmar o pagamento com a data de hoje já escolhida, em um toque (RF-21 a RF-26). É folha e não tela para manter a lista visível atrás e deixar claro que se volta para ela.

- **Conteúdo em ordem**: título "Confirmar pagamento"; nome da pessoa (20/600) e "Semana de 24/11 a 30/11"; "Data do pagamento" com o seletor ("Hoje, terça, 01/12/2026", "Dia anterior", "Dia seguinte" quando não for hoje, "Escolher no calendário"); expansor "Mais detalhes (opcional)" com Valor pago (com a mesma máscara do valor da vaquinha, RF-25), Forma de pagamento Pix / Dinheiro / Outro e Observação (RF-26). Com valor na vaquinha (RN-21): "Valor pago" sai do expansor e fica acima da data, obrigatório, já com o que falta até a semana escolhida (ou com o que está em aberto, quando a folha abre por "Adicionar contribuição"); abaixo dele, "O valor quita primeiro a semana mais antiga em aberto."; com semanas em atraso antes da escolhida, aviso "Inclui a semana de 23/11, em atraso, que é quitada primeiro." (RF-23).

- **Ação principal**: "Confirmar pagamento" (3º toque) em largura total; "Cancelar" logo abaixo. Ao confirmar: a folha fecha, a linha desce para "Já pagaram" em 300 ms, snackbar "Pagamento de Maria Souza marcado." com "Desfazer" por 10 s (RF-24). Se outro toque já gravou o pagamento, a folha passa para o modo edição (RN-08).

- **Modo edição** ("Ver pagamento" ou RN-08): título "Pagamento de Maria Souza", botões "Salvar alteração" e "Desfazer pagamento" (com diálogo de confirmação). Com valor, "Ver pagamento" abre o pagamento que quitou a semana, e o diálogo de desfazer diz "O valor sai do saldo de {nome}, e as semanas que ele quitava voltam a ficar em aberto."

- **Estados**: data futura impossível (RN-11); erro de gravação = aviso na própria folha com "Tentar de novo", que repete a operação que falhou (salvar ou desfazer, sem pedir a confirmação de novo), sem perder o que foi escolhido; erro no valor ou na observação = "Mais detalhes" abre sozinho; fonte grande = a folha rola por dentro até 90% da altura.

- **Requisitos**: HU-04, HU-05, HU-13, RF-21 a RF-26, RN-08, RN-11, RN-21, RNF-07, RNF-13.

![wireframe · folha Registrar pagamento e snackbar](img/design-wireframe-registrar-pagamento.png)

*Figura: wireframe · folha Registrar pagamento e snackbar*

No caso comum (pagou hoje) a Dona Lúcia só confere o nome e toca em Confirmar pagamento; a data e os detalhes ficam para quando ela precisar.

### 5.6 Adicionar / Editar participante (/vaquinhas/:vaquinhaId/participantes/novo, …/editar)

Objetivo: cadastrar uma pessoa com nome e telefone em menos de 30 segundos (RF-13 a RF-19).

- **Conteúdo em ordem**: "Escolher da agenda" (contornado, RF-15, com a explicação "Buscar na agenda" antes do pedido do Android, só enquanto o app ainda não tem acesso, RNF-22; preenche o nome e o primeiro celular válido, e contato sem nome não apaga o nome digitado); "Nome"; "Telefone com DDD" (teclado de telefone, máscara (11) 98765-4321, RN-15); "Participa desde" (campo de data, RF-13, RF-17, RN-10): na adição, hoje por padrão, calendário do início da vaquinha até hoje, com a ajuda "Mude se a pessoa já participava antes de hoje."; na edição, a data gravada, com a ajuda "A pessoa deve as semanas a partir desta data.", e o calendário vai só até a menor data entre hoje, a saída e o último dia do primeiro período pago (na semana de 5 dias, o domingo seguinte, RN-10), com a ajuda explicando o motivo ("Já há pagamento da semana que começa em {dd/mm/aaaa}, então a data vai até {dd/mm/aaaa}."; no período único, "Já há pagamento e a vaquinha termina em {dd/mm/aaaa}, então a data vai até esse dia."; ou "A pessoa saiu em {dd/mm/aaaa}, então a data vai até esse dia.").

- **Contribuições** (só na edição, com valor na vaquinha, RF-25): título "Contribuições"; "Pagou R\$ 30,00 até agora. Crédito: R\$ 10,00." (ou "Em aberto: R\$ …", ou "Em dia"); um cartão por pagamento, mais recente primeiro, com o valor (ou "Valor da semana", para marca antiga sem valor), a data e a forma; tocar no cartão abre a folha em edição; "Adicionar contribuição" (contornado) abre a folha de pagamento sem semana. Sem pagamentos, "Nenhuma contribuição ainda."

- **Ação principal**: "Salvar participante". Na adição, depois de salvar, snackbar "Participante adicionado." e volta ao Detalhe com a pessoa na lista. Na edição, "Remover da vaquinha" no fim (contornado, cor de erro, diálogo).

- **Estados**: telefone incompleto; telefone repetido = diálogo "Telefone já cadastrado" (RF-19); limite atingido = a tela nem abre (HU-03); permissão de contatos negada = aviso "Sem acesso à agenda. Digite o nome e o telefone.".

- **Requisitos**: HU-03, HU-09, HU-11, HU-13, RF-13 a RF-19, RF-25, RN-07, RN-09, RN-10, RN-21.

### 5.7 Histórico do participante (/vaquinhas/:vaquinhaId/participantes/:participanteId)

Objetivo: ver todas as semanas de uma pessoa, com a data de cada pagamento (RF-27).

- **Conteúdo em ordem**: nome (22 sp), telefone, "Participa desde 03/11/2026" (e "Saiu em …" se removida); com valor, cartão de saldo com "Pagou R\$ 35,00 até agora" e "Crédito: R\$ 15,00", "Em aberto: R\$ …" ou "Em dia" (RN-21); botões "Cobrar" e "Editar"; lista de semanas, das 3 seguintes à atual até a primeira, mais recente primeiro (RF-27): "Semana de 24/11 a 30/11" + selo + "Pago em 25/11/2026" ou botão "Marcar como pago" nas semanas sem pagamento. Com valor, a semana futura já coberta mostra "Coberta pelo crédito"; a semana sem cobertura, "A pagar R\$ 10,00"; a coberta em parte, "Falta R\$ 5,00".

- **Ações**: "Marcar como pago" em semanas antigas (RF-23); "Ver pagamento" em semanas pagas.

- **Estados**: sem semanas ainda = "Ainda não começou nenhuma semana para esta pessoa."; pessoa removida = aviso no topo, sem "Cobrar"; semana atual já paga = sem "Cobrar" (RF-32 cobra só quem está pendente).

- **Requisitos**: HU-13, RF-23, RF-27, RN-09, RN-10, RN-21.

### 5.8 Cobrar todos em sequência (/vaquinhas/:vaquinhaId/cobrar?semana=n)

Objetivo: mandar a cobrança para cada pendente, um de cada vez, sem se perder (RF-33).

- **Conteúdo em ordem**: "Cobrar quem falta"; progresso "2 de 5" em texto + barra; cartão da pessoa da vez (nome, telefone, prévia da mensagem em 18 sp); abaixo, lista compacta de quem já foi ("Aberto" ou "Pulado"). A fila é congelada no início e deixa de fora quem saiu da vaquinha.

- **Ações**: "Abrir WhatsApp de Maria" (principal); "Pular Maria" (texto). Assim que a conversa abre, o principal vira "Próximo: João Lima" ("Terminar" na última pessoa) e aparece "Abrir de novo"; é o que a pessoa vê ao voltar do WhatsApp. Enquanto abre, "Próximo" e "Pular" ficam desativados.

- **Estados**: fim = "Pronto! Você abriu a cobrança de 5 pessoas." ("de 1 pessoa" no singular) + "Voltar para a vaquinha"; sem WhatsApp = compartilhamento do Android com a mesma mensagem e, na volta, o aviso "O WhatsApp não foi encontrado…"; ninguém pendente = a entrada "Cobrar todos" nem aparece, e a rota aberta direto mostra "Ninguém falta pagar nesta semana."

- **Requisitos**: HU-08, RF-32, RF-33, RN-16.

### 5.9 Mensagem de cobrança (/vaquinhas/:vaquinhaId/mensagem)

Objetivo: ajustar o texto da cobrança desta vaquinha (RF-34).

- **Conteúdo**: campo "Texto da mensagem", de várias linhas, com o modelo; "Toque para pôr no texto:" e os botões de campo "Nome", "Vaquinha", "Semana" ("{inicio} a {fim}"; na vaquinha de período único vira "Prazo", com "{fim}"), "Valor", "Pix", que inserem o campo no cursor; "Ver como fica" / "Esconder a prévia", com "Como {nome} vai receber:" para o primeiro participante ativo em ordem alfabética, ou "Maria" quando ainda não há ninguém.

- **Ações**: "Salvar mensagem" (principal; texto vazio ou igual ao padrão volta ao padrão); "Voltar ao texto padrão" (com confirmação; só aparece quando o texto difere do padrão). Sair com mudança = "Sair sem salvar?".

- **Requisitos**: RF-34, RN-16.

### 5.10 Ajustes (/ajustes)

Objetivo: reunir as poucas preferências do app em uma lista curta (RF-35 a RF-37, RNF-23).

- **Conteúdo em ordem**: "Tamanho do texto" com três opções de rádio (Normal, Grande, Muito grande) e caixa "Assim fica o texto" que muda na hora; "Ver a apresentação de novo"; "Cópia de segurança" com uma explicação (guardar fora do celular; o arquivo tem nomes e telefones), "Salvar cópia" e "Restaurar cópia"; "Política de privacidade" (entra com o texto definitivo, antes do lançamento); "Sobre o app", com nome, versão e uma frase sobre o app.

- **Estados**: cópia salva = snackbar "Cópia salva: {arquivo}" (fechar a folha sem salvar não avisa nada); restaurar = escolhe o arquivo e confirma com a data e as contagens da cópia ("Restaurar a cópia de 01/12/2026?"), depois "Cópia restaurada."; arquivo inválido = aviso "Este arquivo não é uma cópia do Vaquinha Fácil."; enquanto salva ou restaura, os dois botões ficam travados.

- **Requisitos**: RF-35, RF-36, RF-37, RNF-23.

### 5.11 Relatório geral (/vaquinhas/:vaquinhaId/relatorio)

Objetivo: mostrar quanto a vaquinha já arrecadou e quanto cada pessoa pagou, somando todos os períodos já começados (RF-38).

- **Conteúdo em ordem**: barra superior "Relatório geral"; cartão de resumo com o nome da vaquinha, "Arrecadado até hoje: R\$ 1.150,00" (28 sp, como o número do resumo da semana), "Falta: R\$ 90,00" e "10 semanas até hoje"; seção "Quanto cada um pagou (n)" com um cartão por pessoa: nome, "Pagou R\$ 80,00", "8 de 10 semanas pagas", "Falta: R\$ 20,00" e, se saiu, "Saiu em 03/11/2026". Ordem: quem pagou mais primeiro; empate por semanas pagas e depois pelo nome. Sem valor por pessoa, o R\$ soma só o que foi anotado, então a ordem é por semanas pagas, depois pelo valor e pelo nome. Com valor, quem pagou adiantado mostra "Crédito: R\$ 10,00".

- **Cálculo**: com valor, o saldo de cada pessoa quita as semanas da mais antiga para a mais nova (RN-21); marca sem valor anotado conta o devido da sua semana (RN-20). "Semanas pagas" conta as semanas já começadas cobertas por inteiro; "Falta" é o que o saldo não cobre até hoje; o que passa é crédito. A pessoa deve os períodos em que participa (RN-09, RN-10).

- **Ações**: tocar no cartão da pessoa abre o Histórico (5.7); "Voltar" leva de novo a Relatórios (5.12).

- **Estados**: sem valor por pessoa nem valor anotado = sem linhas em R\$, só as semanas; sem valor por pessoa = sem "Falta", e quem tem pagamento sem valor anotado ganha a linha "2 pagamentos sem valor anotado", para não parecer que não pagou; ninguém deve = sem "Falta"; período único = sem contagem de semanas, e cada pessoa mostra "Já pagou", "Pagou uma parte" (com valor, RN-21), "Ainda não pagou" ou, se entrou depois do fim da vaquinha (RN-10), "Entrou depois do fim"; vaquinha que ainda não começou = "Nenhuma semana começou ainda"; sem participantes = o mesmo estado vazio do Detalhe.

- **Requisitos**: HU-12, RF-38, RN-09, RN-10, RN-21.

### 5.12 Relatórios (/relatorios)

Objetivo: escolher de qual vaquinha ver o relatório geral, num lugar próprio do Início, sem entrar no Detalhe (RF-38).

- **Conteúdo em ordem**: barra superior "Relatórios"; a frase "Escolha a vaquinha para ver o total arrecadado e quanto cada pessoa pagou."; seção "Ativas (n)" com os mesmos cartões do Início, na mesma ordem; seção "Encerradas (n)" com os cartões encerrados, sempre à mostra (o relatório delas continua consultável, RN-14).

- **Ações**: tocar no cartão abre o Relatório geral (5.11) daquela vaquinha.

- **Estados**: sem vaquinhas = o mesmo estado vazio do Início, sem botão (o botão "Relatórios" nem aparece no Início nesse caso); seção sem cartões não aparece.

- **Requisitos**: HU-12, RF-38, RN-14.

## 6. Microcopy

Todo texto fala como a Dona Lúcia falaria: verbo no início do botão, frase curta, sem termos técnicos (RNF-09). Os textos ficam no arquivo ARB (RNF-28); chaves entre chaves são campos automáticos. Datas sempre dd/mm/aaaa e semanas sempre "Semana de dd/mm a dd/mm" (RN-17).

| Contexto                              | Texto exato                                                                                                                                                                                                                                                                                       |
|---------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Botão voltar (todas as telas)         | Voltar                                                                                                                                                                                                                                                                                            |
| Início · título                       | Minhas vaquinhas                                                                                                                                                                                                                                                                                  |
| Início · ação principal               | Nova vaquinha                                                                                                                                                                                                                                                                                     |
| Início · botão de ajustes             | Ajustes                                                                                                                                                                                                                                                                                           |
| Início · botão de relatórios          | Relatórios                                                                                                                                                                                                                                                                                        |
| Início · vazio                        | Título: "Você ainda não tem vaquinhas" · Texto: "Crie a primeira para começar a marcar quem pagou." · Botão: "Criar minha primeira vaquinha"                                                                                                                                                      |
| Início · seção de encerradas          | Mostrar encerradas ({n}) / Esconder encerradas                                                                                                                                                                                                                                                    |
| Cartão · resumo                       | {pagos} de {total} pagaram · Faltam {n} · Todos pagaram · Começa em {dd/mm} · Encerrada em {dd/mm/aaaa} · Abrir                                                                                                                                                                                   |
| Formulário · título                   | Nova vaquinha / Editar vaquinha                                                                                                                                                                                                                                                                   |
| Formulário · rótulos                  | Nome da vaquinha · Como é a cobrança? ("Toda semana" / "Uma vez só") · Primeira semana começa em · Quantos dias tem cada semana ("7 dias" / "5 dias") · Data de fim (opcional) · Limite de pessoas (opcional) · Como é o valor ("Por pessoa" / "Total a dividir") · Valor por pessoa (opcional) · Total de cada semana (opcional) · Valor total (opcional) · Chave Pix (opcional)                                                                                     |
| Formulário · ajuda                    | Ex.: Oferta da igreja · "A cada 7 dias começa uma nova semana de pagamento." (com 5 dias: "Cada semana tem 5 dias, como de segunda a sexta. A próxima começa 7 dias depois.") · "Deixe em branco se não tiver fim." · "CPF, CNPJ, celular, e-mail ou chave aleatória. A pontuação entra sozinha."                                                                                                                                                                                |
| Formulário · expansor                 | Mais opções (data de fim, limite, valor e Pix)                                                                                                                                                                                                                                                    |
| Formulário · salvar                   | Salvar vaquinha                                                                                                                                                                                                                                                                                   |
| Erro · título vazio ou curto          | Digite um nome para a vaquinha / O nome precisa ter pelo menos 3 letras                                                                                                                                                                                                                           |
| Erro · fim antes do início            | A data de fim deve ser depois do início                                                                                                                                                                                                                                                           |
| Erro · limite abaixo do atual         | O limite não pode ser menor que {n}, o número de participantes de hoje                                                                                                                                                                                                                            |
| Erro · fim antes de semana paga (RN-19) | A data de fim não pode ficar antes de {dd/mm/aaaa}, porque já há pagamentos nessa semana.                                                                                                                                                                                                       |
| Aviso · data bloqueada (RN-05)        | Não dá para mudar a data de início porque já há pagamentos marcados.                                                                                                                                                                                                                              |
| Detalhe · seções                      | Falta pagar ({n}) · Já pagaram ({n})                                                                                                                                                                                                                                                              |
| Detalhe · período                     | Semana de {dd/mm} a {dd/mm} · Semana atual · Semana passada · Semana anterior · Próxima semana · Voltar para esta semana · Período único · Começa em {dd/mm}                                                                                                                                      |
| Detalhe · resumo                      | {pagos} de {total} pagaram · Faltam {n} pessoas · Arrecadado: R\$ {valor} · Falta: R\$ {valor} · Compartilhar resumo                                                                                                                                                                              |
| Detalhe · busca (RF-20)               | Buscar pelo nome · Limpar busca · Ninguém com esse nome. |
| Relatório geral (RF-38)               | Relatório geral · Arrecadado até hoje: R\$ {valor} · Falta: R\$ {valor} · {n} semanas até hoje (1 semana até hoje; Nenhuma semana começou ainda) · Quanto cada um pagou ({n}) · Pagou R\$ {valor} · Crédito: R\$ {valor} · {pagas} de {devidas} semanas pagas (de 1 semana paga; Nenhuma semana para pagar ainda) · {n} pagamentos sem valor anotado (1 pagamento sem valor anotado) · Já pagou · Pagou uma parte · Ainda não pagou · Entrou depois do fim · Saiu em {dd/mm/aaaa} |
| Relatórios (RF-38)                    | Relatórios · Escolha a vaquinha para ver o total arrecadado e quanto cada pessoa pagou. · Ativas ({n}) · Encerradas ({n}) |
| Detalhe · todos pagaram               | Todos pagaram esta semana                                                                                                                                                                                                                                                                         |
| Detalhe · sem participantes           | Título: "Ninguém na vaquinha ainda" · Texto: "Adicione as pessoas que vão contribuir." · Botão: "Adicionar participante"                                                                                                                                                                          |
| Detalhe · linha                       | Marcar como pago · Cobrar · Pago em {dd/mm/aaaa} · Ver pagamento                                                                                                                                                                                                                                  |
| Detalhe · cobrar todos                | Cobrar todos ({n})                                                                                                                                                                                                                                                                                |
| Selos de situação                     | Pago · Pendente · Atrasado · Encerrada                                                                                                                                                                                                                                                            |
| Aviso · vaquinha encerrada            | Esta vaquinha foi encerrada em {dd/mm/aaaa}. Você ainda pode ver e marcar pagamentos das semanas que já existem. · Botão: Reabrir vaquinha                                                                                                                                                        |
| Limite atingido (HU-03)               | Esta vaquinha já tem {n} participantes, o limite máximo. · Botões: "Mudar o limite" / "Entendi"                                                                                                                                                                                                   |
| Participante · título                 | Adicionar participante / Editar participante                                                                                                                                                                                                                                                      |
| Participante · rótulos                | Nome · Telefone com DDD · Participa desde · Escolher da agenda · Salvar participante                                                                                                                                                                                                                                |
| Erro · nome                           | Digite o nome da pessoa / O nome precisa ter pelo menos 2 letras                                                                                                                                                                                                                                  |
| Erro · telefone                       | Telefone incompleto. Inclua o DDD. / Este número não parece um telefone do Brasil.                                                                                                                                                                                                                |
| Erro · data de entrada                | A data não pode ser depois de hoje / A data não pode ser antes de {dd/mm/aaaa}, quando a vaquinha começou / A data não pode ser depois de {dd/mm/aaaa}, quando a pessoa saiu / A data não pode ser depois de {dd/mm/aaaa}, por causa de um pagamento já marcado |
| Telefone repetido (RF-19)             | Título: "Telefone já cadastrado" · Texto: "{nome} já usa este telefone nesta vaquinha. Quer cadastrar mesmo assim?" · Botões: "Cadastrar mesmo assim" / "Cancelar"                                                                                                                                |
| Pedido de contatos (RNF-22)           | Título: "Buscar na agenda" · Texto: "Para buscar o nome e o telefone na sua agenda, o Android vai pedir permissão. O app só lê o contato que você escolher." · Botões: "Continuar" / "Agora não"                                                                                                                                      |
| Folha de pagamento · título           | Confirmar pagamento                                                                                                                                                                                                                                                                               |
| Folha de pagamento · textos           | {nome} · Semana de {dd/mm} a {dd/mm} · Data do pagamento · Hoje, {dia da semana}, {dd/mm/aaaa} · Dia anterior · Dia seguinte · Escolher no calendário · Mais detalhes (opcional) · Valor pago · O valor quita primeiro a semana mais antiga em aberto. · Inclui a semana de {dd/mm}, em atraso, que é quitada primeiro. (Inclui as semanas de {dd/mm, dd/mm e dd/mm}, em atraso, que são quitadas primeiro.) · Forma de pagamento: Pix / Dinheiro / Outro · Observação                                           |
| Folha de pagamento · botões           | Confirmar pagamento · Cancelar · (edição) Salvar alteração · Desfazer pagamento                                                                                                                                                                                                                   |
| Snackbar · pagamento                  | Pagamento de {nome} marcado. · Ação: Desfazer                                                                                                                                                                                                                                                     |
| Snackbar · desfeito                   | Pagamento desfeito. {nome} voltou para "Falta pagar".                                                                                                                                                                                                                                             |
| Snackbar · salvos                     | Vaquinha salva. · Participante adicionado. · Alterações salvas.                                                                                                                                                                                                                                   |
| Confirmar · desfazer pagamento        | Título: "Desfazer o pagamento de {nome}?" · Texto: "{nome} volta para Falta pagar na semana de {dd/mm} a {dd/mm}." · Botões: "Desfazer pagamento" / "Cancelar"                                                                                                                                    |
| Confirmar · remover participante      | Título: "Remover {nome} da vaquinha?" · Texto: "{nome} não será cobrado nas próximas semanas. Os pagamentos antigos continuam guardados." · Botões: "Remover" / "Cancelar"                                                                                                                        |
| Confirmar · encerrar                  | Título: "Encerrar a vaquinha {título}?" · Texto: "Não haverá novas semanas. Você ainda poderá ver e marcar pagamentos." · Botões: "Encerrar" / "Cancelar"                                                                                                                                         |
| Confirmar · apagar (HU-10)            | Título: "Apagar a vaquinha {título} e todos os pagamentos?" · Texto: "Isso não pode ser desfeito." · Botões: "Apagar" / "Cancelar"                                                                                                                                                                |
| Sair sem salvar                       | Título: "Sair sem salvar?" · Texto: "O que você digitou será perdido." · Botões: "Sair sem salvar" / "Continuar editando"                                                                                                                                                                         |
| Cobrar todos                          | Título: "Cobrar quem falta" · {i} de {n} · Abrir WhatsApp de {nome} · Próximo: {nome} · Pular {nome} · Abrir de novo · Fim: "Pronto! Você abriu a cobrança de {n} pessoas." · Voltar para a vaquinha                                                                                              |
| Sem WhatsApp                          | O WhatsApp não foi encontrado. Escolha outro app para enviar a mensagem.                                                                                                                                                                                                                          |
| Erro ao salvar                        | Não foi possível salvar. Tente de novo. · Botão: Tentar de novo                                                                                                                                                                                                                                   |
| Erro ao carregar                      | Não foi possível abrir seus dados. Feche e abra o app de novo. · Botão: Tentar de novo                                                                                                                                                                                                            |
| Mensagem de cobrança · padrão (RN-16) | Semanal: Olá, {nome}! / Passando para lembrar da {vaquinha} da semana de {início} a {fim}. / Valor: R\$ {valor}. / Pix: {chave}. / Obrigado! · Sem recorrência: Olá, {nome}! / Passando para lembrar da {vaquinha}. / Prazo: até {fim}. / Valor: R\$ {valor}. / Pix: {chave}. / Obrigado! ("/" separa linhas; cada linha com campo vazio é omitida) |
| Mensagem de cobrança · editor (RF-34) | Título: "Mensagem de cobrança" · Botões de campo: Nome · Vaquinha · Semana · Valor · Pix · "Ver como fica" · "Voltar ao texto padrão" · "Salvar mensagem"                                                                                                                                         |
| Resumo compartilhado (RF-31)          | Semanal: {vaquinha} · Semana de {dd/mm} a {dd/mm} · Sem recorrência: {vaquinha} / Até {dd/mm/aaaa} (linha omitida sem data de fim) · Depois, nos dois casos: {pagos} de {total} pagaram / Falta pagar: {nomes, um por linha} / Já pagaram: {nome} ({dd/mm})                                       |
| Ajustes                               | Ajustes · Tamanho do texto: Normal / Grande / Muito grande · "Assim fica o texto" · Ver a apresentação de novo · Cópia de segurança: Salvar cópia / Restaurar cópia · Política de privacidade · Sobre o app                                                                                       |
| Onboarding                            | "1 de 3" · "Saiba quem já pagou" / "Veja, semana a semana, quem pagou e quem falta." · "Marque com um toque" / "Recebeu? Toque em Marcar como pago. Errou? Toque em Desfazer." · "Lembre pelo WhatsApp" / "O app escreve a mensagem. Você só toca em Enviar." · Botões: Pular · Próximo · Começar |
| Formulário de vaquinha · outros erros | O nome pode ter até 60 letras · O limite deve ser de 1 a 500 pessoas · Digite só números · O valor precisa ser maior que zero · Digite um valor como 10,00 · A data de fim já passou. Escolha uma nova data ou tire a data. · Não dá para tirar o valor porque já há pagamentos. Você pode mudar o valor. · A vaquinha não tem próxima semana para o valor novo. · Digite uma chave Pix válida: CPF, CNPJ, celular, e-mail ou chave aleatória |
| Reabrir com fim vencido (RN-14)       | Título: "A data de fim já passou" · Texto: "Escolha uma nova data de fim ou deixe a vaquinha sem fim." · Botões: "Escolher nova data" / "Ficar sem data de fim" |
| Avisos da vaquinha                    | Vaquinha apagada. · Vaquinha reaberta. · Esta vaquinha não existe mais. · Esta vaquinha está encerrada. Reabra para adicionar pessoas. · Campo de data: Escolher data |
| Participante · outros textos          | O nome pode ter até 60 letras · {nome} foi removido da vaquinha. · Aviso no histórico: "Esta pessoa saiu da vaquinha em {dd/mm/aaaa}." · Sem acesso à agenda. Digite o nome e o telefone. |
| Saldo e contribuições (RN-21)         | Falta R\$ {valor} · Pagou R\$ {valor} até agora · Crédito: R\$ {valor} · Em aberto: R\$ {valor} · Em dia · Coberta pelo crédito · A pagar R\$ {valor} · Contribuições · Nenhuma contribuição ainda. · Adicionar contribuição · Valor da semana · O novo valor vale a partir da semana de {dd/mm}. |
| Folha de pagamento · erros            | Escolha hoje ou um dia que já passou · Digite um valor como 10,00 · O valor precisa ser maior que zero · Use no máximo 140 letras · Esta semana ainda não começou · Esta pessoa não participa desta semana · Digite quanto a pessoa pagou · Aviso com "Tentar de novo": "Não foi possível salvar o pagamento." / "Não foi possível desfazer o pagamento." · Título da edição: "Pagamento de {nome}" |
| Cobrança · erro                       | Não foi possível abrir a cobrança. Tente de novo. |
| Cobrar todos · complementos           | Última pessoa: Terminar · Lista: Aberto / Pulado · Singular: "Pronto! Você abriu a cobrança de 1 pessoa." · Sem pendentes: "Ninguém falta pagar nesta semana." |
| Mensagem de cobrança · editor (complementos)| Texto da mensagem · Toque para pôr no texto: · Prazo (período único) · Esconder a prévia · Como {nome} vai receber: · Confirmar: "Voltar ao texto padrão?" / "O que você escreveu será trocado pelo texto padrão." · Botão: "Voltar ao texto padrão" |
| Ajustes · complementos                | Amostra: "Maria Souza pagou em 02/12/2026." · Cópia: "Guarde uma cópia fora do celular para não perder nada se ele for trocado ou perdido. O arquivo tem nomes e telefones: guarde com cuidado." · Cópia salva: {arquivo} · Confirmar: "Restaurar a cópia de {dd/mm/aaaa}?" / "Ela tem {n} vaquinha(s), {n} participante(s) e {n} pagamento(s). Tudo o que está no app agora será trocado por ela." · Botões: "Restaurar" / "Cancelar" · Cópia restaurada. · Sobre o app: "Versão {versão}" · "Marque quem pagou a vaquinha e cobre pelo WhatsApp. Seus dados ficam só neste celular." |

## 7. Acessibilidade

A meta é WCAG 2.2 AA mais as metas mais rígidas do RNF-01 a RNF-11: cada linha de participante é lida pelo TalkBack como uma frase completa (nome, situação, semana) seguida de botões que dizem o nome da pessoa. Nada é aceito sem passar no checklist do fim desta seção.

### 7.1 Rótulos do TalkBack por componente

| Componente             | O que o TalkBack lê                                                                                                            | Implementação                                                                                                                             |
|------------------------|--------------------------------------------------------------------------------------------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------|
| Cartão de vaquinha     | "Oferta da igreja. Semana de 30/11 a 06/12. 15 de 20 pagaram, faltam 5. Botão. Toque duas vezes para abrir."                   | `Semantics(button: true, label: …)` com `excludeSemantics` nos textos internos                                                            |
| Barra de período       | "Semana de 24/11 a 30/11, semana passada." Botões: "Semana anterior, de 17/11 a 23/11" e "Próxima semana, de 01/12 a 07/12"    | Ao trocar de semana, anúncio do novo título via `SemanticsService.announce`                                                               |
| Resumo do período      | "15 de 20 pagaram. Faltam 5 pessoas. Arrecadado 150 reais. Falta 50 reais."                                                    | `liveRegion: true` para relê-lo quando muda                                                                                               |
| Cabeçalho de seção     | "Falta pagar, 5 pessoas. Título."                                                                                              | `Semantics(header: true)`                                                                                                                 |
| Linha de participante  | "Maria Souza, telefone 11 98765-4321, Atrasado, semana de 24/11 a 30/11." (com pagamento parcial, termina com " Falta R\$ 6,00.")                                                      | `MergeSemantics` em nome, telefone e selo; o selo expõe a palavra, não o ícone                                                            |
| Botão Marcar como pago | "Marcar Maria Souza como pago. Botão."                                                                                         | `semanticsLabel` com o nome; o texto visível continua "Marcar como pago"                                                                  |
| Botão Cobrar           | "Cobrar Maria Souza pelo WhatsApp. Botão."                                                                                     | idem                                                                                                                                      |
| Linha paga             | "João Lima, Pago em 28/11/2026." + "Ver pagamento de João Lima. Botão."                                                        | idem                                                                                                                                      |
| Linha do relatório geral | "Maria Souza. Pagou R\$ 80,00. 8 de 10 semanas pagas. Falta: R\$ 20,00. Botão." (com crédito, "Crédito: R\$ 10,00." vem depois do "Falta") | `Semantics(button: true, label: …)` com `excludeSemantics`; o cartão inteiro abre o Histórico |
| Selo de situação       | "Pago", "Pendente", "Atrasado"                                                                                                 | Ícone com `excludeFromSemantics: true`                                                                                                    |
| Folha de pagamento     | Foco inicial no título "Confirmar pagamento, Maria Souza". Data: "Data do pagamento: hoje, terça-feira, 1 de dezembro de 2026" | Data por extenso só para leitura (`semanticsLabel`); botões "Dia anterior" e "Dia seguinte" anunciam a nova data                          |
| Snackbar               | "Pagamento de Maria Souza marcado. Ação: Desfazer."                                                                            | Anúncio automático do SnackBar; com TalkBack ativo o Flutter mantém a snackbar até o usuário agir, o que é aceito (mais tempo, não menos) |
| Diálogo                | "Apagar a vaquinha Oferta da igreja e todos os pagamentos? Isso não pode ser desfeito." Foco inicial em "Cancelar"             | Foco preso no diálogo; ação destrutiva nunca recebe o foco inicial                                                                        |
| Campo de formulário    | "Telefone com DDD, campo de edição, obrigatório." Erro: "Erro: Telefone incompleto. Inclua o DDD."                             | Rótulo fixo associado ao campo; erro em `errorText`                                                                                       |
| Botão Voltar           | "Voltar. Botão."                                                                                                               | —                                                                                                                                         |

### 7.2 Escala de fonte, contraste, alvos e foco

- **Escala**: layout testado com escala efetiva 1,0, 2,0 e 2,6 (sistema 200% × "Muito grande"). A barra superior sai ao rolar para baixo e volta ao rolar para cima; presa no topo, com fonte grande em tela estreita, ela e a barra inferior não deixariam altura para o conteúdo. A barra superior tem uma linha só: "Voltar", título e ações. O título ganha reticências quando não cabe, e o TalkBack lê o nome inteiro. Os textos da barra crescem com a fonte só até a linha caber; ficam abaixo de 18 sp só se nem uma letra do título couber. Fora da barra, textos quebram linha e nunca usam reticências em nome de pessoa ou vaquinha. Linhas e cabeçalhos não têm altura fixa. Botões lado a lado empilham quando não cabem (regra do componente na seção 4.4). Folhas e diálogos rolam por dentro (RNF-04).

- **Contraste**: todos os pares de texto da seção 4.1, nos temas claro e escuro, ficam entre 6,02:1 e 16,04:1 (mínimo 4,5:1); bordas de campo e de botão ficam em 3,93:1 ou mais (mínimo 3:1). Texto nunca vai sobre a barra de progresso (RNF-03).

- **Alvos**: tudo que é tocável tem 56 × 56 dp ou mais e 16 dp entre vizinhos (mínimo 8 dp). `materialTapTargetSize: padded` e `minimumSize: Size(56, 56)` em todos os temas de botão (RNF-02).

- **Cor**: situação sempre com ícone + palavra; a barra de progresso vem sempre com o texto "15 de 20 pagaram" (RNF-06).

- **Foco**: ao abrir uma tela, o foco vai para o título. Depois de confirmar um pagamento, o foco vai para o "Marcar como pago" da próxima pessoa em "Falta pagar"; se não houver, para o resumo. Ao desfazer, volta para a linha da pessoa. Ao fechar um diálogo, volta ao botão que o abriu. Indicador de foco do teclado: contorno 3 dp primary.

- **Ordem de leitura**: segue a ordem visual de cima para baixo: barra superior, barra de período, resumo, "Falta pagar", "Já pagaram", barra inferior fixa. Dentro da linha: nome e situação, depois "Marcar como pago", depois "Cobrar".

- **Movimento**: animação de troca de grupo de 300 ms; com "Remover animações" do sistema ligado, a troca é imediata (`MediaQuery.disableAnimations`).

- **Gestos**: nenhum. Folha inferior sem alça de arrastar; fecha por "Cancelar", toque fora ou Voltar.

### 7.3 Checklist de verificação (por tela, antes do release)

- Accessibility Scanner sem alertas de alvo, contraste ou rótulo (RNF-02, RNF-03)

- Teste de widget com `textScaler` 2,0 e 2,6 sem overflow (faixas amarelas e pretas) em 320 dp e 480 dp de largura (RNF-04, RNF-26)

- Golden test de cada tela em claro e escuro, Normal e Muito grande

- Nenhum `IconButton` sem texto visível; nenhum `GestureDetector` como única forma de ação (RNF-05)

- Toda ação destrutiva passa por diálogo com verbo explícito (RNF-08)

- Percurso completo de HU-04 com TalkBack, de olhos fechados, sem ajuda (RNF-10)

- Contagem de toques: registrar pagamento a partir do Início em 3 toques (RNF-07)

- Revisão de textos contra a tabela de microcopy e a lista de palavras proibidas: inadimplente, deletar, período n, recorrência, sincronizar (RNF-09)

- Teste moderado com 5 pessoas acima de 60 anos: 4 de 5 concluem HU-01, HU-03, HU-04 e HU-08 sem ajuda (RNF-11)

## 8. Handoff para Flutter

O tema é um `ThemeData(useMaterial3: true)` montado a partir dos tokens abaixo, com as cores de situação numa `ThemeExtension<StatusColors>` e todos os temas de botão com `minimumSize: Size(56, 56)`. Navegação com go_router em pilha; o registro de pagamento é uma folha modal, não uma rota.

### 8.1 Tokens

```dart
const lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF1F4FA3), onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFD9E2FF), onPrimaryContainer: Color(0xFF0A2A66),
  secondary: Color(0xFF1F4FA3), onSecondary: Color(0xFFFFFFFF),
  error: Color(0xFFB3261E), onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFCE3E0), onErrorContainer: Color(0xFF7A1712),
  surface: Color(0xFFF7F8FB), onSurface: Color(0xFF1B1C1F),
  onSurfaceVariant: Color(0xFF44474F),
  surfaceContainerLowest: Color(0xFFFFFFFF), surfaceContainer: Color(0xFFEEF0F5),
  outline: Color(0xFF74777F), outlineVariant: Color(0xFFC4C6D0),
  inverseSurface: Color(0xFF303034), onInverseSurface: Color(0xFFF2F0F4),
  inversePrimary: Color(0xFFADC6FF),
);

class StatusColors extends ThemeExtension<StatusColors> {
  // claro: pago #1B6B32 · container #D7F2DD / on #0F4A22
  //        pendente #8A4B00 · container #FFEDCC / on #5C3200
  //        atrasado = error · container #FCE3E0 / on #7A1712
  // escuro: pago #8CD9A0 (#0F3D1C / #B6F0C3) · pendente #FFB95C (#4A2A00 / #FFDDB0)
  final Color pago, pagoContainer, onPagoContainer;
  final Color pendente, pendenteContainer, onPendenteContainer;
  final Color atrasado, atrasadoContainer, onAtrasadoContainer;
  // construtor, copyWith e lerp omitidos
}

const textTheme = TextTheme(
  headlineMedium: TextStyle(fontSize: 28, height: 36 / 28, fontWeight: FontWeight.w700),
  headlineSmall:  TextStyle(fontSize: 26, height: 32 / 26, fontWeight: FontWeight.w700),
  titleLarge:     TextStyle(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w700),
  titleMedium:    TextStyle(fontSize: 20, height: 28 / 20, fontWeight: FontWeight.w600),
  bodyLarge:      TextStyle(fontSize: 18, height: 26 / 18),
  bodyMedium:     TextStyle(fontSize: 18, height: 26 / 18),
  bodySmall:      TextStyle(fontSize: 18, height: 24 / 18),
  labelLarge:     TextStyle(fontSize: 18, height: 24 / 18, fontWeight: FontWeight.w600),
  labelMedium:    TextStyle(fontSize: 18, height: 24 / 18, fontWeight: FontWeight.w600),
);

abstract final class AppSpacing { static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0, xl = 32.0, xxl = 48.0; }
abstract final class AppRadius  { static const chip = 8.0, control = 12.0, card = 16.0, sheet = 28.0; }
abstract final class AppSizes   { static const touch = 56.0, icon = 24.0, chipIcon = 20.0, progress = 8.0; }
enum TamanhoTexto { normal(1.0), grande(1.15), muitoGrande(1.3) }
// MaterialApp.builder: AppTextScaler(sistema, fatorApp), com
// scale(f) = min(sistema.scale(f * fatorApp), f * 2.6) — sem mínimo
```

### 8.2 Rotas (go_router)

Nomes, caminhos e parâmetros das rotas ficam numa fonte única: SDD, seção 7.1. Para o design valem três regras:

- Cada tela da seção 5 é uma rota, com o caminho indicado no título dela; a folha "Registrar pagamento" não é rota.

- `semana` é o número do período (RN-02); ausente = período atual.

- A primeira abertura vai para /boas-vindas (flag local).

### 8.3 Componente → widget Flutter

| Componente (seção 4.4)                   | Widget reutilizável                                                  | Base Flutter                                                                                                              |
|------------------------------------------|----------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------|
| Botão Voltar                             | `BotaoVoltar`                                                        | `TextButton.icon` na `BarraSuperior` (não `AppBar`, que fixa a altura)                                                    |
| Barra superior e esqueleto da tela       | `BarraSuperior` + `TelaBase`                                         | `Row` de uma linha: título com `maxLines: 1` e reticências; ações como `AcaoBarra` (texto + ícone), e a escala de texto da barra limitada por `MediaQuery.withClampedTextScaling` até a linha caber; `NestedScrollView` com `SliverFloatingHeader` (sai e volta ao rolar) quando a barra ocupa até metade da altura, senão `SliverToBoxAdapter` (só rola, sem cortar o "Voltar") |
| Barra inferior fixa com a ação principal | `BarraAcaoInferior`                                                  | `Scaffold.bottomNavigationBar` + `SafeArea` + `FilledButton.icon` largura total                                           |
| Botões                                   | — (tema)                                                             | `FilledButton`, `OutlinedButton`, `TextButton`; destrutivo via `FilledButton.styleFrom(backgroundColor: scheme.error)`    |
| Cartão de vaquinha                       | `VaquinhaCard`                                                       | `Card.outlined` + `InkWell` + `LinearProgressIndicator`                                                                   |
| Barra de período                         | `BarraPeriodo`                                                       | `Container` + `Row` de `Expanded(OutlinedButton.icon)`                                                                    |
| Resumo do período                        | `ResumoPeriodoCard`                                                  | `Card` + `Semantics(liveRegion: true)`                                                                                    |
| Cabeçalho de seção                       | `SecaoCabecalho`                                                     | `Semantics(header: true)` + `Row`/`Wrap` com botão opcional ("Cobrar todos")                                              |
| Linha de participante                    | `ParticipanteTile` (variantes `.pendente` e `.pago`)                 | Widget próprio (não `ListTile`, que limita altura) com `MergeSemantics`, `LayoutBuilder` para empilhar botões             |
| Selo de situação                         | `StatusChip` (enum `SituacaoPagamento { pago, pendente, atrasado }`) | `DecoratedBox` + `Row(Icon, Text)` (não `Chip`, que é tocável)                                                            |
| Folha de pagamento                       | `PagamentoSheet`                                                     | `showModalBottomSheet(isScrollControlled: true, useSafeArea: true, showDragHandle: false, enableDrag: false)`             |
| Seletor de data do pagamento             | `SeletorDataPagamento`                                               | `Column` + `OutlinedButton`s + `showDatePicker(lastDate: hoje, locale: pt_BR)`                                            |
| Campo de data da vaquinha                | `CampoData`                                                          | `TextFormField(readOnly: true)` + `showDatePicker`                                                                        |
| Campo de formulário                      | `CampoFormulario`                                                    | `Text` de rótulo + `TextFormField` com `OutlineInputBorder`; `prefixo` e `inputFormatters` de máscara (telefone e dinheiro em `shared/ui/mascaras.dart`; `MascaraChavePix` em `vaquinhas`)                    |
| Diálogo de confirmação                   | `ConfirmacaoDialog` + `Future<bool> confirmar(context, …)`           | `AlertDialog` com `actionsOverflowDirection: VerticalDirection.up` e botões largura total                                 |
| Snackbar com Desfazer                    | `mostrarSnackDesfazer(context, mensagem, onDesfazer)`                | `ScaffoldMessenger.showSnackBar(SnackBar(behavior: floating, duration: 10 s, action: SnackBarAction(label: 'Desfazer')))` |
| Aviso na tela                            | `AvisoCard`                                                          | `Card` com cor de container + ícone + `TextButton`                                                                        |
| Estado vazio                             | `EstadoVazio`                                                        | `Column` centralizada                                                                                                     |
| Passo de "Cobrar todos"                  | `CobrancaPassoCard`                                                  | `Card` com a prévia; o principal vira "Próximo" assim que a conversa abre, sem observar a volta do app                   |
| Escolha de tamanho do texto              | `SeletorTamanhoTexto`                                                | `RadioListTile` x3 com prévia ao vivo                                                                                     |

Decisões que afetam a arquitetura:

- **Pagamento em folha modal**: a folha recebe `participanteId` e `numeroPeriodo` (a `semana` da rota) e chega às telas pelo router (SDD 4, regra 4); se já existe pagamento (RN-08), abre em modo edição. Assinatura em SDD 7.1. Gravação retorna o id para o "Desfazer" apagar o mesmo registro.

- **Desfazer em 10 s sem confirmação; depois, só com diálogo** (RF-24): o repositório precisa de `removerPagamento(id)`; a UI decide se pede confirmação.

- **Cobrar todos** guarda uma lista congelada dos pendentes no início (não muda se alguém pagar no meio) e um estado por pessoa: `aguardando`, `aberta`, `pulada`. O item vira `aberta` assim que a conversa abre; "Próximo" e "Pular" esperam a abertura terminar.

- **Cobrança**: primeiro verifica se há WhatsApp (`canLaunchUrl` do esquema `whatsapp`); sem ele, `share_plus` direto. Com ele, `url_launcher` abre `https://wa.me/55{ddd}{numero}?text={mensagem codificada}` com `LaunchMode.externalNonBrowserApplication`; se não abrir, `share_plus` com o mesmo texto (RF-32). Detalhes em SDD 8.

- **Escala de texto**: preferência do app persistida localmente e aplicada no `MaterialApp.builder` por um `AppTextScaler` que envolve o do sistema (seção 4.2).

- **Estado da semana exibida** no parâmetro `semana` da rota, para o botão Voltar do Android e a restauração de estado funcionarem.

Estado com Bloc (confirmado): um Cubit por tela (`InicioCubit`, `VaquinhaDetalheCubit` com a semana exibida, `VaquinhaFormCubit`, `ParticipanteFormCubit`, `HistoricoCubit`, `PagamentoSheetCubit`, `CobrarTodosCubit`, `MensagemCobrancaCubit`, `AjustesCubit`) e um `PreferenciasCubit` global (tamanho do texto e onboarding, lido antes do primeiro quadro), estados imutáveis com as variantes carregando, pronto, vazio e erro que as telas da seção 5 desenham. Dados só no banco local do aparelho, sem backend remoto.
