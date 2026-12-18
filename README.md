# Dirija por Tudo e Pegue Animais 🚙🦉

Jogo Roblox de progressão: saia da garagem com um jipe off-road, dirija o mais longe possível por uma
estrada que atravessa biomas, ganhe dinheiro e melhore o veículo. Cada upgrade aparece no jipe, e no caminho você pega animais
raros (dourados, arco-íris) que rendem moedas na garagem.

- **Design:** [`docs/GDD.md`](docs/GDD.md)
- **Página no Roblox (rascunho):** [`docs/PAGINA_ROBLOX.md`](docs/PAGINA_ROBLOX.md)
- **Referências visuais:** [`docs/referencias-visuais/`](docs/referencias-visuais/README.md)
- **Histórico:** [`docs/CHANGELOG.md`](docs/CHANGELOG.md)
- **Setup do Studio:** [`docs/SETUP_ROBLOX_STUDIO.md`](docs/SETUP_ROBLOX_STUDIO.md)

## Estado

Etapa 1 (fatia vertical na Floresta): garagem com upgrades, evolução visual e personalização; estrada
com obstáculos, moedas e checkpoints; HUD de corrida. Próximo: reformulação visual da Floresta e playtest.

## Como rodar

```bash
rokit install                      # ferramentas (Rojo, luau-analyze, Lune)
rojo serve                         # sincroniza src/ com o Studio (plugin Rojo → Connect)
# ou
rojo build -o DirijaEmTudo.rbxl    # gera o lugar e abre no Studio
```

No Studio, aperte Play. O DataStore só salva progresso com o lugar publicado.

## Estrutura

Código em `src/` (espelha o Studio). Conteúdo é data-driven: biomas, veículos, upgrades e cores ficam
em `src/ReplicatedStorage/Config/`. Detalhes em [`CLAUDE.md`](CLAUDE.md).
