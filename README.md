# Escola da Emma

Jogo e app desktop pedagógicos (Windows) para uma aluna investigadora de 8 anos aprender ciências pelo método científico, com gamificação significativa. Funciona **offline**: cada instalação tem seu próprio banco e duas máquinas da casa podem se sincronizar pela rede local quando ambas estão ligadas (nenhuma é obrigatória).

São duas partes sobre o mesmo núcleo em Rust:

- **O jogo dela** (Godot, pasta [`godot/`](godot/README.md)): uma casa vista de cima, onde ela anda e usa os objetos.
- **O app dos pais** (Tauri 2 + WebView2, pasta `public/`): administração simples, em JavaScript puro, sem build e sem CDN em tempo de execução.

## O que tem dentro

No jogo (cada cômodo guarda um passo do método científico):

- **Mural (corredor):** as missões e as perguntas dela em post-its. Cada missão tem uma cena curta com os personagens, com escolhas que preenchem a hipótese.
- **Mesa de escrita:** o mini-relatório (hipótese, como testou, se acertou, descoberta, desenho no Paint ou foto, voz) e as cartas para os personagens (papel, tinta, letra, selo e adesivos que ela cola e arrasta na folha; alguns já vêm soltos, os outros soltam com medalhas e relatórios).
- **Biblioteca:** um livro por categoria com as descobertas e os carimbos da família, e o estojo de medalhas.
- **Caixa de correio (entrada):** as cartas que chegam, abertas com envelope, selo de cera e folha que desdobra. Cada carta aparece na conversa igual a quando foi escrita. A Professora Emma responde cada relatório com uma carta.
- **Atualização:** o jogo avisa quando sai uma versão nova e se atualiza num clique, conferindo a assinatura do release, como o app dos pais.
- **Pausa (Esc):** o nome e o título dela, a roupa do espelho, a versão do jogo e os **ajustes dos pais**: nome do computador, pareamento e sincronização. O guia das teclas fica no canto de baixo da casa.

No app dos pais: **Perguntas** dela (viram missão), **Missões** (roteiro da cena escrito como texto, com prévia ao vivo; dá para editar e apagar as publicadas), **Relatórios** (carimbos e o parecer da Professora Emma, que chega a ela como carta só quando os pais escrevem), **Cartas** (resposta de cada personagem no papel dele), **Personagens** (um cartão para cada um; Editar muda a imagem, o nome e o papel de carta; dá para criar, importar pacotes, tirar da escola e trazer de volta) e **Manutenção** (o nome da exploradora, sincronização com descoberta mDNS na LAN, dados antigos, atualização automática e Recomeçar do zero, com três confirmações, que apaga aqui e no jogo).

A **Professora Emma** (mentora) e o **Diego** (da pizzaria) são personagens fixos: têm lugar próprio no jogo, ficam sempre na escola e só trocam de imagem. Os demais podem sair da escola, voltar ou ser trocados por pacotes.

O app dos pais entra tocando numa conta `pais` ou `admin`, sem PIN: o jogo e o app dos pais são programas separados, e o app fica no computador dos pais. No jogo, os ajustes dos pais abrem direto pela pausa; para esquecer um computador pareado, o jogo pede confirmação.

## Privacidade: o que não está neste repositório

Este repositório contém só a estrutura. **Personagens, imagens e dados reais não vão no Git nem no instalador.** O conteúdo pessoal entra depois da instalação:

- **Personagens:** o admin importa pacotes (`pack.json` + imagens, em pasta ou `.zip`) pela página Personagens; a sincronização leva os pacotes para o jogo. O contrato do pacote está no `AGENTS.md` (seção 3.6). Sem pacotes, o app usa quatro personagens genéricos desenhados em SVG.
- **Dados:** instalações novas começam com `data/seed.json` (conteúdo genérico). Dados de um servidor antigo podem ser importados pela página Manutenção.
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
node tests/mission-script.test.js
node -e "const s=require('./data/seed.json'); console.log('Seed OK:', s.missions.length, 'missões')"
```

Para gerar o instalador: `cargo tauri build` (alvo NSIS). Em máquinas com pouco espaço no disco do sistema, aponte os artefatos para outro disco em `.cargo/config.toml` na raiz (arquivo local, ignorado pelo Git; vale para as três crates).

## Arquitetura em uma frase

SQLite com uma tabela única `records` (coleção, id, documento, relógio lógico híbrido) sincronizada por TLS 1.3 mútuo com fixação de impressão digital e pareamento por código de 6 dígitos (SPAKE2). O mapa completo de arquivos, os contratos de dados e as regras de código estão no [`AGENTS.md`](AGENTS.md).

## Créditos e licenças de terceiros

Áudios, fontes, bibliotecas e dependências, com autor, origem e licença, estão em [`CREDITS.md`](CREDITS.md) e também podem ser consultados dentro do aplicativo (em **Manutenção** ou na tela de entrar).

## Licença do projeto

[MIT](LICENSE). Os recursos de terceiros mantêm as licenças próprias listadas no `CREDITS.md`.
