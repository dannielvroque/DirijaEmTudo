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

## Arquitetura

### Convenção de arquivos
- `.server.luau` — Script (roda no servidor automaticamente)
- `.client.luau` — LocalScript (roda no cliente automaticamente)
- `.luau` — ModuleScript (importado via require)

### Estrutura Rojo → Studio
```
src/server/   → ServerScriptService/DirijaEmTudo/
src/client/   → StarterPlayer/StarterPlayerScripts/DirijaEmTudo/
src/shared/   → ReplicatedStorage/DirijaEmTudo/
src/config/   → ReplicatedStorage/Config/
```

### Módulos principais
- `server/GameInit.server.luau` — Bootstrap (único Script, inicializa tudo)
- `server/DataManager.luau` — Persistência de dados (DataStoreService)
- `server/GarageManager.luau` — Lógica da garagem (validação, spawn 3D)
- `client/BuildController.luau` — Input de montagem (mouse/touch/gamepad)
- `client/GarageUI.client.luau` — Interface da garagem
- `shared/PartFactory.luau` — Gera peças 3D estilo LEGO
- `shared/Remotes.luau` — RemoteEvents/Functions centralizados
- `shared/VehicleBuilder.luau` — Montagem e validação de veículos
- `shared/Utils.luau` — Funções auxiliares
- `config/*.luau` — Configs data-driven (biomas, peças, loja, eventos)

## Regras de desenvolvimento
1. **Luau** — usar tipagem quando possível, sem `local x = y ?? z`
2. **Segurança** — moedas/compras/desbloqueios SOMENTE no servidor
3. **Performance** — StreamingEnabled, destruir objetos distantes, evitar criar muitas Parts por frame
4. **Cross-platform** — UI deve funcionar em PC, Mobile, Xbox e PS
5. **Sem social** — zero chat, zero voz, zero interação entre jogadores
6. **Data-driven** — conteúdo novo = entrada nova na config, sem mudar código
7. **Visual** — blocos coloridos tipo LEGO, low-poly, formas simples

## Workflow com Rojo
```bash
# Instalar ferramentas
rokit install

# Sincronizar filesystem → Studio (live)
rojo serve

# Ou build para .rbxl
rojo build -o DirijaEmTudo.rbxl
```

## Como adicionar conteúdo
- **Novo bioma**: adicionar entrada em `src/config/BiomesConfig.luau`
- **Nova peça**: adicionar entrada em `src/config/PartsConfig.luau`
- **Novo evento**: adicionar entrada em `src/config/EventsConfig.luau`
- **Ajustar preços**: mudar valores em `src/config/ShopConfig.luau`
