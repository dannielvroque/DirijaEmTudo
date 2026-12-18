# Dirija em Tudo — Roblox Game

## Projeto
Jogo Roblox: montar veículos peça por peça e dirigir o mais longe possível em biomas diferentes (Floresta → Deserto → Neve → Vulcão → Mar → Fundo do mar → Lava → Lua → Marte → Asteroide → Buraco Negro).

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

### Estrutura (espelha o Studio, padrão PasseieComSeuCao)
```
src/
├── ReplicatedStorage/
│   ├── Config/           → Configs data-driven
│   │   ├── BiomesConfig.luau
│   │   ├── PartsConfig.luau
│   │   ├── ShopConfig.luau
│   │   └── EventsConfig.luau
│   └── Shared/           → Módulos compartilhados
│       ├── Remotes.luau
│       ├── PartFactory.luau
│       ├── VehicleBuilder.luau
│       └── Utils.luau
├── ServerScriptService/  → Scripts do servidor
│   ├── GameInit.server.luau  (bootstrap)
│   ├── DataManager.luau
│   └── GarageManager.luau
└── StarterPlayer/
    └── StarterPlayerScripts/  → Scripts do cliente
        ├── BuildController.luau
        └── GarageUI.client.luau
```

### Módulos principais
- `GameInit.server.luau` — Bootstrap (único Script, inicializa tudo)
- `DataManager.luau` — Persistência de dados (DataStoreService)
- `GarageManager.luau` — Lógica da garagem (validação, spawn 3D)
- `BuildController.luau` — Input de montagem (mouse/touch/gamepad)
- `GarageUI.client.luau` — Interface da garagem
- `PartFactory.luau` — Gera peças 3D estilo LEGO
- `Remotes.luau` — RemoteEvents/Functions centralizados
- `VehicleBuilder.luau` — Montagem e validação de veículos
- `Utils.luau` — Funções auxiliares
- `Config/*.luau` — Configs data-driven (biomas, peças, loja, eventos)

## Regras de desenvolvimento
1. **Luau** — usar tipagem quando possível
2. **Segurança** — moedas/compras/desbloqueios SOMENTE no servidor
3. **Performance** — StreamingEnabled, destruir objetos distantes
4. **Cross-platform** — UI deve funcionar em PC, Mobile, Xbox e PS
5. **Sem social** — zero chat, zero voz, zero interação entre jogadores
6. **Data-driven** — conteúdo novo = entrada nova na config, sem mudar código
7. **Visual** — blocos coloridos tipo LEGO, low-poly, formas simples

## Workflow com Rojo
```bash
rokit install        # instalar ferramentas
rojo serve           # sync live filesystem ↔ Studio
rojo build -o DirijaEmTudo.rbxl   # build para arquivo
```

## Como adicionar conteúdo
- **Novo bioma**: adicionar entrada em `src/ReplicatedStorage/Config/BiomesConfig.luau`
- **Nova peça**: adicionar entrada em `src/ReplicatedStorage/Config/PartsConfig.luau`
- **Novo evento**: adicionar entrada em `src/ReplicatedStorage/Config/EventsConfig.luau`
- **Ajustar preços**: mudar valores em `src/ReplicatedStorage/Config/ShopConfig.luau`
