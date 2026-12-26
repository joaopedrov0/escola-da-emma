# Diretrizes de Engenharia e Clean Code para Agentes de IA
> Baseado no artigo *"Clean Code pra Agentes de IA"* (Fabio Akita, 20/04/2026 — AkitaOnRails.com).
> **Atenção Agente:** Este arquivo é carregado no seu contexto a cada turno. Mantenha densidade máxima de informação. Zero preâmbulos, zero redundâncias e zero código morto. Cada instrução abaixo é um contrato imperativo de execução.

---

## 1. Visão Rápida & Contexto do Projeto

* **Nome:** Escola da Emma.
* **Propósito:** Jogo (Godot, `godot/`) e app dos pais (Tauri 2, `public/`), Windows, para uma aluna investigadora de 8 anos aprender ciências pelo Método Científico e Gamificação Significativa (BSCS 5E, Protege Effect, Teoria da Autodeterminação, RECIPE).
* **Arquitetura:** Standalone e **offline-first**. Cada instalação tem banco SQLite próprio e funciona sem rede. Duas máquinas da casa sincronizam pela LAN quando ambas estão ligadas (nenhuma é obrigatória). Repositório público só com a estrutura; nada pessoal no Git nem no instalador.
* **Personagens:**
  * **Embutidos (genéricos):** `professora_emma` (mentora), `chef_leo`, `astro_robo`, `jardineiro_bento`, `diego` (pizzaria).
  * **Fixos (`CANONICAL_CHARACTER_IDS` em `character_roster.rs`):** `professora_emma` e `diego`, os que têm lugar próprio no jogo. Não saem da escola (um registro antigo que os removeu é ignorado), mas trocam de imagem. Os outros só mandam e recebem cartas e aparecem nas histórias. SVG procedural no app dos pais; no jogo, círculo com a inicial até a arte do marco 8.
  * **Importados (pacotes privados, contrato 3.6):** adicionados pelo admin após a instalação; um pacote com o mesmo `id` de um embutido o substitui. Nunca hardcodar ids, nomes ou caminhos de sprite de personagens importados.
* **Jogo da aluna (Godot, sem login):** casa em T vista de cima; cada cômodo é um passo do método científico. Ver `godot/README.md`.
  1. *Mural (corredor):* missões e perguntas (post-its); cada missão abre a cena (roteiro do contrato 3.1) com escolhas que preenchem a hipótese.
  2. *Mesa de escrita:* mini-relatório (hipótese, como testou, se acertou, descoberta, desenho no Paint ou arquivo, voz) e cartas aos personagens (papel, tinta, letra, selo, adesivos com a regra `unlock` do catálogo; a folha de escrever é a mesma que mostra a carta no correio).
  3. *Biblioteca:* um livro por categoria com descobertas e carimbos; estojo de medalhas.
  4. *Caixa de correio:* cartas com envelope, selo de cera que estala e folha que desdobra; a Professora Emma responde cada relatório com uma carta. **Qualquer personagem recebe cartas** e responde com o próprio estilo (perfil de carta, contrato 3.6).
  5. *Porta da frente → Pizzaria do Diego:* abre quando ela lê o convite do Diego, que chega no terceiro relatório dela (o do seed não conta). Na mesa de máquinas ela monta uma linha de pizza e puxa a alavanca um passo por vez; errar não custa nada. Fases em `godot/scripts/pizzeria_levels.gd` (por enquanto o capítulo 1).
  6. *Pausa (Esc):* nome, título e roupa da aluna; *Ajustes dos pais* direto da pausa (sem PIN), pareamento e sincronização; "Esquecer" pede confirmação.
  7. *Oficina (sala à direita da entrada, atrás de uma porta trancada; a regra que abre é `is_unlocked`, em `workshop_door.gd`):* na bancada ela vê um objeto de frente, de lado e de cima e monta com cubos; a conferência é automática. Seis desenhos guiados e treino sorteado sem limite (`workshop_puzzles.gd`, `workshop_training.gd`).
* **App dos pais (Tauri, só contas `pais` e `admin`, sem PIN; separação de interface, **não** é segurança):** páginas Perguntas (viram missão), Missões (roteiro da cena em texto com prévia ao vivo), Relatórios (carimbos e parecer da Emma, que reescreve a carta dela), Cartas (resposta no papel do personagem), Personagens (um cartão por personagem; Editar abre uma tela só dele com imagem, nome, papel, cor e papel de carta; novo, importar, tirar e trazer de volta) e Manutenção (sincronização, `db.json` legado, atualizações e créditos).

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
| `school_actions.rs` | Operações da aluna: perfil (com `playerLook`, a aparência escolhida no espelho do jogo), relatórios (+ `update_student_title`), carimbos, parecer, perguntas, missões. |
| `pizzeria.rs` | Pizzaria do Diego: carta-convite com id fixo no terceiro relatório próprio (também para bancos antigos, ao abrir o jogo), fases terminadas e `state.pizzeria` (`{hostId, invitationLetterId, invited, completedLevels}`). |
| `account_letter_actions.rs` | Contas (entrar escolhendo a conta, sem PIN; criação, edição) e cartas (envio, resposta). |
| `category_actions.rs` | Criação de categorias (id seguro e único, nome simples, cor hex). |
| `character_letter_actions.rs` | Carta enviada por personagem (`create_character_letter`) e a da mentora que responde a um relatório. |
| `character_actions.rs` | Salvar um personagem inteiro (`save_character`): imagem, nome, papel, cor e perfil de carta de uma vez. A imagem só vai quando muda; `restoreOriginal` devolve a original de um embutido. |
| `src-tauri/src/school_commands.rs` | Comandos Tauri finos que delegam para as ações (só o que o app dos pais usa; o que a aluna grava vem pelo jogo); `import_legacy_database`. |
| `media_store.rs` | Mídias base64 → `uploads/` (PNG/JPEG/WebP/áudio; SVG proibido; ≤ 25 MB); nomes seguros; cópia de uploads legados. |
| `character_pack.rs` | Pacotes de personagem: validação, importação (pasta ou `.zip`, sem extrair por caminho), listagem, remoção, imagens. Sem Tauri (também entra no jogo Godot). |
| `src-tauri/src/character_pack_commands.rs` | Comandos Tauri dos pacotes de personagem e a pasta `characters/` do app. |
| `character_roster.rs` | Quem está na escola: os fixos (`CANONICAL_CHARACTER_IDS`) nunca saem; os outros podem sair (só esconde, desenho e pacote ficam) e voltar. A mentora é sempre a Professora Emma (`mentorCharacterId`): escreve as cartas dos relatórios e abre as missões novas. Registro `character_roster`, sincronizado. |
| `character_picture.rs` | Personagem feito com uma imagem só (nome, papel, cor, retrato) vira um pacote com a expressão `retrato`; com o `id` de um existente, troca a imagem e mantém perfil de carta e voz. |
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
| `workshop.rs` | Oficina de montar: desenhos guiados feitos e treinos por nível (cada computador conta os seus; `state.workshop` traz a soma). |
| `*_tests.rs` | Testes do módulo homônimo (`#[path]`), fora do arquivo de produção. |

### 2.2 App dos pais (`public/`) — JavaScript vanilla IIFE, sem build, limite < 480 linhas
| Arquivo | Responsabilidade Única |
| :--- | :--- |
| `index.html` | Moldura (topo, menu lateral), as seis páginas, janelas (entrar, meu perfil, carimbo) e ordem de carga dos scripts. |
| `js/app.js` | Orquestrador (`window.EscolaApp`): estado, rotas `#/<página>`, `API` (única costura com o Rust via `invokeTauriCommand`), `applySchoolState`, `resolveMediaUrl`, escuta de `school-data-changed`. |
| `js/auth-session-stage.js` | Contas `pais`/`admin` (`window.EscolaAuthSession`): entrar tocando na conta, criar conta, Meu perfil; sem conta, a página fica escondida atrás da janela de entrar. |
| `js/questions-page.js` | Página Perguntas (`window.EscolaQuestionsPage`): pendentes primeiro, "Transformar em missão". |
| `js/missions-page.js` | Página Missões (`window.EscolaMissionsPage`): tabela das publicadas, categoria nova, formulário e publicação. |
| `js/mission-script.js` | Roteiro da cena em texto → nós do contrato 3.1 (`window.EscolaMissionScript`): `Nome (expressão): fala`, `- escolha`, `hipótese:`, `#`; problemas por linha; roteiro modelo. |
| `js/mission-script-preview.js` | Prévia ao vivo do roteiro (`window.EscolaMissionScriptPreview`): fala do cursor como na casa, escolhas, problemas e avisos de expressão, nomes que podem falar. |
| `js/reports-page.js` | Página Relatórios (`window.EscolaReportsPage`): lista, relatório inteiro, carimbo e parecer da Emma. |
| `js/letters-page.js` | Página Cartas (`window.EscolaLettersPage`): lista (as que esperam resposta primeiro), a carta dela e a resposta no papel timbrado do personagem; escrever como personagem. |
| `js/categories.js` | Fonte única das categorias (embutidas + criadas) (`window.EscolaCategories`). |
| `js/sprites.js` | Fachada de personagens (`window.EscolaSprites`): embutidos + registro de pacotes (`registerCharacterPacks`), expressões de cada um (`getCharacterExpressions`). |
| `js/sprites-emma-leo.js`, `js/sprites-astro-bento.js` | SVG procedural dos personagens embutidos (cada renderizador expõe `.expressions`). |
| `js/letters-catalog.js` | Catálogos (`window.EscolaLettersCatalog`) preenchidos por `applyLettersCatalog(state.lettersCatalog)` a partir de `data/letters-catalog.json` (nada escrito aqui) e `getCharacterLetterProfile` (genérico ← embutido ← pacote ← salvo pelo admin). |
| `js/letters-art.js` | Arte das folhas (`window.EscolaLettersArt`): emblemas, selo de cera, texturas de papel geradas por pixels, bordas rasgadas, selos do catálogo. |
| `js/letters-sheets.js` | Folhas (`window.EscolaLettersSheets`): a carta dela no papel escolhido, o papel timbrado do personagem (leitura ou escrita), encaixe do texto (`--line-scale`). |
| `js/letters-stickers.js` | Camada de adesivos colados na folha dela (`window.EscolaLettersStickers`). |
| `js/character-letter-editor.js` | Janela: escrever carta como personagem (`window.EscolaCharacterLetterEditor`). |
| `js/characters-roster.js` | Quem saiu da escola (`window.EscolaCharactersRoster`): tirar, o aviso com "Desfazer", "Trazer de volta" e "Apagar de vez" para um importado que saiu. |
| `js/characters-admin-stage.js` | Página Personagens (`window.EscolaCharactersAdminStage`): os cartões (selo "Sempre na escola" nos fixos), Importar e as rotas `#/personagens`, `#/personagens/novo` e `#/personagens/editar/<id>`. |
| `js/character-edit-form.js`, `js/character-edit-page.js` | Tela Editar personagem: o HTML do formulário; e o rascunho de cada um (sobrevive ao sync e a sair da tela), a prévia da carta ao vivo, a imagem e o salvar (`window.EscolaCharacterEditPage`). |
| `js/maintenance-stage.js` | Importação do `db.json` legado (`window.EscolaMaintenanceStage`). |
| `js/sync-stage.js` | Sincronização entre computadores e descoberta na rede (`window.EscolaSyncStage`). |
| `js/updater-credits-stage.js` | Atualizações assinadas e janela de créditos/licenças (`window.EscolaUpdaterCredits`). |
| `css/*.css` | `admin-base` (tema, moldura, cartões, botões, formulários, janelas), `admin-pages` (listas e detalhes, relatório, folhas das cartas), `mission-script`, `auth-session`, `characters-admin`, `character-edit`, `sync-stage`, `letters-paper` (folhas e adesivos). |
| `vendor/fonts/` | Letras das cartas e Cinzel (papel timbrado) **locais**, com as licenças. Nenhum recurso de CDN em runtime. A interface usa a fonte do sistema. |

### 2.3 Dados e pastas fora do código
| Caminho | Papel |
| :--- | :--- |
| `data/letters-catalog.json` | Catálogo do Correio (papéis, tintas, letras, adesivos, selos, perfis de carta dos personagens embutidos), fonte única: o núcleo o embute (`school_state::letters_catalog`) e entrega em `state.lettersCatalog`; o app aplica em `applySchoolState`; o jogo lê do estado. Ids conferidos contra `PAPER_STYLES`/`INK_IDS`/`FONT_IDS`/`STICKER_IDS` por teste. |
| `godot/audio/`, `godot/fonts/`, `godot/art/` | Efeitos sonoros CC0 em Ogg Vorbis, as fontes do jogo (Andika na interface, letras das cartas) e as folhas de pixel art CC0 da Kenney, com as licenças (ver `CREDITS.md` e `godot/CREDITS.md`). |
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

#### 3.1 Nó de Roteiro (cena da missão)
Os pais escrevem o roteiro em texto (`mission-script.js`) e ele vira estes nós; o jogo os toca em `mission_scene_panel.gd`, que também lê os nomes antigos (`autor`, `expressao`, `texto`, `hipotese`).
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
  "discoveryText": String,           // obrigatório; nos relatórios em blocos, os parágrafos juntados
  "audioUrl": String | null,         // "/uploads/audio_<millis>_<hex>.<ext>"; em blocos, a primeira gravação
  "imageUrl": String | null,         // "/uploads/desenho_<millis>_<hex>.<ext>"; em blocos, o primeiro desenho
  "blocks": Array | ausente,         // relatório escrito no livro do jogo (report_blocks.rs), na ordem dela:
                                     // {type:"heading"|"text", text} | {type:"image"|"audio", url} | {type:"result", value}
                                     // ao criar, as mídias chegam como dataUrl; até 40 blocos, 4000 letras por bloco;
                                     // precisa de pelo menos um parágrafo. Sem "blocks", vale o formato em campos.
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
* Coleções: `student` (id `perfil`), `missions`, `reports`, `stamps`, `questions`, `badges`, `accounts`, `letters`, `categories` (categorias criadas pelo admin: `{id, name, icon, color}`; embutidas em `categories.js`), `character_profiles` (o que os pais mudaram num personagem, id = personagem, corpo `{id, letter, identity}`: `letter` validado como o do contrato 3.6, sobrepõe o pacote; `identity` = `{name, role, color}`, vale para embutido sem pacote e pode faltar em registros antigos), `character_packs` (pacotes de personagem importados: `{pack, assetHashes}` com sync das imagens), `pizzeria_levels` (uma por fase terminada na pizzaria, id = fase: `{id, completedAt}`; dois computadores somam as fases).
* Coleção da oficina: `workshop_progress` (um registro por desenho guiado, `{id, completedAt}`, e um por computador com os treinos, `{id: "treino-<device>", solvedByLevel}`).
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
2. **App dos pais:** `node --check public/js/*.js` e `node tests/mission-script.test.js` (roteiro da cena).
3. **Seed:** `node -e "const s=require('./data/seed.json'); console.log('Seed OK:', s.missions.length, 'missões')"`.
4. **App real:** `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS="--remote-debugging-port=9222" cargo tauri dev` e conduzir a página por DevTools Protocol (em dev o frontend roda em `http://127.0.0.1:1430`). Mídias dos protocolos se testam com `<img>`, não `fetch` (sem CORS).
5. **Verificação visual:** tire screenshot das telas alteradas (app dos pais e jogo). Checagem só de DOM ou de estado não pega conteúdo cortado.
6. **Laboratório de design (navegador):** `node private_docs/design-lab/serve.js` serve `public/` em http://127.0.0.1:5173/ simulando o Tauri com dados reais (somente leitura) e recarga automática; as páginas são `#/perguntas`, `#/missoes`, `#/relatorios`, `#/cartas`, `#/personagens`, `#/manutencao`. Use para iterar no visual; mutações não gravam. Não vai no instalador nem no Git.
7. **Jogo:** `cargo build -p escola-godot` e `godot --headless --path godot -- --house-check` (e `-- --core-check`); código 0 = passou.
8. **Limpeza:** testes no app criam `%APPDATA%\com.escoladaemma.app`; apague se não existia antes.

### Regra 6: Privacidade e Distribuição
1. **Tudo em `public/` vai para o instalador**, inclusive o que o Git ignora. Nunca coloque imagens, nomes ou dados pessoais lá.
2. Conteúdo pessoal entra só por pacote de personagem ou importação de `db.json`, guardados em `private_docs/`.
3. Configurações de segurança do usuário (firewall, perfil de rede) não são alteradas pelo agente; apenas informadas.
4. **Todo recurso de terceiros** (áudio, fonte, imagem, biblioteca) entra em `CREDITS.md` — autor, origem, licença e alterações — **antes** de ir para `public/`. Priorize licenças abertas (CC0, OFL, MIT, Apache); confira a licença na página de origem, nunca de memória. Downloads só com permissão do usuário.

### Regra 7: Economia de Tokens, Hierarquia e Delegação
1. **Agente líder:** define limites de arquivos, contratos de interface, schemas e divisão de tarefas.
2. **Subagentes:** pesquisas e varreduras pesadas, com contrato de entrada claro (arquivos, faixas de linha, formato esperado) e retorno filtrado.
3. **Concisão nas interações:** foco operacional; aponte caminhos de arquivo e relate só as alterações concretas.

### Regra 8: Correio do jogo (imersão)
1. **Sem rolagem na carta:** a folha tem tamanho fixo (`letter_sheet_view.gd`) e o texto longo encolhe em passos (`BODY_FONT_STEPS`); cartas novas têm limite de caracteres.
2. **Sem emoji na arte nem no texto da carta:** envelopes, selos e papéis são desenhados por código (`envelope_art.gd`, `letter_sheet_view.gd`); `clean_letter_text` tira emoji e saudação/assinatura antigas.
3. **Dados do personagem, não do código:** nenhuma assinatura, selo, saudação ou brasão fica escrito em script do Correio; tudo vem do perfil de carta (`letter_catalog.gd`/`getCharacterLetterProfile`, mesma ordem: genérico ← embutido ← pacote ← salvo pelo admin). Novos recursos de customização entram em `data/letters-catalog.json` e o Rust valida o id (`INK_IDS`, `FONT_IDS`).
4. **Animação com sentido físico:** cada passo imita um gesto real (chegar, estalar o selo, abrir a aba, sair e desdobrar a carta, dobrar e voar ao enviar), em tweens do Godot.
5. **Testar:** o `--house-check` abre cartas e envia uma; confira os prints intermediários quando mexer na animação.
