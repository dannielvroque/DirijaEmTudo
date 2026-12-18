# Dirija em Tudo 🚗🌋🌊🚀

Jogo Roblox onde você monta um veículo peça por peça e tenta ir o mais longe possível em biomas cada vez mais absurdos — da floresta ao buraco negro.

## Estrutura do Projeto

```
DirijaEmTudo/
├── docs/
│   ├── GDD.md              ← Game Design Document completo
│   └── PDV_4_Ideias.md     ← Visão das 4 ideias de jogo
├── src/
│   ├── config/              ← CONFIGS (mudar sem recodificar)
│   │   ├── BiomesConfig.lua   ← Biomas, terrenos, obstáculos
│   │   ├── PartsConfig.lua    ← Peças, stats, preços
│   │   ├── ShopConfig.lua     ← Game Passes, produtos, missões
│   │   └── EventsConfig.lua   ← Eventos temporários por data
│   ├── server/              ← Scripts do SERVIDOR (segurança)
│   │   └── DataManager.lua    ← Salvar/carregar dados jogador
│   ├── client/              ← Scripts do CLIENTE (UI, controles)
│   └── shared/              ← Módulos COMPARTILHADOS
│       ├── VehicleBuilder.lua ← Montagem e validação de veículos
│       └── Utils.lua          ← Funções auxiliares
├── assets/                  ← Assets organizados por tipo
│   ├── ui/
│   ├── sounds/
│   └── textures/
├── skills/                  ← Skills do Claude para dev
└── tools/                   ← Scripts auxiliares
```

## Como Usar

### 1. Abrir no Roblox Studio
1. Abra o Roblox Studio e crie um novo Baseplate
2. Copie os scripts de `src/` para os locais corretos no Explorer:
   - `config/` → ReplicatedStorage/Config/
   - `server/` → ServerScriptService/
   - `shared/` → ReplicatedStorage/Shared/
   - `client/` → StarterPlayerScripts/

### 2. Alterar Configurações (sem código!)
- **Novo bioma**: Adicione entrada em `BiomesConfig.lua`
- **Nova peça**: Adicione entrada em `PartsConfig.lua`
- **Novo evento**: Adicione entrada em `EventsConfig.lua`
- **Ajustar preços**: Mude valores em `ShopConfig.lua`

### 3. Publicar
1. Configure Game Passes no Roblox Creator Dashboard
2. Substitua os IDs `0` em ShopConfig pelos IDs reais
3. Publique o jogo

## Princípios
- **Data-driven**: Tudo configurável via tabelas Lua
- **Performance**: Streaming, LOD, cleanup automático
- **Segurança**: Moedas e compras processadas no servidor
- **Cross-platform**: PC, Mobile, Xbox, PS
- **Sem chat/voz**: Zero moderação necessária
