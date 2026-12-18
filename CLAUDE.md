# Dirija por Tudo e Pegue Animais — Roblox Game

## Projeto
Jogo Roblox de progressão: o jogador sai da **garagem** com um **jipe off-road**, dirige por uma **estrada reta**
que atravessa biomas (Floresta → Deserto → Neve → Vulcão → Oceano → Espaço), ganha dinheiro e melhora o veículo.
Cada upgrade aparece no jipe (5 estágios de evolução). No caminho, **pega animais** (raridade + variante,
sorte que cresce com a distância) que rendem moedas no cercado da garagem. Nunca vender sorte com Robux.

**Fonte da verdade do design:** `docs/GDD.md` (decisões com data) e `docs/referencias-visuais/README.md`
(imagem 01 = identidade das telas, 10 = upgrades/evolução, 11 = reformulação visual).
Tudo que o dono manda sobre o jogo deve ser registrado nesses docs.

**Escopo atual:** etapa 1 (Floresta, garagem, customização). Deserto/Neve só depois do playtest.

## Stack
- **Engine**: Roblox Studio
- **Linguagem**: Luau (Roblox Lua)
- **Sync**: Rojo 7.7.1 (filesystem ↔ Studio)
- **Lint**: luau-analyze
- **Runner**: Lune 0.11.1
- **Toolchain**: Rokit
- **MCP**: .mcp.json na raiz (Roblox Studio MCP server)

## Arquitetura

### Convenção de arquivos
- `.server.luau` — Script (roda no servidor automaticamente)
- `.client.luau` — LocalScript (roda no cliente automaticamente)
- `.luau` — ModuleScript (importado via require)

### Estrutura (espelha o Studio)
```
src/
├── ReplicatedStorage/
│   ├── Config/                → Configs data-driven
│   │   ├── VehiclesConfig.luau     (veículos e stats base)
│   │   ├── UpgradesConfig.luau     (8 upgrades, estágios, turbo)
│   │   ├── CustomizationConfig.luau (cores)
│   │   ├── BiomesConfig.luau       (biomas, pista, obstáculos, cenário)
│   │   ├── GarageConfig.luau       (exibição na garagem, refs da UI)
│   │   ├── ShopConfig.luau / EventsConfig.luau
│   │   ├── AnimalsConfig.luau      (bichos, raridade, variante, tamanho, sorte, renda, Lançador de Bolhas)
│   └── Shared/                → Módulos compartilhados
│       ├── Remotes.luau            (todos os remotes)
│       ├── VehicleStats.luau       (stats, custos, estágio)
│       ├── CarFactory.luau         (desenha o veículo com os upgrades)
│       ├── TrackLayout.luau        (plano da pista com semente fixa)
│       ├── AnimalMotion.luau       (movimento dos bichos em trechos, igual no servidor e no cliente)
│       └── Utils.luau              (FormatMoney "$1.250", FormatIncome "+$1,2/s")
├── ServerScriptService/
│   ├── GameInit.server.luau   (bootstrap, único Script)
│   ├── DataManager.luau       (DataStore, chave User_<UserId>; dinheiro no campo coins, álbum de bichos)
│   ├── AnimalManager.luau     (bichos: sorteio, fuga, bolhas, captura e renda por segundo; só servidor)
│   ├── GarageManager.luau     (upgrades, compra, cor)
│   ├── RunManager.luau        (corrida: física, checkpoints, a pé/coleira, resultado)
│   └── WorldBuilder.luau      (iluminação, garagem, estrada, cenário, obstáculos)
├── StarterPlayer/StarterPlayerScripts/
│   ├── GarageUI.client.luau   (LocalScript que liga o cliente)
│   ├── GarageView.luau        (carro em exibição e câmera da garagem)
│   ├── RunUI.luau             (HUD, dinheiro e renda +$/s, resultado)
│   ├── CarCamera.luau         (câmera da corrida: Atrás / Interna, tecla V)
│   ├── UIStyle.luau           (estilo visual da interface, nota verde de dinheiro)
│   ├── MobileDrive.client.luau (pedais e DESCER no celular)
│   ├── HuntUI.luau            (a pé: ATIRAR, MIRA/luneta, VOLTAR AO JIPE, coleira, lançador nas mãos)
│   ├── AnimalView.luau        (desenha bichos e bolhas deste jogador)
│   └── CaptureScreen.luau     (tela de captura: sorteio com a sorte, bicho girando, renda)
└── Workspace/                 (chão da garagem, spawn, baseplate)
```

## Regras de desenvolvimento
1. **Luau** — usar tipagem quando possível
2. **Segurança** — moedas/compras/desbloqueios SOMENTE no servidor
3. **Performance** — poucos modelos bem feitos e reutilizáveis; StreamingEnabled
4. **Cross-platform** — UI deve funcionar em PC, celular, tablet e console
5. **Sem interação direta** — zero chat, zero voz, sem troca/roubo/disputa direta; carros não colidem. Exibição passiva permitida: bases dos outros jogadores lado a lado e ranking de renda do servidor (dono, 2026-12-18)
6. **Data-driven** — conteúdo novo = entrada nova na config, sem mudar código
7. **Visual** — Roblox low-poly/blocado, cores vivas; só peças, terreno e assets do Roblox

## Workflow com Rojo
```bash
rokit install        # instalar ferramentas
rojo serve           # sync live filesystem ↔ Studio (clicar Connect no plugin)
rojo build -o DirijaEmTudo.rbxl   # build para arquivo
```
Se o plugin não conectar (ou o Rojo cair), dá para gerar com `rojo build` e reabrir o lugar no Studio
pelo MCP (`close_place` / `open_place`), sem clicar em Connect.

## Como adicionar conteúdo
- **Novo bioma na estrada**: entrada em `BiomesConfig.Biomes` + linha em `BiomesConfig.Track`
- **Novo veículo**: entrada em `VehiclesConfig.Vehicles` (o desenho vem do `bodyStyle` no `CarFactory`)
- **Novo upgrade / ajustar preços e força**: `UpgradesConfig.luau`
- **Nova cor**: `CustomizationConfig.luau`
- **Novo evento**: `EventsConfig.luau`
- **Novo bicho / chances / renda / tamanho**: `AnimalsConfig.luau` (nunca vender sorte com Robux)
