# Vaquinha Fácil

App Android (Flutter) para organizar vaquinhas com cobrança semanal: cadastro de vaquinhas e participantes, registro de pagamentos, relatório de quem já pagou e de quem falta pagar em cada semana, e cobrança pelo WhatsApp. Tudo funciona offline, com os dados guardados só no aparelho.

## Documentação

| Documento | Conteúdo |
| --- | --- |
| [Requisitos](docs/requisitos.md) | Requisitos funcionais e não funcionais, regras de negócio, histórias de usuário com critérios de aceite, modelo conceitual de dados |
| [Design (UX/UI)](docs/design.md) | Princípios para usuários mais velhos, mapa de telas, jornadas, design system, wireframes, microcopy, acessibilidade, handoff para Flutter |
| [SDD](docs/sdd.md) | Arquitetura (Clean Architecture + Bloc), domínio, banco local (Drift/SQLite), apresentação, integrações, testes, CI/CD, plano de implementação |

## Stack

Flutter · Dart 3 · flutter_bloc · Drift (SQLite) · go_router · get_it · Android 8.0+
