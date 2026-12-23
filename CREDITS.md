# Créditos e licenças de terceiros

Tudo o que a Escola da Emma usa e não foi criado no projeto está listado aqui, com autor, origem, licença e o que foi alterado. A política é **priorizar licenças abertas** (CC0, OFL, MIT, Apache). Todo recurso novo de terceiros (áudio, fonte, imagem, biblioteca) deve ser registrado neste arquivo **antes** de entrar em `public/`.

## Efeitos sonoros (`godot/audio/`)

Tocados pelo jogo (o app dos pais não tem som). Gravações em CC0 1.0 (domínio público): [creativecommons.org/publicdomain/zero/1.0](https://creativecommons.org/publicdomain/zero/1.0/). A licença não exige crédito; ele é dado por cortesia. Todos foram convertidos para Ogg Opus mono, com o pico normalizado em -3 dB, e depois para Ogg Vorbis mono (qualidade 5) no marco 8, porque o Godot não toca Opus. Baixados em 2026-11-22. A licença de cada página foi conferida no próprio OpenGameArt.

| Arquivo(s) no projeto | Origem | Autor | Licença | Alterações |
| :--- | :--- | :--- | :--- | :--- |
| `paper-focus.ogg`, `paper-reveal.ogg`, `paper-fold.ogg` | [Various Paper Sound Effects](https://opengameart.org/node/127323), arquivos `paper_sound_-_3`, `_1` e `_2` | Luckius | CC0 | conversão e normalização |
| `paper-rub.ogg` | mesmo pacote, arquivo `paper_sound_-_4` | Luckius | CC0 | trecho de 0,5 s (0,8 s a 1,3 s) com fade nas pontas |
| `ink-1.ogg` a `ink-3.ogg` | [Bubble Sound Effects](https://opengameart.org/content/bubble-sound-effects), arquivos `bubbles-single1` a `3` | BMacZero | CC0 | conversão e normalização |
| `ink-4.ogg`, `ink-5.ogg`, `wax-melt.ogg` | [40 CC0 water / splash / slime SFX](https://opengameart.org/content/40-cc0-water-splash-slime-sfx), arquivos `bubble_02`, `splash_01` (primeiros 0,6 s) e `slime_02` | rubberduck | CC0 | conversão e normalização |
| `book-slide.ogg` | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), arquivo `cloth3` | Kenney | CC0 | conversão e normalização |
| `book-place.ogg`, `book-open.ogg`, `book-close.ogg` | mesmo pacote, arquivos `bookPlace1`, `bookOpen` e `bookClose` | Kenney | CC0 | conversão e normalização |
| `book-flip-1.ogg`, `book-flip-2.ogg` | mesmo pacote, arquivos `bookFlip2` e `bookFlip3` | Kenney | CC0 | conversão e normalização |
| `book-flip-3.ogg`, `book-flip-4.ogg` | [10 Book Page Flips](https://opengameart.org/content/10-book-page-flips), arquivos `book_flip.1` e `book_flip.4` | StarNinjas | CC0 | conversão e normalização |
| `step-1.ogg` a `step-4.ogg` | feitos no próprio projeto por síntese (`tools/gerar-sons-de-passos.py`), sem nenhuma gravação de fora | Escola da Emma | mesma licença do projeto | nenhuma |

## Fontes (`public/vendor/fonts/`)

Obtidas pelo Google Fonts e hospedadas localmente. O texto da licença de cada uma está ao lado dos arquivos.

| Fonte | Direitos autorais | Licença |
| :--- | :--- | :--- |
| Patrick Hand | © 2010–2012 Patrick Wagesreiter | SIL OFL 1.1 (`OFL-patrickhand.txt`) |
| Cinzel | © 2020 The Cinzel Project Authors | SIL OFL 1.1 (`OFL-cinzel.txt`) |
| Kalam | © 2014 Indian Type Foundry | SIL OFL 1.1 (`OFL-kalam.txt`) |
| Caveat | © 2014 The Caveat Project Authors | SIL OFL 1.1 (`OFL-caveat.txt`) |
| Indie Flower | © 2010 The Indie Flower Authors (Kimberly Geswein) | SIL OFL 1.1 (`OFL-indieflower.txt`) |
| Schoolbell | autoria conforme o Google Fonts (o arquivo de licença não cita o autor) | **Apache 2.0** (`LICENSE-schoolbell-Apache-2.0.txt`) |

Foram usados somente os subconjuntos latinos, sem modificar os arquivos de fonte.

## Dependências Rust (`src-tauri/Cargo.toml`)

Dependências diretas e suas licenças (consultadas nos metadados do `cargo`). As versões exatas e as transitivas estão no `Cargo.lock`; para a lista completa, use `cargo tree` ou `cargo metadata`.

| Crate | Licença |
| :--- | :--- |
| base64, chrono, hmac, log, mdns-sd, rcgen, serde, serde_json, sha2, spake2, tokio-rustls, uuid | MIT ou Apache-2.0 |
| tauri, tauri-build, tauri-plugin-dialog, tauri-plugin-log, tauri-plugin-updater | Apache-2.0 ou MIT |
| rusqlite, tokio, zip | MIT |
| minisign-verify (confere a assinatura da atualização do jogo; Frank Denis, [github.com/jedisct1/rust-minisign-verify](https://github.com/jedisct1/rust-minisign-verify), licença conferida nos metadados da crate em 2026-12-23) | MIT |
| if-addrs | MIT ou BSD-3-Clause |
| rustls | Apache-2.0, ISC ou MIT |

## Criado no projeto

- Emblemas, selos de cera, selos postais, carimbos e brasões do Correio: desenhados em SVG neste projeto (`public/js/letters-art.js`).
- Texturas de papel e madeira: geradas por pixels em tempo de execução, sem imagens de terceiros.
- Imagens dos personagens importados: **não fazem parte do repositório nem do instalador** (são importadas pelo admin e guardadas só no computador).
