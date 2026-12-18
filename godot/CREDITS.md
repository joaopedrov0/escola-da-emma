# Créditos da demo Godot

A demo não usa imagens nem sons de terceiros: toda a arte é desenhada por código. A extensão Rust (`escola-godot/`) usa as mesmas crates do app (`CREDITS.md` da raiz) e uma crate nova, a godot-rust.

| Recurso | Origem | Licença |
| :--- | :--- | :--- |
| Motor Godot | [godotengine.org](https://godotengine.org) | MIT |
| godot-rust (crate `godot` 0.5.6 e as crates `godot-*` que ela puxa) | [github.com/godot-rust/gdext](https://github.com/godot-rust/gdext), licença conferida nos metadados do crates.io em 2026-12-18 | MPL-2.0 (copyleft por arquivo: usada sem alterações; se algum arquivo dela for alterado, o arquivo alterado precisa ser publicado na mesma licença) |
| Fonte padrão (Open Sans SemiBold, embutida no Godot) | `thirdparty/fonts/OpenSans_SemiBold.woff2` do código do Godot, conforme `scene/theme/SCsub` e `COPYRIGHT.txt` do repositório godotengine/godot (conferidos em 2026-12-18) | SIL OFL 1.1, © 2020 The Open Sans Project Authors |

A fonte não é copiada para este repositório: ela já vem dentro do executável do Godot.
