# Créditos da demo Godot

O jogo usa a fonte Andika na interface, os efeitos sonoros CC0 do projeto (listados no `CREDITS.md` da raiz, em `audio/`) e dois pacotes de pixel art da Kenney. A extensão Rust (`escola-godot/`) usa as mesmas crates do app (`CREDITS.md` da raiz), a godot-rust e a minisign-verify (que o app já usava pelo atualizador; MIT, no `CREDITS.md` da raiz).

| Recurso | Origem | Licença |
| :--- | :--- | :--- |
| Motor Godot | [godotengine.org](https://godotengine.org) | MIT |
| godot-rust (crate `godot` 0.5.6 e as crates `godot-*` que ela puxa) | [github.com/godot-rust/gdext](https://github.com/godot-rust/gdext), licença conferida nos metadados do crates.io em 2026-12-18 | MPL-2.0 (copyleft por arquivo: usada sem alterações; se algum arquivo dela for alterado, o arquivo alterado precisa ser publicado na mesma licença) |
| Roguelike Indoor pack (`art/kenney/roguelike-indoors.png`) | Kenney Vleugels, [kenney.nl](https://www.kenney.nl), folha `roguelikeIndoor_transparent.png` do zip enviado pelo dono do projeto em 2026-12-21, sem alteração | CC0 1.0 (`art/kenney/License-roguelike-indoors.txt`); o crédito não é exigido e é dado por cortesia |
| Roguelike Characters pack 2.0 (`art/kenney/roguelike-characters.png`) | Kenney, [kenney.nl](https://www.kenney.nl), folha `roguelikeChar_transparent.png` do zip enviado pelo dono do projeto em 2026-12-21, sem alteração | CC0 1.0 (`art/kenney/License-roguelike-characters.txt`); o crédito não é exigido e é dado por cortesia |
| Retrato do Diego (`art/personagens/diego/neutro.png`, igual a `public/img/personagens/diego.png`) | Imagem enviada pelo dono do projeto em 2026-12-24, publicada aqui com a autorização dele; só os metadados foram tirados | Do dono do projeto |
| Andika Regular (fonte da interface, `fonts/Andika-Regular.woff2`) | SIL International, [software.sil.org/andika](https://software.sil.org/andika), versão 6.200, tirada sem alteração do pacote `fonts-sil-andika` 6.200-1 do Ubuntu em 2026-12-20 (licença conferida no arquivo de copyright do pacote) | SIL OFL 1.1, © 2004-2023 SIL International, nomes reservados "Andika" e "SIL" (`fonts/OFL-andika.txt`) |
| Patrick Hand, Kalam, Indie Flower, Caveat (letras das cartas) e Cinzel (nome no papel timbrado), em `fonts/` | Cópias de `public/vendor/fonts/` do app (subconjunto latino do Google Fonts), conferidas no `CREDITS.md` da raiz | SIL OFL 1.1 (`fonts/OFL-*.txt`) |
| Schoolbell (letra das cartas, `fonts/`) | Cópia de `public/vendor/fonts/` do app | Apache 2.0 (`fonts/LICENSE-schoolbell-Apache-2.0.txt`) |

As letras das cartas são os mesmos arquivos do app, sem alteração, com as licenças ao lado.

As texturas de papel das cartas (`art/papel/*.jpg`) são feitas no próprio projeto por `tools/gerar-texturas-de-papel.py`, com a mesma receita do app dos pais, sem nenhuma imagem de fora.

Os desenhos da pizzaria (`art/pizzaria/*.png`) são feitos no próprio projeto por `tools/gerar-arte-da-pizzaria.py`, sem nenhuma imagem de fora. A pia, a prateleira, o balcão, as mesinhas e as plantas da sala vêm da folha da Kenney.

Os desenhos da oficina (`art/oficina/*.png`) são feitos no próprio projeto por `tools/gerar-arte-da-oficina.py`, sem nenhuma imagem de fora.
