# Escola da Emma

App desktop pedagógico (Windows) para uma aluna investigadora de 8 anos aprender ciências pelo método científico, com gamificação significativa. Funciona **offline**: cada instalação tem seu próprio banco e duas máquinas da casa podem se sincronizar pela rede local quando ambas estão ligadas (nenhuma é obrigatória).

Construído com **Tauri 2** (Rust + WebView2). A interface é JavaScript puro, sem build e sem CDN em tempo de execução.

## O que tem dentro

- **Mural:** panfletos de missão e post-its de perguntas que ainda não viraram missão.
- **Missões:** conversa ramificada com personagens (visual novel) e um estúdio de mini-relatório em forma de caderno aberto (texto, imagem ou desenho feito no Paint, e voz).
- **Estante:** um livro por categoria, com as descobertas como páginas. Novas categorias criam novos livros e novas prateleiras.
- **Correio:** cartas em papel, com tinta, letra, adesivos, selo de cera e selo postal. Qualquer personagem recebe e envia cartas, cada um com o seu estilo.
- **Medalhas:** conquistas que liberam papéis, tintas, letras, selos e adesivos.
- **Painel dos pais/admin:** perguntas, criação de missões (cena visual), personagens, categorias, importação de dados antigos, sincronização entre computadores (com descoberta automática mDNS na LAN e envio de pacotes de personagem) e atualização automática do aplicativo.

A **Professora Emma** é a personagem mentora canônica do app e está sempre presente; os demais personagens podem ser trocados por pacotes.

Os papéis (`pesquisadora`, `pais`, `admin`) com PIN servem para separar a interface, **não** são segurança. Contas novas começam com o PIN `1234`.

## Privacidade: o que não está neste repositório

Este repositório contém só a estrutura. **Personagens, imagens e dados reais não vão no Git nem no instalador.** O conteúdo pessoal entra depois da instalação:

- **Personagens:** o admin importa pacotes (`pack.json` + imagens, em pasta ou `.zip`) pela aba Personagens. O contrato do pacote está no `AGENTS.md` (seção 3.6). Sem pacotes, o app usa quatro personagens genéricos desenhados em SVG.
- **Dados:** instalações novas começam com `data/seed.json` (conteúdo genérico). Dados de um servidor antigo podem ser importados pela aba Manutenção.
- Os dados do app ficam em `%APPDATA%\com.escoladaemma.app\`.

## Rodando em desenvolvimento

Requisitos: Rust (edição 2024), o [Tauri CLI](https://tauri.app) e o WebView2 (já vem no Windows 11).

O Rust é um workspace do Cargo com três crates: `escola-core` (núcleo sem Tauri e sem Godot), `src-tauri` (app dos pais) e `escola-godot` (extensão do jogo, ver [`godot/README.md`](godot/README.md)).

```bash
cargo test --workspace                 # testes (na raiz)
cargo check --workspace --all-targets  # deve passar sem avisos
cd src-tauri && cargo tauri dev        # abre o app com o frontend de ../public
```

Verificações do frontend:

```bash
node --check public/js/*.js
node -e "const s=require('./data/seed.json'); console.log('Seed OK:', s.missions.length, 'missões')"
```

Para gerar o instalador: `cargo tauri build` (alvo NSIS). Em máquinas com pouco espaço no disco do sistema, aponte os artefatos para outro disco em `.cargo/config.toml` na raiz (arquivo local, ignorado pelo Git; vale para as três crates).

## Arquitetura em uma frase

SQLite com uma tabela única `records` (coleção, id, documento, relógio lógico híbrido) sincronizada por TLS 1.3 mútuo com fixação de impressão digital e pareamento por código de 6 dígitos (SPAKE2). O mapa completo de arquivos, os contratos de dados e as regras de código estão no [`AGENTS.md`](AGENTS.md).

## Créditos e licenças de terceiros

Áudios, fontes, bibliotecas e dependências, com autor, origem e licença, estão em [`CREDITS.md`](CREDITS.md) e também podem ser consultados dentro do aplicativo (em **Pais → Manutenção** ou na tela de troca de conta). O GSAP usa a *GSAP Standard License*, que **não é** uma licença de código aberto.

## Licença do projeto

[MIT](LICENSE). Os recursos de terceiros mantêm as licenças próprias listadas no `CREDITS.md`.
