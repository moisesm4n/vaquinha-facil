<p align="center">
  <img src="android/play/icone-512.png" width="128" alt="Ícone do Vaquinha Fácil: cabeça de vaquinha branca, com um check na testa, sobre fundo azul">
</p>

# Vaquinha Fácil

**Marque quem pagou a vaquinha e cobre pelo WhatsApp. Seus dados ficam só neste celular.**

App Android, feito em Flutter, para quem organiza rateios: o futebol de quinta, a oferta da igreja, o café do escritório, o presente da professora. A cada semana ele mostra quem já pagou e quem falta pagar, e abre o WhatsApp com a mensagem de cobrança pronta.

## Para que serve

Quem organiza uma vaquinha costuma controlar os pagamentos em caderno, planilha ou no próprio grupo de WhatsApp. Com o tempo fica difícil saber quem está em dia, quem atrasou uma semana e quem ainda não foi cobrado. O Vaquinha Fácil troca esse controle por uma lista simples, semana a semana.

O app foi pensado primeiro para pessoas mais velhas e com pouca intimidade com o celular, como a Dona Lúcia, de 68 anos, tesoureira da oferta da igreja: letras grandes, botões com texto, uma coisa por vez e nada some sem aviso.

## Telas

<p align="center">
  <img src="docs/imagens/boas-vindas-1.jpg" width="200" alt="Apresentação, 1 de 3: Saiba quem já pagou. Veja, semana a semana, quem pagou e quem falta">
  <img src="docs/imagens/boas-vindas-2.jpg" width="200" alt="Apresentação, 2 de 3: Marque com um toque. Recebeu? Toque em Marcar como pago. Errou? Toque em Desfazer">
  <img src="docs/imagens/boas-vindas-3.jpg" width="200" alt="Apresentação, 3 de 3: Lembre pelo WhatsApp. O app escreve a mensagem, você só toca em Enviar">
  <img src="docs/imagens/nova-vaquinha.jpg" width="200" alt="Nova vaquinha: nome, cobrança toda semana ou uma vez só, data da primeira semana e mais opções">
</p>

## Funcionalidades

### Vaquinhas

- Criar uma vaquinha só com o nome; o resto é opcional.
- Cobrança toda semana ou uma vez só, com data de início e data de fim.
- Limite de pessoas, valor por pessoa e chave Pix (CPF, CNPJ, celular, e-mail ou chave aleatória, com a pontuação colocada sozinha).
- Editar, encerrar, reabrir e apagar, sempre com confirmação. As encerradas ficam guardadas e podem ser consultadas.

### Participantes

- Adicionar com nome e telefone, digitados ou escolhidos da agenda do celular.
- Data de entrada para quem já participava antes de a vaquinha entrar no app.
- Aviso de telefone repetido e de limite de pessoas atingido.
- Histórico de pagamentos de cada pessoa, semana a semana. Quem sai da vaquinha não perde o histórico.

### Pagamentos

- Marcar quem pagou em até 3 toques a partir da tela inicial, com a data de hoje já escolhida.
- "Desfazer" por 10 segundos logo depois de marcar.
- Data do pagamento, valor pago, forma (Pix, dinheiro ou outro) e observação, todos opcionais.
- Pagamento atrasado de semanas anteriores e pagamento adiantado.

### Relatório da semana

- Lista em dois grupos: "Falta pagar" primeiro e "Já pagaram", com a data de cada pagamento.
- Resumo com quantos pagaram, quantos faltam e, se houver valor, quanto foi arrecadado e quanto falta.
- Navegação pelas semanas anteriores.
- Busca pelo nome, sem diferenciar acentos, quando a semana tem mais de 10 pessoas.
- Compartilhar o resumo da semana por WhatsApp ou outro app.

### Cobrança pelo WhatsApp

- Cobrar uma pessoa: o WhatsApp abre na conversa dela com a mensagem pronta. Sem WhatsApp, abre o compartilhamento do Android.
- Cobrar todos os pendentes em sequência guiada, um por um.
- Mensagem de cobrança editável por vaquinha, com nome, vaquinha, semana, valor e chave Pix preenchidos sozinhos.

### Ajustes

- Tamanho do texto do app (Normal, Grande e Muito grande), além da fonte do sistema.
- Cópia de segurança em arquivo, para guardar fora do celular, e restauração a partir dela.
- Apresentação curta na primeira abertura, que pode ser pulada.

## Acessibilidade

- Texto de no mínimo 18 sp, botões de no mínimo 56 dp e contraste WCAG 2.2 AA, no tema claro e no escuro.
- Toda ação tem texto; nenhuma depende de gesto escondido, como arrastar ou segurar.
- Situação de pagamento sempre com palavra e ícone, nunca só pela cor.
- Leitura completa pelo TalkBack e telas que continuam usáveis com a fonte do sistema em 200%.

## Privacidade

- Funciona sem internet; só o envio da cobrança usa o WhatsApp.
- Não tem login nem servidor: os dados ficam no armazenamento privado do app.
- A agenda só é lida quando a pessoa toca em "Escolher da agenda", e só o contato escolhido.
- Nomes e telefones nunca vão para ferramentas de registro de falhas.

O app não movimenta dinheiro: ele só registra pagamentos feitos fora dele.

## Documentação

| Documento | Conteúdo |
| --- | --- |
| [Requisitos](docs/requisitos.md) | Requisitos funcionais e não funcionais, regras de negócio, histórias de usuário com critérios de aceite, modelo conceitual de dados |
| [Design (UX/UI)](docs/design.md) | Princípios para usuários mais velhos, mapa de telas, jornadas, design system, wireframes, microcopy, acessibilidade, handoff para Flutter |
| [SDD](docs/sdd.md) | Arquitetura (Clean Architecture + Cubit), domínio, banco local (Drift/SQLite), apresentação, integrações, testes, CI/CD, plano de implementação |

## Stack

Flutter · Dart 3 · flutter_bloc (Cubit) · Drift (SQLite) · go_router · get_it · Android 8.0+

## Como rodar

Requer Flutter 3.50 (stable) e Android SDK. O projeto tem dois flavors: `dev` (`com.mmn_slt.vaquinha_facil.dev`, padrão) e `prod` (`com.mmn_slt.vaquinha_facil`).

```bash
flutter pub get                       # também gera os textos de lib/l10n/gen
flutter run --flavor dev              # ou só flutter run
flutter analyze
tool/gerar_teste_cobertura.sh         # inclui na cobertura os arquivos sem teste
flutter test --coverage
tool/check_coverage.sh                # mínimo de 80% em domain, data e core
flutter build apk --flavor dev --debug
```

Goldens dos componentes ficam em `test/shared/ui/goldens/`; depois de mudar um componente de propósito, regenere com `flutter test --update-goldens`.
