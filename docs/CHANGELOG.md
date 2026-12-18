# Changelog — Dirija em Tudo

Todas as mudanças notáveis do projeto serão documentadas aqui.
Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/).

---

## [0.2.0] - 2026-12-17 — MVP Garagem
Branch: `mvp_garagem`

### Adicionado
- **GameInit.lua** — Script principal do servidor que inicializa todos os módulos, conecta eventos de jogadores (join/leave), processa compras de Game Passes e Dev Products, daily rewards, auto-save a cada 2min, e salva dados ao fechar servidor
- **GarageManager.lua** — Lógica servidor da garagem: valida peças (tem a peça? cabe no grid? peso dentro do limite?), spawna modelos 3D no workspace, gerencia estado do build de cada jogador
- **BuildController.lua** — Controle cliente de montagem: input cross-platform (mouse click, touch, gamepad A/B/RB), ghost preview transparente com snap ao grid, rotação com R/T (PC) ou botão (mobile)
- **GarageUI.lua** — Interface completa da garagem: hotbar de peças com tabs por categoria (Blocos/Rodas/Motores/Tanques/Especiais), painel de stats (velocidade/tração/combustível/peso/durabilidade), botões de ação (Correr/Limpar/Salvar/Loja), controles mobile, hint de atalhos por plataforma
- **PartFactory.lua** — Gerador de peças 3D estilo LEGO a partir das configs: blocos com pinos, rodas cilíndricas com aro, motores com escape e acento de raridade neon, tanques com tampa, especiais com cor baseada no efeito, snap points em todas as faces
- **Remotes.lua** — Definição centralizada de todos os RemoteEvents e RemoteFunctions: garagem (PlacePart, RemovePart, ClearVehicle, SaveVehicle, LoadVehicle), corrida (StartRun, EndRun, RunResults), loja (BuyPart, PurchaseConfirmed), dados (GetPlayerData, DataUpdated), daily (ClaimDailyReward)

### Arquitetura
```
Fluxo de montagem:
Jogador clica peça na hotbar (GarageUI)
  → BuildController.SelectPart() cria ghost preview
  → Jogador clica no grid
  → BuildController.PlacePart() envia para servidor
  → Remotes.PlacePart → GarageManager.PlacePart()
  → Valida (tem peça? grid ok? peso ok?)
  → PartFactory.Create() gera modelo 3D
  → Remotes.VehicleUpdated → atualiza UI de stats
```

---

## [0.1.0] - 2026-12-17 — Fundação
Branch: `main`

### Adicionado
- **README.md** — Visão geral do projeto e instruções de uso
- **docs/GDD.md** — Game Design Document completo: conceito, 13 biomas em 4 fases, sistema de peças com 5 categorias e 5 raridades, monetização (6 Game Passes + 5 Dev Products), arquitetura técnica, controles cross-platform, KPIs alvo
- **docs/PDV_4_Ideias.md** — Ponto de Vista do Produto com as 4 ideias de jogo (Adivinha ou Cai, Fábrica de Brinquedos, Padaria Misteriosa, Dirija em Tudo) com conceito, mecânicas, monetização, viabilidade e riscos de cada uma
- **BiomesConfig.lua** — Config de 6 biomas (Floresta, Deserto, Neve, Vulcão, Mar + template de eventos): terreno com física (friction, gravity, material), geração procedural (segmentLength, slope, obstacles), escalonamento de dificuldade, recompensas por milestone
- **PartsConfig.lua** — Config de 20+ peças em 5 categorias: Estrutura (madeira/metal/titânio/placa), Rodas (básica/off-road/esteira/pneu largo/magnética/hélice/propulsor), Motores (básico/turbo/V4/foguete/nuclear), Combustível (P/M/G/solar), Especiais (para-choque/blindagem/boia/casco/escudo/farol/limpa-neve)
- **ShopConfig.lua** — Config de monetização: 6 Game Passes (2x Speed, 2x Fuel, 2x Coins, VIP, Night Mode, Auto-collect), 5 Dev Products (moedas, reviver, caixa rara), daily rewards com streak de 7 dias, 5 templates de missões diárias
- **EventsConfig.lua** — Sistema de eventos temporários com ativação por data: suporte a bonus_coins, exclusive_biome, exclusive_part, discount, challenge; helper GetActiveEvents()
- **DataManager.lua** — Persistência de dados do jogador via DataStoreService: template de dados (moedas, peças, recordes, biomas, game passes, stats), cache em memória, CRUD (AddCoins, SpendCoins, UpdateRecord, UnlockPart, UnlockBiome), auto-save periódico
- **VehicleBuilder.lua** — Validação de veículos: regras de build (max 20 peças, requer motor/rodas/combustível/estrutura, peso max 50), Add/Remove/Clear/Validate, serialização para save
- **Utils.lua** — Funções auxiliares: FormatNumber (separador milhar), FormatDistance, FormatTime, IsDateBetween, CalculateVehicleStats (peso→velocidade), WeightedRandom, DeepClone

### Decisões de Design
- **Data-driven**: toda configuração de conteúdo (biomas, peças, preços, eventos) em tabelas Lua editáveis sem mudança de código
- **Segurança server-side**: moedas, compras, desbloqueios e validação de builds processados exclusivamente no servidor
- **Sem social**: zero chat/voz/interação entre jogadores — reduz moderação e mantém foco livre
- **Estilo LEGO**: blocos coloridos, peças de encaixe, visual low-poly quadradinho
- **Cross-platform**: UI responsiva para PC (mouse), Mobile (touch), Xbox/PS (gamepad)
