# Escola da Emma: demo da casa no Godot

Protótipo para testar o lado da aluna como jogo. A Emma anda por uma casa em T, vista de cima (estilo Stardew Valley ou Soul Knight):

- **Entrada** (embaixo): caixa de correio ao lado da porta da frente.
- **Hall** (em frente): o mural de missões na parede do fundo.
- **Biblioteca** (à esquerda): a estante.
- **Sala de Escrita** (à direita): a mesa de escrita.

Esta demo é só Godot: ainda não conversa com o núcleo em Rust nem lê dados reais.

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

Para mudar a planta da casa, edite `HOUSE_MAP` em `scripts/house_layout.gd` (cada letra é um quadrado de 48 px) e as posições em `HOUSE_OBJECTS` em `scripts/school_house.gd`.
