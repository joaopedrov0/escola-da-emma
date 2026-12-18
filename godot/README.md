# Escola da Emma: demo da casa no Godot

Protótipo para testar o lado da aluna como jogo. A Emma anda por uma casa em T, vista de cima (estilo Stardew Valley ou Soul Knight):

- **Entrada** (embaixo): caixa de correio ao lado da porta da frente.
- **Hall** (em frente): o mural de missões na parede do fundo.
- **Biblioteca** (à esquerda): a estante.
- **Sala de Escrita** (à direita): a mesa de escrita.

A casa ainda usa textos de exemplo. O **marco 1** liga o núcleo em Rust do app ao Godot: um painel de teste (tecla **F9**) abre o banco SQLite real do jogo e a sincronização com o app dos pais. Veja [Núcleo em Rust (marco 1)](#núcleo-em-rust-marco-1).

## Como abrir e jogar

1. Instale o **Godot 4.3 ou mais novo**, versão padrão (não precisa da versão .NET): <https://godotengine.org/download>.
2. No Gerenciador de Projetos, clique em **Importar** e escolha `godot/project.godot` desta branch.
3. Abra o projeto e aperte **F5** (ou o botão de play).

Na primeira abertura o Godot cria a pasta `godot/.godot/` (ignorada pelo Git).

## Controles

| Tecla | Ação |
| :--- | :--- |
| WASD ou setas | Andar |
| E | Usar o objeto mais perto (a tecla aparece quando a Emma chega perto) |
| Esc (ou E) | Fechar o painel de perto |

## O que é provisório

- **Toda a arte:** chão, paredes, objetos e a Emma (um círculo) são formas desenhadas por código em `scripts/`. Nenhuma imagem de terceiros.
- **Os painéis de perto:** cada objeto abre um painel com texto de exemplo (missões, livros e carta inventados). Nada vem do banco.
- **A fonte:** é a fonte padrão embutida no Godot (Open Sans SemiBold). A Andika, pensada para leitura infantil, fica para depois, porque o projeto só baixa recursos com permissão.
- **Sem som, sem animação, sem salvar.**

## Estrutura

| Arquivo | Responsabilidade |
| :--- | :--- |
| `scenes/school_house.tscn` | Cena principal (só aponta para o script). |
| `scripts/school_house.gd` | Monta tudo: controles, casa, objetos, Emma com câmera, painel e dica de teclas. |
| `scripts/house_layout.gd` | Mapa da casa em letras (`HOUSE_MAP`), desenho do chão e das paredes, colisão. |
| `scripts/emma_player.gd` | A Emma: andar com teclado e colisão. |
| `scripts/house_interactable.gd` | Objeto da casa: desenho, área de alcance e a tecla E. |
| `scripts/object_closeup_panel.gd` | Painel de perto com título, texto e Esc para fechar. |
| `escola_core.gdextension` | Onde o Godot acha a biblioteca Rust (`escola-godot/target/…`) em Windows e Linux. |
| `scripts/core_check_launcher.gd` | Sempre carregado: F9 abre o painel do núcleo; `-- --core-check` roda o teste automático. |
| `scenes/core_check.tscn`, `scripts/core_check.gd` | Painel do núcleo (banco real do jogo, pareamento, sincronização). |
| `scripts/core_check_runner.gd` | Teste automático do núcleo, uma linha `CORE CHECK` por etapa. |
| `export_presets.cfg` | Exportação para Windows (`build/windows/`) e Linux (`build/linux/`), com o `.pck` embutido no executável. |

Para mudar a planta da casa, edite `HOUSE_MAP` em `scripts/house_layout.gd` (cada letra é um quadrado de 48 px) e as posições em `HOUSE_OBJECTS` em `scripts/school_house.gd`.

## Núcleo em Rust (marco 1)

A extensão `escola-godot/` (na raiz do repositório) compila os módulos do núcleo que já existem em `src-tauri/src` (banco, regras, ações, sincronização) numa biblioteca que o Godot carrega pelo arquivo `escola_core.gdextension`. Os arquivos do núcleo não saíram do lugar: separar o núcleo numa crate própria é o marco 2.

O GDScript fala com o núcleo pelo nó `EscolaCore`, sempre em JSON (o mesmo formato do app Tauri):

| Método ou sinal | O que faz |
| :--- | :--- |
| `open_store(pasta)` | Abre ou cria `escola.sqlite3` na pasta (aceita `user://`), põe o seed e liga a sincronização. Devolve `""` ou o erro. |
| `school_state_json()` | Missões, relatórios, perguntas, cartas e o resto do estado da escola. |
| `create_question(texto)` | Grava uma pergunta da aluna. |
| `sync_overview_json()` | Nome do computador, endereço, porta, pares, código de pareamento e última sincronização. |
| `open_pairing()` / `sync_now()` | Abre o pareamento por 3 minutos (devolve o código) / sincroniza agora, sem travar o jogo. |
| sinal `school_data_changed` | A sincronização trouxe dados novos. |
| sinal `core_log(linha)` | Aviso do núcleo (porta ocupada, rede indisponível, falha de sincronização). |

A rede roda em duas threads próprias do tokio; o Godot nunca espera por ela.

### Compilar e abrir no editor

1. Instale o Rust (1.94 ou mais novo).
2. Na pasta `escola-godot/`, rode `cargo build` (para o editor) e `cargo build --release` (para exportar).
3. Abra `godot/project.godot` no Godot 4.3 ou mais novo, jogue com **F5** e aperte **F9** para abrir o painel do núcleo.

O painel usa o banco do próprio jogo, em `user://` (no Windows, `%APPDATA%\Godot\app_userdata\Escola da Emma (demo da casa)`), separado do banco do app dos pais.

### Testar a sincronização com o app dos pais

O app dos pais e o jogo usam a mesma porta (47310), então precisam estar em **computadores diferentes** na mesma rede. No jogo, aperte F9 e **Abrir pareamento**; no app dos pais, em Manutenção, digite o endereço e o código que o painel mostra. Depois, **Criar pergunta de teste** no jogo e **Sincronizar agora**: a pergunta aparece no Mural do app dos pais.

### Teste automático

`godot --headless --path godot -- --core-check` abre um banco novo, lê, grava, espera a porta de sincronização, confere que o jogo continua rodando e fecha com código 0 (passou) ou 1. O mesmo vale para o jogo exportado: `EscolaDaEmma.console.exe --headless -- --core-check`.

O GitHub Actions (`.github/workflows/godot-windows.yml`) faz isso a cada push que mexe no jogo ou no núcleo: testa o núcleo, confere que o app dos pais ainda compila, exporta o jogo para Windows com o Godot 4.8 oficial, roda o teste no `.exe` e deixa a pasta do jogo em **Artifacts** na página da execução.
