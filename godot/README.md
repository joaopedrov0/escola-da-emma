# Escola da Emma: demo da casa no Godot

Protótipo para testar o lado da aluna como jogo. A Emma anda por uma casa em T, vista de cima (estilo Stardew Valley ou Soul Knight):

- **Entrada** (embaixo): caixa de correio ao lado da porta da frente.
- **Hall** (em frente): o mural de missões na parede do fundo.
- **Biblioteca** (à esquerda): a estante.
- **Sala de Escrita** (à direita): a mesa de escrita.
- **Oficina** (ao lado da entrada, atrás de uma porta trancada): a bancada de montar com blocos.
- **Pizzaria do Diego** (pela porta da frente): abre quando ela lê a carta que o Diego manda no terceiro relatório dela.

O mural, a estante e o correio mostram os dados reais do banco do jogo (marco 3). Na mesa de escrita a aluna entrega o mini-relatório ou escreve uma carta, e no mural ela prega perguntas novas (marcos 4 e 6). No mural, cada missão abre a cena dela: a conversa que os pais escreveram no roteiro, com escolhas que preenchem a hipótese; no fim, a mesa abre já na missão (marco 7). No correio da entrada ela abre as cartas: o envelope chega, o selo estala, a aba levanta e a carta desdobra (marco 6). O banco do jogo tem o mesmo formato do banco do app dos pais e recebe os dados dele pela sincronização. Na pausa (**Esc** na casa) ficam o nome dela e os ajustes dos pais (sem PIN): pareamento com o app dos pais e sincronização (marco 5). Veja [Núcleo em Rust](#núcleo-em-rust).

O jogo toca os efeitos sonoros do projeto (papel, tinta, cera e livros) e usa a fonte Andika, feita para leitura infantil (marco 8).

## Como abrir e jogar

1. Instale o **Godot 4.3 ou mais novo**, versão padrão (não precisa da versão .NET): <https://godotengine.org/download>.
2. No Gerenciador de Projetos, clique em **Importar** e escolha `godot/project.godot` desta branch.
3. Abra o projeto e aperte **F5** (ou o botão de play).

Na primeira abertura o Godot cria a pasta `godot/.godot/` (ignorada pelo Git).

## Controles

| Tecla | Ação |
| :--- | :--- |
| WASD ou setas | Andar |
| E | Usar o objeto mais perto (a tecla aparece quando a Emma chega perto); nos painéis, E sempre usa ou escolhe o que está marcado (abrir, ver a cena, vestir, continuar) |
| Setas (ou W/S) | Escolher um item no painel de perto |
| Setas (na estante) | Escolher o livro; com o livro aberto, virar a página (Esc volta à estante) |
| Seta para a esquerda (na cena) | Voltar à fala anterior |
| Enter (no mural) | Ver a cena da missão escolhida, ou escrever uma pergunta nova para o quadro |
| E, Enter ou Espaço (na cena) | Mostrar o texto inteiro ou ir para a próxima fala |
| Setas, E, Espaço (na mesa de máquinas) | Escolher o lugar, pôr ou tirar a máquina, puxar a alavanca (Enter também); R recomeça e Esc sai. Com o mouse: clicar no lugar e nos botões |
| PgUp / PgDn | Rolar o texto do item escolhido |
| Esc | Fechar o painel de perto. Nas mesas de escrita, fechar guarda o rascunho, que volta quando ela abre a mesa de novo |
| Esc (andando pela casa) | Pausa: nome, título e roupa dela, os ajustes dos pais, a tela cheia, o som e Sair do jogo |

Cada tecla que aparece numa tela é desenhada como as do guia do canto (`scripts/key_hint.gd`), e clicar nela faz o mesmo que apertar a tecla. O jogo abre em tela cheia na primeira vez.
| F9 | Painel de teste do núcleo (só no editor e em exportações de debug) |

## O que é provisório

- **A arte da casa:** pixel art em 3x. A estante, a mesa, plantas, quadros e castiçais vêm dos pacotes CC0 da Kenney (`art/kenney/`). Chão, paredes, tapetes, mural e correio são desenhados por código na mesma grade, porque os pacotes não têm essas peças. A menina que anda pela casa é desenhada à mão, ponto a ponto (`player_looks.gd`): três aparências, cada uma de frente, de costas e de lado, com quadros de passo. Ela escolhe a sua no espelho da entrada, e a escolha fica no perfil dela (`playerLook`), que sincroniza.
- **Os personagens da história** não andam pela casa: nas cartas, no correio e nas cenas aparecem com a imagem que os pais mandaram, como veio. Sem imagem, os quatro embutidos usam o desenho do app dos pais (`art/personagens/`, copiado de `public/js/sprites-*.js` por `node tests/character-svgs.test.js --write`), e um personagem novo vira um círculo com a inicial.
- **Os painéis de perto:** a estante tem as lombadas dos livros e abre cada descoberta como ela escreveu, em páginas; o relatório é escrito no mesmo livro aberto, como um documento (os títulos sugeridos são texto comum, que ela usa, troca ou apaga; a barra de cima põe título, desenho, Paint, voz e "acertei?"); o correio é uma conversa por personagem, com as cartas novas lacradas; a carta é escrita na própria folha; o mural tem a lista de missões e o cartaz da escolhida. Ainda faltam do app as texturas de papel e madeira, os adesivos, o jogo de derreter a cera e o álbum de selos.
- **Retratos na cena da missão:** personagens de pacotes importados aparecem com a imagem da expressão; os quatro embutidos têm um retrato em pixel art, igual para todas as expressões.

## Estrutura

| Arquivo | Responsabilidade |
| :--- | :--- |
| `scenes/school_house.tscn` | Cena principal (só aponta para o script). |
| `scripts/school_house.gd` | Monta tudo: controles, casa, objetos, Emma com câmera, painel e dica de teclas. |
| `scripts/house_layout.gd` | Mapa da casa em letras (`HOUSE_MAP`), chão de tábuas e paredes de tijolo em pixel art, colisão. |
| `scripts/house_decor.gd` | Tapetes, plantas, quadros, castiçais e a mesa da biblioteca (os sólidos têm colisão). |
| `scripts/pixel_sheet.gd` | Folhas da Kenney: desenhar uma célula (ou uma fileira) em 3x e montar um retrato para a interface. |
| `scripts/emma_player.gd`, `scripts/player_looks.gd` | A menina: andar com teclado, virar de frente, de costas ou de lado com os quadros de passo, na aparência que ela escolheu. |
| `scripts/look_picker_panel.gd` | Espelho da entrada: as três aparências lado a lado; a escolhida vai para o perfil pelo núcleo (`set_player_look`). |
| `scripts/house_interactable.gd` | Objeto da casa: desenho em pixel art, área de alcance e a tecla E. |
| `scripts/game_theme.gd` | Visual dos botões, campos, listas e barras de rolagem na paleta de madeira e papel (muda o tema padrão do Godot); variação `PrimaryButton` para a ação principal. |
| `scripts/mission_board_panel.gd` | Mural: quadro de cortiça com a lista das missões ainda sem relatório à esquerda (a concluída sai do mural; o relatório fica na estante) e o cartaz da escolhida à direita, com o texto inteiro, a dica em destaque, "Ver a cena" e "Escrever o relatório"; as perguntas ficam como post-its embaixo, com o campo para pregar outra. |
| `scripts/library_panel.gd`, `scripts/library_book_view.gd` | Estante: lombadas por assunto e a caixa de medalhas; o livro aberto em duas páginas, com setas para virar. |
| `scripts/house_closeup_entries.gd` | Livros da estante por assunto e datas no formato daqui (só leitura). |
| `scripts/school_core.gd` | Autoload `SchoolCore`: abre o banco do jogo uma vez, guarda o estado e avisa quando a sincronização traz dados. |
| `scripts/report_desk_panel.gd`, `scripts/report_block_editor.gd`, `scripts/report_block_rows.gd`, `scripts/report_blocks.gd`, `scripts/book_spread.gd` | Relatório escrito no livro aberto da estante (`book_spread.gd`, com a dobra no meio): barra de ferramentas em cima (missão, título/texto, desenho, Paint, voz, "acertei?"), blocos que correm pelas páginas como num documento (Enter abre parágrafo, Backspace junta ou apaga), botões de entregar embaixo; entrega pelo núcleo (`blocks`) e mostra título e medalhas novas. `report_blocks.gd` também mostra os blocos no livro da estante. |
| `scripts/report_media_capture.gd`, `scripts/paint_sheet_watcher.gd` | Desenho e voz em data URL base64 (o formato que o núcleo aceita). "Abrir o Paint" abre uma folha em branco da pasta do jogo e, cada vez que ela salva no Paint, o desenho entra (ou muda) no relatório sozinho. |
| `scripts/desk_drafts.gd`, `scripts/desk_question.gd`, `scripts/report_delivered_card.gd` | Rascunhos das duas mesas (guardados ao fechar, na pasta de dados do jogo), a pergunta antes de apagar e antes de mandar um relatório sem texto, e o cartão grande da entrega, que diz que a resposta chega pelo correio quando alguém escrever. |
| `scripts/house_news.gd` | Novidades da casa: a bandeirinha do correio só sobe com carta não aberta, e a bolinha do mural aparece com missão que ela ainda não viu (a etiqueta NOVA também). |
| `scripts/voice_recorder.gd` | Gravador do microfone num barramento mudo (`AudioEffectRecord`), até 60 s. |
| `scripts/mailbox_panel.gd`, `scripts/mail_conversations.gd`, `scripts/letter_card.gd` | Correio como app de mensagens: personagens à esquerda, a conversa à direita (as dela à direita, as recebidas à esquerda, as novas lacradas até abrir); cada carta usa a mesma folha da mesa, só para ler, então aparece igual a quando foi escrita; "Escrever para" abre a carta já endereçada; cartas lidas em `cartas-lidas.json` (só nesta máquina). |
| `scripts/letter_sheet_art.gd` | A arte das folhas de carta, igual à do app dos pais: texturas de papel (`art/papel/`, feitas por `tools/gerar-texturas-de-papel.py`), borda rasgada, selo de cera com emblema, brasão do papel timbrado e o raminho do botânico. Os emblemas são os SVG do app; `node tests/letter-emblems.test.js` confere que continuam iguais. |
| `scripts/letter_compose_panel.gd`, `scripts/letter_choice_tiles.gd`, `scripts/letter_writing_sheet.gd`, `scripts/letter_sticker.gd` | Carta na mesa: gaveta de ladrilhos (para quem, papel, tinta, letra, selo e adesivos; os presos dizem como soltar) e a folha em que ela escreve e cola até 6 adesivos (arrasta para mudar de lugar, clica para descolar); enviar dobra a folha no envelope. Os adesivos são os do app (`art/adesivos/`, copiados por `node tests/sticker-svgs.test.js --write`). |
| `scripts/envelope_art.gd` | Envelope desenhado por código (selo de cera, aba, destinatário e etiqueta NOVA!). |
| `scripts/game_sound.gd` | Autoload `GameSound`: toca os efeitos de `audio/` por nome (papel, tinta, cera, livro, passos), com variação de tom; mudo nas checagens. Os passos são feitos por `tools/gerar-sons-de-passos.py`. |
| `scripts/game_update.gd`, `scripts/update_notice.gd`, `escola-godot/src/game_update.rs` | Atualização do jogo exportado para Windows: ao abrir, lê o `jogo-latest.json` do último release estável; havendo versão nova, mostra um bilhete no canto e, na pausa, o botão de atualizar. Num clique baixa o .zip, o núcleo confere a assinatura (mesma chave do app dos pais) e os arquivos da pasta do jogo são trocados (os velhos viram `.old` e somem na abertura seguinte) antes de abrir a versão nova. Sem internet nada aparece; com erro nada é trocado. Os dados (`%APPDATA%\EscolaDaEmma`) não são tocados. Na biblioteca de debug, `ESCOLA_UPDATE_MANIFEST_URL`, `ESCOLA_UPDATE_TEST_KEY`, `ESCOLA_UPDATE_INSTALL_DIR` e `ESCOLA_UPDATE_NO_RESTART` apontam para um release de teste; o jogo exportado ignora todas. |
| `scripts/controls_guide.gd`, `scripts/pause_panel.gd`, `scripts/screen_settings.gd` | Guia das teclas no canto de baixo (WASD e setas desenhadas, Esc pausa; some com um painel aberto) e a pausa, com o nome, o título e a roupa dela, o botão dos ajustes dos pais e o de tela cheia. A escolha da tela cheia fica neste computador (`user://tela.cfg`) e vale de novo ao abrir o jogo; a tela continua 1280×720 por dentro e só aumenta, com faixas pretas quando o monitor não é 16:9. |
| `scripts/mission_scene_panel.gd` | Cena da missão (aberta no mural): retratos dos dois lados, texto que aparece aos poucos, escolhas que preenchem a hipótese e "Escrever o relatório" no fim. |
| `scripts/pizzeria_visit.gd` | A pizzaria na casa: a porta da frente (fechada, à espera da carta, aberta), a ida e a volta, a campainha do Diego e a mesa de máquinas. |
| `scripts/pizzeria_room.gd`, `scripts/pizzeria_decor.gd` | A sala: mapa em letras, ladrilhos, forno, balcão e enfeites. |
| `scripts/pizzeria_levels.gd` | As fases (esteira, máquinas na mão, pedido, bilhetes da Emma) e as conversas com o Diego. |
| `scripts/pizza_line.gd` | A lógica da esteira, sem desenho: o que cada máquina faz com a pizza e se o pedido saiu certo. |
| `scripts/machine_table_panel.gd`, `scripts/machine_table_surface.gd`, `scripts/machine_table_papers.gd`, `scripts/machine_table_trail.gd` | A mesa aberta: teclas e botões, o tampo desenhado e animado, o bilhete e o pedido, os passos que a pizza já deu. |
| `scripts/key_hint.gd`, `scripts/thought_balloon.gd` | Teclas desenhadas com o que fazem ao lado; balão de pensamento no lugar da tecla E. |
| `scripts/character_portrait.gd` | Nome, cor e retrato de um personagem: imagem que os pais mandaram, desenho do app para os embutidos ou círculo com a inicial. |
| `scripts/workshop_visit.gd`, `scripts/workshop_decor.gd` | A sala da oficina, à direita da entrada, e a bancada. |
| `scripts/workshop_door.gd`, `scripts/workshop_room_cover.gd` | A porta da oficina, com a regra que destranca (`is_unlocked`), e a parede que esconde a sala enquanto ela está trancada. |
| `scripts/workshop_panel.gd`, `scripts/workshop_session.gd` | A bancada aberta: teclas e botões; o desenho de agora, o que ela montou e o que já resolveu. |
| `scripts/workshop_puzzles.gd`, `scripts/workshop_training.gd`, `scripts/workshop_explainer.gd`, `scripts/block_build.gd` | Os desenhos guiados, os sorteados do treino, as explicações de cada erro e a lógica das pilhas e das vistas, sem desenho. |
| `scripts/workshop_table.gd`, `scripts/workshop_table_art.gd`, `scripts/block_projection.gd` | A mesa da oficina: os blocos em pixel art, a mesa que gira e mostra cada lado, e a pilha debaixo do mouse. |
| `scripts/workshop_drawings.gd`, `scripts/workshop_note.gd`, `scripts/workshop_trays.gd`, `scripts/workshop_number_keys.gd` | Os cartões com o desenho e o dela, o bilhete, as teclas de baixo e os números dos desenhos ou níveis. |
| `scripts/letter_catalog.gd` | Catálogo do Correio no jogo (vem do estado, `data/letters-catalog.json`): perfis de carta, desbloqueios, cores, letras e a limpeza de saudação e assinatura antigas. |
| `fonts/` | As cinco letras das cartas, copiadas do app com as licenças. |
| `scripts/house_check_runner.gd`, `scripts/pizzeria_check_runner.gd` | Teste automático da casa (`-- --house-check`), uma linha `HOUSE CHECK` por etapa. |
| `escola_core.gdextension` | Onde o Godot acha a biblioteca Rust (`target/…`, na raiz do workspace) em Windows e Linux. |
| `scripts/parent_settings_panel.gd` | Ajustes dos pais (pela pausa, sem PIN): nome e endereço deste computador, código de pareamento, computadores pareados ("Esquecer" pede confirmação), sincronizar agora. |
| `scripts/core_check_launcher.gd` | Sempre carregado: F9 abre o painel do núcleo (fora do jogo exportado em release); `-- --core-check` e `-- --house-check` rodam os testes automáticos. |
| `scenes/core_check.tscn`, `scripts/core_check.gd` | Painel do núcleo (banco real do jogo, pareamento, sincronização). |
| `scripts/core_check_runner.gd` | Teste automático do núcleo, uma linha `CORE CHECK` por etapa. |
| `export_presets.cfg` | Exportação para Windows (`build/windows/`) e Linux (`build/linux/`), com o `.pck` embutido no executável. |

Para mudar a planta da casa, edite `HOUSE_MAP` em `scripts/house_layout.gd` (cada letra é um quadrado de 48 px) as posições em `HOUSE_OBJECTS` em `scripts/school_house.gd` e os enfeites em `scripts/house_decor.gd`.

## Núcleo em Rust

A extensão `escola-godot/` (na raiz do repositório) é uma camada fina sobre a crate `escola-core` (banco, regras, ações, sincronização), a mesma que o app dos pais usa. Ela vira uma biblioteca que o Godot carrega pelo arquivo `escola_core.gdextension`.

O GDScript fala com o núcleo pelo nó `EscolaCore`, sempre em JSON (o mesmo formato do app Tauri):

| Método ou sinal | O que faz |
| :--- | :--- |
| `open_store(pasta)` | Abre ou cria `escola.sqlite3` na pasta (aceita `user://`), põe o seed e liga a sincronização. Devolve `""` ou o erro. |
| `school_state_json()` | Missões, relatórios, perguntas, cartas e o resto do estado da escola. |
| `character_packs_json()` | Pacotes de personagem desta máquina (chegam pela sincronização), cada um com `imageDir`, a pasta das imagens. |
| `create_question(texto)` | Grava uma pergunta da aluna. |
| `complete_pizzeria_level(fase)` | Guarda uma fase terminada na pizzaria. Devolve "" ou o erro. |
| `complete_workshop_drawing(desenho)` / `count_workshop_training(nível)` | Guarda um desenho guiado feito na oficina / soma um treino certo. Devolve "" ou o erro. |
| `set_player_look(aparência)` | Guarda no perfil da aluna a aparência escolhida no espelho (`playerLook`). Devolve "" ou o erro. |
| `sync_overview_json()` | Nome do computador, endereço, porta, pares, código de pareamento e última sincronização. |
| `open_pairing()` / `sync_now()` | Abre o pareamento por 3 minutos (devolve o código) / sincroniza agora, sem travar o jogo. |
| sinal `school_data_changed` | A sincronização trouxe dados novos. |
| sinal `core_log(linha)` | Aviso do núcleo (porta ocupada, rede indisponível, falha de sincronização). |

A rede roda em duas threads próprias do tokio; o Godot nunca espera por ela.

### Compilar e abrir no editor

1. Instale o Rust (1.94 ou mais novo).
2. Na raiz do repositório, rode `cargo build -p escola-godot` (para o editor) e `cargo build -p escola-godot --release` (para exportar). A biblioteca sai em `target/`.
3. Abra `godot/project.godot` no Godot 4.3 ou mais novo, jogue com **F5** e aperte **F9** para abrir o painel do núcleo.

A casa e o painel usam o banco do próprio jogo, em `user://` (no Windows, `%APPDATA%\EscolaDaEmma`), separado do banco do app dos pais.

### Testar a sincronização com o app dos pais

O app dos pais e o jogo usam a mesma porta (47310), então precisam estar em **computadores diferentes** na mesma rede.

1. No jogo, aperte **Esc**, toque em **Ajustes dos pais** e em **Mostrar código de pareamento**.
2. No app dos pais, em Manutenção → Sincronização entre computadores, digite o endereço e o código que o jogo mostra (o código vale 3 minutos).
3. Pronto: os dois sincronizam sozinhos a cada 5 minutos, e **Sincronizar agora** (nos dois) não espera. Um carimbo dado no app dos pais aparece no livro da estante; um relatório entregue na mesa aparece na estante do app dos pais.

Os ajustes dos pais não pedem PIN (desde a 0.3.3). Contas antigas podem guardar um PIN, que nenhuma das duas telas pede mais.

### Fase nova na pizzaria

Uma fase é mais uma entrada em `LEVELS` (`scripts/pizzeria_levels.gd`): a esteira (`cells`), as máquinas na mão dela (`hand`), o pedido e os bilhetes. Uma máquina nova precisa do trabalho dela em `pizza_after_machine` (`scripts/pizza_line.gd`), do nome em `MACHINE_NAMES`, do desenho em `PICTURES` (`scripts/machine_table_surface.gd`) e dos estados novos da pizza em `PIZZA_PICTURES`. Os desenhos saem de `tools/gerar-arte-da-pizzaria.py`. Não mude o `id` de uma fase que já saiu.

### Testar a pizzaria sem escrever três relatórios

`EscolaDaEmma.exe -- --teste-pizzaria` (ou `godot --path godot -- --teste-pizzaria`) abre uma escola de teste, com o título "Escola da Emma (teste da pizzaria)", três relatórios prontos e a carta do Diego no correio. Ela fica em `teste-pizzaria`, dentro da pasta de dados do jogo, separada da escola de verdade; apague essa pasta para começar de novo.

### Teste automático

`godot --headless --path godot -- --core-check` abre um banco novo, lê, grava, espera a porta de sincronização, confere que o jogo continua rodando e fecha com código 0 (passou) ou 1. O mesmo vale para o jogo exportado: `EscolaDaEmma.console.exe --headless -- --core-check`.

`-- --house-check` abre a casa com um banco novo (só o seed) e confere que o mural, a estante e o correio mostram as missões, descobertas e cartas do banco, prega uma pergunta pelo campo do mural, entrega pela mesa um relatório completo (com desenho e voz gerados no teste) e vê título, medalhas e estante mudarem e a missão sair do mural, confere que nenhuma carta nasce sozinha (nem no banco novo, nem ao entregar), abre no correio uma carta escrita pelos pais, escreve e envia uma carta pela mesa, confere os ajustes dos pais, assiste à cena de uma missão do seed (escolha, hipótese e mesa já preenchida), e confere as regras de apresentação com um estado de exemplo (livro de categoria criada pelo admin, carta recebida, carta respondida, limpeza de saudação antiga). No fim, passa pela pizzaria: porta fechada, à espera da carta e aberta, pizza sem prensa, com a prensa no lugar errado e no certo, a fase guardada e a conversa com o Diego.

O GitHub Actions (`.github/workflows/godot-windows.yml`) faz isso a cada push que mexe no jogo ou no núcleo: testa o núcleo, confere que o app dos pais ainda compila, exporta o jogo para Windows com o Godot 4.8 oficial, roda os dois testes no editor e no `.exe` e deixa a pasta do jogo em **Artifacts** na página da execução.

### Oficina de montar

A sala fica à direita da entrada, atrás de uma porta trancada: E tenta abrir, a porta balança e ela pensa numa frase curiosa. A regra que destranca é uma função só, `is_unlocked` (`scripts/workshop_door.gd`): por enquanto, abre no teste e para quem já tem progresso na oficina. Na bancada, a menina vê um objeto de frente, de lado (da direita) e de cima e monta igual com cubos numa mesa de 3 x 3, em pilhas de até 3, sem bloco no ar. Setas escolhem o lugar, E põe, Q tira, G gira a mesa, R esvazia (e traz de volta) e Espaço confere; com o mouse, clicar põe e o botão direito tira. A conferência é toda automática: cada lado do que ela montou aparece junto do desenho, com o que falta (+) e o que sobra (−). Vale **qualquer** construção com as mesmas vistas.

- **Desenhos guiados** (1 a 6): cada um traz uma ideia nova. São as entradas de `PUZZLES` (`scripts/workshop_puzzles.gd`): as alturas de uma solução, do fundo para a frente, quais vistas aparecem e os bilhetes. Quem cuida da oficina é `HOST_ID`, no mesmo arquivo (vazio é a mentora).
- **Treino** (tecla T): desenhos sorteados, quantos ela quiser, em cinco níveis (1 a 5; N pula). As regras de cada nível são `LEVELS` (`scripts/workshop_training.gd`); cinco certos num nível levam ao próximo. Cada um nasce de uma solução e não repete os últimos 30.

O progresso fica em `state.workshop` (núcleo, `workshop.rs`), sincroniza e some nos dois jeitos de recomeçar. `EscolaDaEmma.exe -- --teste-oficina` (ou `godot --path godot -- --teste-oficina`) abre direto na bancada, numa escola de teste (`teste-oficina`, dentro da pasta de dados do jogo). Os desenhos da sala saem de `tools/gerar-arte-da-oficina.py`. `scripts/workshop_check_runner.gd` confere a oficina no `--house-check`.
