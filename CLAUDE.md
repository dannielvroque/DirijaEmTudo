# Dirija por Tudo e Capture Monstros — Roblox Game

## Projeto
Jogo Roblox de progressão: o jogador sai da **própria base** (6 bases por servidor, em fila, viradas para um
funil que leva à largada) com um **jipe off-road**, dirige por uma estrada que atravessa biomas (Floresta → Deserto
→ Neve → Vulcão → Oceano → Espaço), ganha dinheiro e melhora o veículo pelo botão **Loja**. Cada upgrade aparece
no jipe estacionado na base (5 estágios de evolução). No caminho, desce e **captura monstros** originais com o
Lançador de Bolhas (raridade + variante + tamanho, sorte que cresce com a distância), que rendem dinheiro por
segundo no cercadinho da base, também com o jogo fechado (até 2 h a 25%). Por dentro os dados dos monstros ainda
se chamam `animals` (saves). A garagem saiu em 2026-12-18. Nunca vender sorte com Robux.

**Fonte da verdade do design:** `docs/GDD.md` (decisões com data) e `docs/referencias-visuais/README.md`
(imagem 01 = identidade das telas, 10 = upgrades/evolução, 11 = reformulação visual).
Tudo que o dono manda sobre o jogo deve ser registrado nesses docs.

**Escopo atual:** etapa 1 (Floresta, bases, Loja, bichos). Deserto/Neve só depois do playtest.

## Stack
- **Engine**: Roblox Studio
- **Linguagem**: Luau (Roblox Lua)
- **Sync**: Rojo 7.7.1 (filesystem ↔ Studio)
- **Lint**: luau-analyze (o instalado pelo rokit é o runtime `luau`: compila e roda; serve para checar sintaxe)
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
│   │   ├── BasesConfig.luau        (6 bases, funil, cercadinho, limite de monstros expostos, renda offline)
│   │   ├── TripConfig.luau         (galões de combustível e bandeiras de recorde)
│   │   ├── JeepLookConfig.luau     (visual do jipe por nível de cada upgrade)
│   │   ├── ShopConfig.luau / EventsConfig.luau
│   │   ├── AnimalsConfig.luau      (monstros, ids internos "animals": receitas de malha, raridade, variante, tamanho, sorte, renda, Lançador)
│   └── Shared/                → Módulos compartilhados
│       ├── Remotes.luau            (todos os remotes)
│       ├── VehicleStats.luau       (stats, custos, estágio)
│       ├── CarFactory.luau         (desenha o veículo com os upgrades)
│       ├── TrackLayout.luau        (plano da pista com semente fixa)
│       ├── AnimalMotion.luau       (movimento dos monstros em trechos, igual no servidor e no cliente)
│       ├── AnimalModel.luau        (desenho do monstro: estrada, captura e cercado; rosnado, respiração, pose)
│       ├── AnimalMesh.luau         (monta as malhas dos monstros por receita com EditableMesh, uma vez por sessão)
│       ├── TerrainShape.luau       (altura do chão: estrada, campo, paredões, pátio das bases)
│       └── Utils.luau              (FormatMoney "$1.250", FormatIncome "+$1,2/s")
├── ServerScriptService/
│   ├── GameInit.server.luau   (bootstrap, único Script)
│   ├── DataManager.luau       (DataStore, chave User_<UserId>; dinheiro no campo coins, álbum de monstros, recorde)
│   ├── AnimalManager.luau     (monstros: sorteio, fuga, bolhas, captura, renda por segundo e offline; só servidor)
│   ├── BaseManager.luau       (base de cada jogador: jipe na vaga, placa nome+$/s, monstros expostos)
│   ├── RecordBoard.luau       (bandeiras de recorde do servidor: a sua e as dos outros jogadores)
│   ├── GarageManager.luau     (Loja do jipe: upgrades, compra, cor)
│   ├── RunManager.luau        (corrida: sai da vaga da base, física, galões, checkpoints, a pé/coleira, volta à base)
│   └── WorldBuilder.luau      (iluminação, funil e lotes das bases, estrada, cenário, obstáculos)
├── StarterPlayer/StarterPlayerScripts/
│   ├── BaseUI.client.luau     (LocalScript que liga o cliente: HUD da base, Loja, DIRIGIR, placa de ranking, renda offline)
│   ├── BaseView.luau          (monstros dos cercadinhos e etiquetas $/s, prompt "Dirigir" no jipe)
│   ├── ShopCamera.luau        (câmera da Loja no jipe estacionado, comemoração da compra)
│   ├── RunUI.luau             (HUD, dinheiro e renda +$/s, resultado)
│   ├── CarCamera.luau         (câmera da corrida: Atrás / Interna, tecla V)
│   ├── UIStyle.luau           (estilo visual da interface, nota verde de dinheiro)
│   ├── MobileDrive.client.luau (pedais e DESCER no celular)
│   ├── HuntUI.luau            (a pé: ATIRAR, MIRA/luneta, VOLTAR AO JIPE, coleira, lançador nas mãos)
│   ├── AnimalView.luau        (desenha monstros e bolhas deste jogador)
│   ├── CaptureScreen.luau     (tela de captura: sorteio com a sorte, monstro girando, renda)
│   ├── FuelCans.luau          (desenha os galões da estrada mais perto)
│   ├── RecordFlags.luau       (bandeiras de recorde e aviso "PASSOU O FULANO!")
│   └── DriveEffects.luau      (efeitos de pista: poeira, lama, respingo)
(Workspace sem arquivos: o mundo e as bases são montados pelo WorldBuilder ao iniciar.)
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
- **Bases (quantidade, tamanho, funil, bichos expostos, renda offline)**: `BasesConfig.luau`
- **Tamanho do servidor**: 5 jogadores = Game Settings > Places > Server Size (Players.MaxPlayers é só leitura
  para scripts); o número de bases vem de `BasesConfig.Count`
