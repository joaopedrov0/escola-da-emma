# Diretrizes de Engenharia e Clean Code para Agentes de IA
> Baseado no artigo *"Clean Code pra Agentes de IA"* (Fabio Akita, 20/04/2026 — AkitaOnRails.com).
> **Atenção Agente:** Este arquivo é carregado no seu contexto a cada turno. Mantenha densidade máxima de informação. Zero preâmbulos, zero redundâncias e zero código morto. Cada instrução abaixo é um contrato imperativo de execução.

---

## 1. Visão Rápida & Contexto do Projeto

* **Nome:** Escola da Emma.
* **Propósito:** App desktop pedagógico (Tauri 2, Windows) para uma aluna investigadora de 8 anos aprender ciências pelo Método Científico e Gamificação Significativa (BSCS 5E, Protege Effect, Teoria da Autodeterminação, RECIPE).
* **Arquitetura:** Standalone e **offline-first**. Cada instalação tem banco SQLite próprio e funciona sem rede. Duas máquinas da casa sincronizam pela LAN quando ambas estão ligadas (nenhuma é obrigatória). Repositório público só com a estrutura; nada pessoal no Git nem no instalador.
* **Personagens:**
  * **Embutidos (genéricos, SVG procedural):** `professora_emma` (mentora), `chef_leo`, `astro_robo`, `jardineiro_bento`.
  * **Importados (pacotes privados, contrato 3.6):** adicionados pelo admin após a instalação; um pacote com o mesmo `id` de um embutido o substitui. Nunca hardcodar ids, nomes ou caminhos de sprite de personagens importados.
* **Módulos:**
  1. *Visual Novel Pedagógica:* diálogo ramificado, sprites, voz procedural, seleção de hipótese.
  2. *Estúdio de Mini-Relatório:* caderno aberto em duas páginas (esquerda: hipótese e descoberta; direita: imagem/desenho e voz), sem etapas. O desenho é feito no Paint do Windows (`open_paint`), salvo em arquivo e anexado como imagem; gravador de voz (MediaRecorder); envio.
  3. *Grande Enciclopédia & Álbum de Conquistas:* relatórios, carimbos da família, medalhas.
  4. *Login por Papéis:* `pesquisadora`, `pais`, `admin` com PIN. Separação de interface, **não** é segurança.
  5. *Correio da Emma:* cena única sem rolagem. Mesa de madeira com envelopes (frente com selo postal; verso com selo de cera que estala), carta que sai dobrada e desdobra em três, papéis reais e papel timbrado do personagem. Ao escrever: caixa de materiais em abas (para quem, papel, tinta, letra, selo). Jogo de derreter a cera segurando o selo, álbum de selos (conquistas) e envelope que voa para fora da cena. **Qualquer personagem recebe cartas** e responde com o próprio estilo (perfil de carta, contrato 3.6).
  6. *Quadro de Cortiça:* perguntas como post-its; conversão de pergunta em missão.
  7. *Painel dos Pais/Admin:* sub-abas Perguntas, Criar Missão, Personagens (importar pacotes) e Manutenção (importar `db.json` legado + sincronização entre computadores).

---

## 2. Mapa da Arquitetura & Contratos de Arquivos

### 2.1 Backend Rust (workspace do Cargo) — limite < 480 linhas por arquivo
Três crates; `Cargo.toml`, `Cargo.lock` e `target/` na raiz. **`escola-core/src/`**: núcleo em Rust puro (dados, regras, mídias, pacotes, sync), sem `tauri` nem `godot`; código novo dessas áreas vai aqui. **`src-tauri/src/`**: app dos pais (pacote `escola-da-emma`), só `lib.rs` e `*_commands.rs`, comandos finos sobre o núcleo. **`escola-godot/src/`**: extensão GDExtension do jogo (ver `godot/README.md`).
| Arquivo | Responsabilidade Única |
| :--- | :--- |
| `escola-core/src/lib.rs` | Lista pública dos módulos do núcleo (todos os arquivos abaixo sem `src-tauri/` no nome). |
| `src-tauri/src/lib.rs` | Montagem do app: módulos, protocolos `characters://` e `uploads://`, comandos, estado gerenciado, sync em segundo plano, evento `school-data-changed`. |
| `record_store.rs` | SQLite com **tabela única** `records` (contrato 3.7) + `local_meta` (dados desta máquina, nunca sincronizam). Migrações por `PRAGMA user_version`; `RECORD_SCHEMA_VERSION`. Gravação "última escrita vence" (`UPSERT_IF_NEWER_SQL`). |
| `hybrid_clock.rs` | Relógio lógico híbrido (`updated_at` ordenável entre máquinas). |
| `school_rules.rs` | Regras pedagógicas canônicas: `student_title_for_report_count`, `badges_earned_by_report`, `generate_emma_feedback`, padrões, `new_record_id`. |
| `school_state.rs` | `build_full_school_state` (formato consumido pelo frontend; nunca expõe `pin`) e `seed_store_if_empty` (`data/seed.json` embutido via `include_str!`). |
| `school_actions.rs` | Operações da aluna: perfil, relatórios (+ `update_student_title`), carimbos, parecer, perguntas, missões. |
| `account_letter_actions.rs` | Contas (login por PIN, criação, edição) e cartas (envio, resposta). |
| `category_actions.rs` | Criação de categorias (id seguro e único, nome simples, cor hex). |
| `character_letter_actions.rs` | Carta enviada por personagem (`create_character_letter`) e perfil de carta editável (`save_character_letter_profile`). |
| `src-tauri/src/school_commands.rs` | Comandos Tauri finos que delegam para as ações; `import_legacy_database`. |
| `media_store.rs` | Mídias base64 → `uploads/` (PNG/JPEG/WebP/áudio; SVG proibido; ≤ 25 MB); nomes seguros; cópia de uploads legados. |
| `character_pack.rs` | Pacotes de personagem: validação, importação (pasta ou `.zip`, sem extrair por caminho), listagem, remoção, imagens. Sem Tauri (também entra no jogo Godot). |
| `src-tauri/src/character_pack_commands.rs` | Comandos Tauri dos pacotes de personagem e a pasta `characters/` do app. |
| `character_pack_sync.rs` | Sync de pacotes de personagem via coleção `character_packs` (hashes SHA-256) e troca/materialização segura de imagens. |
| `legacy_import.rs` | `db.json` do servidor Node legado → registros (carimbos viram coleção `stamps`). |
| `sync_protocol.rs` | Protocolo de sync sobre canal assíncrono: JSON com prefixo u32, papéis alternados, cursor por par, mídias e pacotes de personagem. |
| `sync_transport.rs` | TLS 1.3 mútuo com fixação (pinning) de impressão digital SHA-256; porta `SYNC_TCP_PORT` (47310). |
| `sync_identity.rs` | Certificado autoassinado desta máquina, nome do computador e registro de máquinas pareadas (em `local_meta`). |
| `sync_discovery.rs` | Descoberta e anúncio mDNS/DNS-SD na LAN (`_escoladaemma._tcp.local.`). |
| `sync_pairing.rs` | Pareamento por código de 6 dígitos com SPAKE2 (identidades = fingerprints TLS) + confirmação HMAC. |
| `sync_overview.rs` | Visão geral da sincronização para as duas telas (app dos pais e ajustes do jogo): nome, endereços, pares, descobertos, código, último resultado. |
| `sync_service.rs` | Listener LAN, pareamento de uso único (3 min), sync com pares (com endereço descoberto ou último conhecido), ciclo periódico (5 min). |
| `src-tauri/src/sync_commands.rs` | Comandos Tauri da sincronização (visão geral via `sync_overview`, código, parear, sincronizar, esquecer, renomear). |
| `src-tauri/src/updater_commands.rs` | Comandos de atualização assinada (`check_app_update`, `install_app_update`) e metadados/créditos (`get_app_info`). |
| `*_tests.rs` | Testes do módulo homônimo (`#[path]`), fora do arquivo de produção. |

### 2.2 Frontend (`public/`) — JavaScript vanilla IIFE, sem build, limite < 480 linhas
| Arquivo | Responsabilidade Única |
| :--- | :--- |
| `index.html` | Estrutura das telas e ordem de carga dos scripts (limite 500 linhas). A cena do Correio é montada por JS (`#screen-letters` nasce vazio). |
| `js/app.js` | Orquestrador (`window.EscolaApp`): estado, rotas, `API` (única costura com o Rust via `invokeTauriCommand`), `applySchoolState`, `resolveMediaUrl`, escuta de `school-data-changed`. |
| `js/sprites.js` | Fachada de personagens (`window.EscolaSprites`): embutidos + registro de pacotes (`registerCharacterPacks`), voz por personagem. |
| `js/sprites-emma-leo.js`, `js/sprites-astro-bento.js` | SVG procedural dos personagens embutidos. |
| `js/sound.js` | Efeitos e vozes via Web Audio API (`window.EscolaSound`). Papel, esfregar (selo postal e quebra do selo de cera), tinta (uma por cor) e cera derretendo tocam gravações CC0 de `audio/` (sorteadas e com variação de velocidade), com versão sintetizada de reserva; baque do carimbo de cera, vulto suave e envio são sintetizados. Perfis de voz vêm de `EscolaSprites.getVoiceProfile`. |
| `js/dialog-stage.js` | Palco da Visual Novel (`window.EscolaDialogStage`). |
| `js/studio-stage.js` | Estúdio do Mini-Relatório (`window.EscolaStudioStage`). |
| `js/scene-editor.js` | Editor visual da cena da missão (falas, expressões, escolhas): gera os nós do roteiro sem JSON (`window.EscolaSceneEditor`). |
| `js/categories.js` | Fonte única das categorias (embutidas + criadas): missões e livros da estante (`window.EscolaCategories`). |
| `js/mission-board.js` | Panfletos de missão do Mural (`window.EscolaMissionBoard`). |
| `js/corkboard-stage.js` | Post-its de perguntas ainda sem missão no Mural, foco e conversão em missão (`window.EscolaCorkboardStage`). |
| `js/bookshelf-stage.js` | Estante: um livro por categoria; livro sai da estante, abre a capa e vira páginas (`window.EscolaBookshelf`). |
| `js/book-pages.js` | Páginas de uma descoberta (texto, imagem, carimbos, parecer), `fitPageContent` (`window.EscolaBookPages`). |
| `js/encyclopedia-stage.js` | Medalhas, bastidores dos pais, carimbo e criação de missão (`window.EscolaEncyclopediaStage`). |
| `js/auth-session-stage.js` | Login por papéis, criação de conta e perfil (`window.EscolaAuthSession`). `getActiveRole()` é usado por outros módulos. |
| `js/letters-art.js` | Arte do Correio (`window.EscolaLettersArt`): selos (`STAMP_CATALOG`, vindo do catálogo), emblemas SVG, selo de cera em duas metades, selo postal, carimbo, texturas de papel/madeira geradas por pixels, bordas rasgadas. |
| `js/letters-catalog.js` | Catálogos (`window.EscolaLettersCatalog`) preenchidos por `applyLettersCatalog(state.lettersCatalog)` a partir de `data/letters-catalog.json` (nada escrito aqui): papéis, tintas, letras, adesivos (cada item com `unlock`) e `getCharacterLetterProfile` (perfil de carta do personagem: genérico ← embutido ← pacote ← salvo pelo admin). |
| `js/letters-unlocks.js` | Regra `unlock` dos itens dos catálogos (`null` | `{badge}` | `{reports}`): `isUnlocked`, `describeUnlock` (`window.EscolaLettersUnlocks`). |
| `js/letters-stickers.js` | Adesivos: arte (emblema com borda branca), camada colada na folha e painel (`window.EscolaLettersStickers`). |
| `js/letters-sheets.js` | Folhas (`window.EscolaLettersSheets`): carta da Exploradora, papel timbrado do personagem, folha de escrita, `cleanLetterText`, encaixe do texto sem rolagem (`--line-scale`), dobra em três. |
| `js/letters-envelope.js` | Envelopes (`window.EscolaLettersEnvelope`): frente/verso, etiquetas, registro de respostas lidas (`localStorage`). |
| `js/letters-seal-game.js` | Jogo do selo (`window.EscolaSealGame`): segurar para derreter a cera e estampar. |
| `js/letters-desk-stage.js` | Mesa do Correio (`window.EscolaLettersDesk`): cena, paginação, modos Mesa/Escrever. |
| `js/letters-reader-stage.js` | Leitor (`window.EscolaLettersReader`): voo, giro do envelope, selo que estala, aba, carta que sai e desdobra. |
| `js/letters-reply-stage.js` | Resposta do personagem (`window.EscolaLettersReply`): admin escreve no papel do personagem e lacra com o selo dele. |
| `js/letters-compose-stage.js` | Escrever carta (`window.EscolaLettersCompose`): abas Para/Papel/Tinta/Letra/Selo, álbum de selos, envio animado. |
| `js/character-letter-editor.js` | Janela do admin: escrever carta como personagem e editar o perfil de carta (`window.EscolaCharacterLetterEditor`). |
| `js/characters-admin-stage.js` | Sub-aba Personagens (`window.EscolaCharactersAdminStage`). |
| `js/maintenance-stage.js` | Importação do `db.json` legado (`window.EscolaMaintenanceStage`). |
| `js/sync-stage.js` | Sincronização entre computadores e descoberta na rede (`window.EscolaSyncStage`). |
| `js/updater-credits-stage.js` | Atualizações assinadas e janela de créditos/licenças (`window.EscolaUpdaterCredits`). |
| `css/*.css` | Um arquivo por tela/módulo (`base-layout`, `dialog-stage`, `studio-stage`, `encyclopedia-parents`, `auth-session`, `corkboard-desk`, `mural-board`, `bookshelf`, `characters-admin`, `sync-stage`, `letters-paper`, `letters-scene`); `theme-storybook.css` (madeira, pergaminho, latão) é carregado por último e redefine os tokens; `styles.css` só agrega. |
| `audio/` | Efeitos sonoros CC0 em Ogg Opus mono (ver `CREDITS.md`). |
| `vendor/` | GSAP 3.12.5 + Flip e fontes (Lexend, Nunito, Patrick Hand, Cinzel, Kalam) **locais**. Nenhum recurso de CDN em runtime. |

### 2.3 Dados e pastas fora do código
| Caminho | Papel |
| :--- | :--- |
| `data/letters-catalog.json` | Catálogo do Correio (papéis, tintas, letras, adesivos, selos, perfis de carta dos personagens embutidos), fonte única: o núcleo o embute (`school_state::letters_catalog`) e entrega em `state.lettersCatalog`; o app aplica em `applySchoolState`; o jogo lê do estado. Ids conferidos contra `PAPER_STYLES`/`INK_IDS`/`FONT_IDS`/`STICKER_IDS` por teste. |
| `data/seed.json` | Conteúdo inicial **genérico** de uma instalação nova (embutido no executável). Sem nomes ou dados pessoais. |
| `data/db.json`, `data/uploads/` | Dados reais do servidor legado (ignorados no Git), importáveis pela aba Manutenção. |
| `private_docs/` | Tudo privado (ignorado no Git): documentos, infra Docker legada, `legacy-node/`, `character-packs/` (pacotes reais `.zip` + pastas), imagens originais. |
| Dados do app | `%APPDATA%\com.escoladaemma.app\` (`escola.sqlite3`, `uploads/`, `characters/`). |
| `.cargo/config.toml` | Local da máquina (ignorado): artefatos em `E:/escoladaemma-target` por falta de espaço no C:. |

---

## 3. Regras de Clean Code para Agentes de IA

### Regra 1: Limites Estritos de Contexto e Tamanho
1. **Teto de Arquivo:** nenhum arquivo de código acima de **480 linhas**; testes em `*_tests.rs` separados.
2. **Funções Curtas e Atômicas:** **menos de 40 linhas** e **uma responsabilidade**.
3. **Leitura Parcial Cirúrgica:** leia faixas de linhas; nunca despeje arquivos inteiros sem necessidade.

### Regra 2: Nomenclatura Grep-Friendly
* **PROIBIDO:** `handleData()`, `process()`, `doAction()`, `utils`, `helper()`, `item`, `temp`, `data2`.
* **OBRIGATÓRIO:** nomes compostos, semânticos e únicos no projeto.
  * Rust: `create_mission_report`, `update_student_title`, `save_base64_media`, `run_sync_session`, `run_pairing_as_initiator`.
  * Frontend: `renderDialogNode()`, `registerCharacterPacks()`, `applySchoolState()`, `renderSyncStage()`.
  * Comandos Tauri: verbo + objeto (`create_report`, `pair_sync_device`, `import_character_pack`).

### Regra 3: Contratos de Dados Explícitos e Unificados
*Cartas:* o texto gravado em `bodyText`/`replyText` NÃO inclui saudação nem assinatura (a folha as desenha). Dados antigos que as contêm são limpos na exibição por `cleanLetterText`. Sem emoji em texto de carta.

#### 3.1 Nó de Roteiro (Visual Novel)
```javascript
{
  "id": Number,
  "speaker": String,                 // id de personagem (embutido ou de pacote)
  "expressao_esquerda": String,      // expressão do personagem da esquerda (mentora)
  "expressao_direita": String,       // expressão do parceiro
  "text": String,
  "proximo": Number | null,          // null se houver escolhas ou isFinal
  "escolhas": [ { "texto": String, "proximo": Number, "preencherHipotese": String } ], // opcional
  "isFinal": Boolean                 // opcional
}
```

#### 3.2 Relatório (`reports`) e Carimbo (`stamps`)
```javascript
// reports — gravado SEM o campo stamps; build_full_school_state reembute os carimbos.
{
  "id": String,                      // "relatorio-<millis>-<6 hex>"
  "missionId": String, "missionTitle": String,
  "category": "cozinha" | "espaco" | "natureza" | "invencoes",
  "categoryNome": String, "icone": String,
  "hypothesis": String,
  "howTested": String,               // "como eu testei"; "" quando não preenchido (relatórios antigos não têm)
  "hypothesisResult": "sim" | "em_parte" | "nao" | null,   // "minha hipótese estava certa?"; validado por HYPOTHESIS_RESULTS
  "discoveryText": String,           // obrigatório
  "audioUrl": String | null,         // "/uploads/audio_<millis>_<hex>.<ext>"
  "imageUrl": String | null,         // "/uploads/desenho_<millis>_<hex>.<ext>"
  "emmaFeedback": String,
  "createdAt": String                // ISO
}
// stamps — coleção própria, ligada pelo reportId.
{ "id": String, "reportId": String, "author": String, "stampType": String, "stampLabel": String,
  "stampIcon": String, "comment": String, "createdAt": String }
```

#### 3.3 Perfil de Voz Procedural
```javascript
{ "pitch": Number, "jitter": Number, "type": "triangle" | "sine" | "square",
  "filterFreq": Number, "duration": Number, "gain": Number /* ≤ 0.35 */ }
```

#### 3.4 Conta (`accounts`)
```javascript
{
  "id": String,                      // "acc-<role>-<millis>-<hex>" (seed: "acc-pesquisadora" | "acc-pais" | "acc-admin")
  "name": String, "role": "pesquisadora" | "pais" | "admin", "roleLabel": String, "avatar": String,
  "pin": String,                     // NUNCA vai ao frontend (sanitize_account_for_state troca por "hasPin")
  "createdAt": String
}
```

#### 3.5 Carta (`letters`)
```javascript
{
  "id": String,                      // "carta-<millis>-<hex>"
  "authorId": String, "authorName": String, "authorAvatar": String,
  "subject": String, "bodyText": String,
  "paperStyle": "pergaminho" | "caderno" | "estrelado" | "botanico",
  "stampId": String, "stampIcon": String, "stampTitle": String,
  "toCharacterId": String,           // personagem destinatário (padrão "professora_emma"); quem responde
  "inkId": "azul"|"preto"|"marrom"|"verde"|"roxo"|"vermelho"|"dourado" | null,   // lista fixa, validada no Rust
  "fontId": "patrick"|"kalam"|"schoolbell"|"indie"|"caveat" | null,
  "stickers": [ { "id": String /* STICKER_IDS */, "x": Number /* % da folha, 0..100 */, "y": Number, "rot": Number /* -35..35 */ } ],  // até 6; validado em sanitize_letter_stickers
  "reportId": String | ausente,     // carta da Professora Emma que responde a um relatório (create_report_feedback_letter); editar o parecer reescreve replyText
  "direction": "recebida" | ausente,  // "recebida" = carta que o personagem enviou primeiro: fromCharacterId; bodyText "" e o texto vai em replyText (status "respondida")
  "status": "aguardando" | "respondida",
  "createdAt": String, "replyText": String /* "" até responder */, "repliedAt": String | null
  // O selo de cera, assinatura e papel da resposta vêm do perfil de carta do personagem, não da carta.
}
```

#### 3.6 Pacote de Personagem (`pack.json` na raiz da pasta ou do `.zip`)
```javascript
{
  "id": String,                      // [a-z0-9_]{2,40}; igual a um embutido = substitui
  "name": String, "role": String, "emoji": String,   // texto simples, ≤ 80 caracteres, sem < >
  "color": "#rrggbb", "bgAccent": "#rrggbb",
  "defaultExpression": String,       // precisa existir em expressions
  "voice": VoiceProfile,             // contrato 3.3, opcional
  "expressions": { "<expressao>": "<arquivo.png|jpg|webp>" },  // 1..40, ≤ 5 MB cada, sem subpastas
  "aliases": { "<expressao>": "<expressao existente>" },       // opcional
  "letter": {                        // opcional: perfil de carta do personagem (chaves desconhecidas são recusadas)
    "addressName": String, "greetingTo": String, "replyGreeting": String /* "{nome}" = quem escreveu */,
    "closing": String, "signature": String, "tagline": String,       // textos simples ≤ 80, sem < >
    "crestEmblem": String, "sealEmblem": String,                      // id de emblema (letters-art.js); desconhecido vira "estrela"
    "sealColor": "#rrggbb", "inkId": String, "fontId": String          // ids do catálogo de tintas/letras
  }
}
```

#### 3.7 Registro Sincronizável (tabela `records`)
```javascript
{ "collection": String /* [a-z_]{2,40} */, "id": String, "body": Object /* documento */,
  "updatedAt": String /* HLC "<millis13>-<contador5>-<device>" */, "deviceId": String, "deleted": Boolean }
```
* Coleções: `student` (id `perfil`), `missions`, `reports`, `stamps`, `questions`, `badges`, `accounts`, `letters`, `categories` (categorias criadas pelo admin: `{id, name, icon, color}`; embutidas em `categories.js`), `character_profiles` (perfil de carta editado pelo admin, id = personagem, corpo `{id, letter}` validado como o `letter` do contrato 3.6; sobrepõe o pacote), `character_packs` (pacotes de personagem importados: `{pack, assetHashes}` com sync das imagens).
* Módulo novo = coleção nova (sem migração). Exclusão = marca `deleted` (o sync propaga).
* **Seed = linha de base:** `seed_store_if_empty` grava via `put_baseline_records` (carimbo `BASELINE_RECORD_TIMESTAMP`, origem `seed`). Nunca gravar conteúdo inicial com carimbo normal: uma instalação nova sobrescreveria os dados reais da outra máquina no sync.
* Mudou o formato de uma coleção de forma incompatível? Adicione migração e incremente `RECORD_SCHEMA_VERSION` (máquinas em versões diferentes recusam o sync).

### Regra 4: Zero Código Morto, Zero Duplicação, Dependências Mínimas
1. **Crates Rust:** só as necessárias e justificadas (Tauri e plugins incl. `tauri-plugin-updater`, serde, rusqlite `bundled`, rustls/tokio-rustls/rcgen com feature `ring` — nunca `aws-lc`, spake2, hmac, sha2, zip, base64, chrono, uuid, if-addrs, mdns-sd). Nova crate exige motivo explícito.
2. **Frontend sem build e offline:** JavaScript vanilla (IIFE), sem bundler, sem CDN. Bibliotecas e fontes vendorizadas em `public/vendor/`, com o texto da licença ao lado de cada uma (vai junto no instalador).
3. **Sem código comentado ou legado:** substituiu, apague. O histórico do Git existe para isso.
4. **Regras canônicas únicas:** título, medalhas e parecer só em `school_rules.rs`/`school_actions.rs`; mesclagem de estado no frontend só em `applySchoolState`.
5. **`cargo check` sem avisos** de código não usado.

### Regra 5: Verificação Determinística (antes de concluir qualquer tarefa)
1. **Rust (na raiz):** `cargo test --workspace` (todos passam) e `cargo check --workspace --all-targets` (zero avisos).
2. **Frontend:** `node --check public/js/*.js`.
3. **Seed:** `node -e "const s=require('./data/seed.json'); console.log('Seed OK:', s.missions.length, 'missões')"`.
4. **App real:** `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS="--remote-debugging-port=9222" cargo tauri dev` e conduzir a página por DevTools Protocol (em dev o frontend roda em `http://127.0.0.1:1430`). Mídias dos protocolos se testam com `<img>`, não `fetch` (sem CORS).
5. **Verificação visual:** tire screenshot das telas alteradas. Checagem só de DOM não pega conteúdo cortado (as sub-abas dos pais usam `overflow: hidden`).
6. **Laboratório de design (navegador):** `node private_docs/design-lab/serve.js` serve `public/` em http://127.0.0.1:5173/ simulando o Tauri com dados reais (somente leitura) e recarga automática; atalhos `?as=admin|pesquisadora|pais` e `#/correio`. Use para iterar no visual; mutações não gravam. Não vai no instalador nem no Git.
7. **Limpeza:** testes no app criam `%APPDATA%\com.escoladaemma.app`; apague se não existia antes.

### Regra 6: Privacidade e Distribuição
1. **Tudo em `public/` vai para o instalador**, inclusive o que o Git ignora. Nunca coloque imagens, nomes ou dados pessoais lá.
2. Conteúdo pessoal entra só por pacote de personagem ou importação de `db.json`, guardados em `private_docs/`.
3. Configurações de segurança do usuário (firewall, perfil de rede) não são alteradas pelo agente; apenas informadas.
4. **Todo recurso de terceiros** (áudio, fonte, imagem, biblioteca) entra em `CREDITS.md` — autor, origem, licença e alterações — **antes** de ir para `public/`. Priorize licenças abertas (CC0, OFL, MIT, Apache); confira a licença na página de origem, nunca de memória. Downloads só com permissão do usuário.

### Regra 7: Economia de Tokens, Hierarquia e Delegação
1. **Agente líder:** define limites de arquivos, contratos de interface, schemas e divisão de tarefas.
2. **Subagentes:** pesquisas e varreduras pesadas, com contrato de entrada claro (arquivos, faixas de linha, formato esperado) e retorno filtrado.
3. **Concisão nas interações:** foco operacional; aponte caminhos de arquivo e relate só as alterações concretas.

### Regra 8: Cena do Correio (jogo e imersão)
1. **Zero rolagem:** nenhuma tela do Correio rola a página nem um contêiner. Texto longo se ajusta (`fitSheetText`/`--line-scale`); cartas novas têm limite de caracteres. Verifique medindo `scrollHeight - innerHeight` durante as animações.
2. **Sem emoji na arte:** selos, ícones e papéis são SVG ou pixels gerados (`letters-art.js`). Emoji só em textos de interface fora do Correio.
3. **Dados do personagem, não do código:** nenhuma assinatura, selo, saudação ou brasão de personagem fica escrito em módulo do Correio; tudo vem de `getCharacterLetterProfile`. Novos recursos de customização entram nos catálogos (`PAPERS`, `INKS`, `FONTS`, `STAMP_CATALOG`) e o Rust valida o id (`INK_IDS`, `FONT_IDS`).
4. **Animação com sentido físico:** cada passo imita um gesto real (virar, estalar, abrir a aba, sair da carta, desdobrar, derreter, estampar, enviar). Animações revertidas resolvem por `onReverseComplete` e `timeScale()` vem **antes** de `reverse()`.
5. **Testar animação:** a aba de teste roda a ~1 quadro/s; use `gsap.ticker.lagSmoothing(0)` e `gsap.globalTimeline.timeScale(n)` e confira o estado final e prints intermediários.
