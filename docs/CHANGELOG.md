# Changelog — Dirija por Tudo e Capture Monstros

Todas as mudanças notáveis do projeto serão documentadas aqui.
Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/).

---

## [Não lançado]

### 2026-12-18 — branch `base_jogador`
#### Adicionado
- Captura a pé com o Lançador de Bolhas (descer do jipe, luneta, mira assistida, tela de captura com sorteio)
- 8 monstros ferozes originais da Floresta (malhas por receita, rosnado, respiração, fuga), variantes e tamanhos
- Renda por segundo dos monstros, $ em nota verde, renda com o jogo fechado (25%, até 2 h)
- 6 bases por servidor em fila, funil até a largada, cercadinho, placa nome + $/s, placa de ranking no funil
- Loja na tela (upgrades e cores) com a câmera no jipe estacionado
- Galões de combustível na estrada ("Próximo galão X m") e bandeiras de recorde ("PASSOU O FULANO!")
- Controles do celular: pedais ACELERAR/RÉ, arrastar para virar, DESCER

#### Alterado
- Nome: Dirija por Tudo e Capture Monstros; textos "bicho" → "monstro"
- Sem moedas na estrada; economia reequilibrada (preços 2,3×/3,2× por nível, sorte até 2,5, repetidos 10%)
- Tanque base 30 → 45 s e +15% por nível; serverSize do place 50 → 6
- Vaga do jipe virada para a largada

#### Removido
- Garagem (prédio, elevador, estações, câmera) e ranking na tela
- Manobras, combo e rampas (testados e rejeitados pelo dono)

#### Corrigido
- Jipe afundava ao voltar a sentar (o prompt Entrar sobe o personagem antes)
- Mãos do boneco não seguravam o lançador (alvos do IK)
- Câmera interna abaixo do painel com suspensão alta
- Luneta com HUD por cima e olhando para o chão; aviso de lama a pé
- HUD do celular atrás da barra do Roblox e do entalhe do iPhone


QA da garagem (matriz completa em `docs/QA-garagem.md`, fotos em `docs/referencias-visuais/garagem-qa/`).

### Adicionado (segunda rodada da garagem)
- Todo nível de cada upgrade muda o jipe (`JeepLookConfig`), com versão dourada/cromada no máximo
- Estágios com peça marcante: Exploração (bagageiro com lona), Expedição (para-choque de expedição)
- Suspensão visível: carroceria sobe mais, com longarinas, eixos e molas coloridas por nível
- Pneus crescem 0,10 de raio e 0,10 de largura por nível
- Comemoração na compra: pulinho, brilho, faíscas, som e mensagem com o que mudou
- Layout próprio de celular na garagem; câmera que põe o jipe no espaço livre da tela
- HUD da corrida reposicionada no celular (fora do analógico e do botão de pular)

### Alterado (segunda rodada da garagem)
- Barras do cartão normalizadas pelo máximo possível (enchem com o jipe no máximo)
- Blindagem 8: grades nas janelas no lugar das chapas laterais
- Chat do Roblox desligado (TextChatService sem janela, barra e balões)

### Corrigido
- Rodas do jipe afundadas no elevador da garagem (o pivô do Model é o centro do chassi; a
  `GarageView` agora soma o `groundOffset` que o `CarFactory` devolve)
- Cabelo do motorista atravessando o teto: cabine de 3,0 para 3,7 studs
- Galão do estágio Básico atravessando o estepe: vai para o teto
- Estepe entrando no para-choque traseiro e cobrindo as lanternas com pneus grandes
- Quebra-mato (Blindagem 5) atravessando os faroletes (Iluminação 3)
- Giroflex (Iluminação 5) solto no ar; faixa dourada do estágio Máximo piscando sobre os frisos
- Barra de nível dos upgrades sem os quadradinhos vazios (só aparecia o verde)
- Ordem dos botões do menu, upgrades, cores e estágios podia embaralhar (faltava LayoutOrder)
- Garagem no celular: cartão saindo da tela e faixa de evolução sobre o menu (a tela agora encolhe
  para caber); analógico e botão de pular escondidos na garagem

### Alterado
- Nome do jogo no logo da garagem e no log do servidor: "Dirija por Tudo e Pegue Animais"

---

## [0.3.0] - 2026-12-18 — Road Trip Simulator: etapas 0 e 1 (Floresta)
Branch: `mvp_garagem`

Projeto reorientado pelo GDD "Road Trip Simulator" (ver `docs/GDD.md`). A montagem livre por peças
no grid foi substituída por **veículos + upgrades** e uma **estrada reta por biomas**.

### Adicionado
- Jipe off-road desenhado só com peças do Roblox (`CarFactory`), que evolui em 5 estágios
  (Básico → Exploração → Off-Road → Expedição → Máximo) e mostra cada upgrade no carro
- 8 upgrades: Motor, Pneus, Suspensão, Tanque, Blindagem, Turbo, Guincho, Iluminação (`UpgradesConfig`)
- Personalização de cor (`CustomizationConfig`)
- Estrada da Floresta gerada da config (`TrackLayout` + `WorldBuilder`): terra, cercas, arcos neon,
  placa "Próximos biomas", árvores, cogumelos, pedras; obstáculos (lama, pedras, troncos, rampas, poças)
- Corrida (`RunManager`): direção nas rodas da frente, motor, combustível, suspensão (estabilidade),
  lama que pede pneus, turbo, guincho, dano com blindagem, moedas na estrada, checkpoints,
  anti-teleporte, resultado detalhado, biomas alcançados
- Interface no estilo das referências (`UIStyle`, `GarageUI`, `GarageView`, `RunUI`): garagem com menu,
  cartão do veículo, painel de upgrades, personalização, evolução; HUD de corrida e resultado
- Iluminação ensolarada (Atmosphere, cor, bloom, raios) e garagem com elevador
- Referências visuais em `docs/referencias-visuais/`

### Removido
- Grid de montagem (`VehicleBuilder`, `GarageGrid`, `PartFactory`, `BuildController`, `PartsConfig`, `Loadout`)

### Pendente
- Reformulação visual da Floresta (fases 2 a 7, aguardando aprovação de cada fase)
- Deserto e Neve (etapa 2, depois do playtest)
- Iluminação avançada: `Lighting.Technology`/Future foi descontinuado pelo Roblox; o equivalente atual é
  `LightingStyle = Realistic` + `PrioritizeLightingQuality = true` (configurável pelo Rojo ou por script)
- Persistência real: publicar o lugar para o DataStore funcionar

---

## [0.2.1] - 2026-12-17 — Revisão da garagem
Branch: `mvp_garagem`

### Corrigido
- Servidor não quebra mais quando o lugar não está publicado (DataStore indisponível)
- Dados não são sobrescritos quando o carregamento do DataStore falha
- `unlockedParts` não é mais compartilhado entre jogadores
- Garagem não estava ligada no cliente: agora `GarageUI.client` cria a UI e entra no modo de montagem
- Prévia (ghost) agora usa o mesmo posicionamento do servidor
- `SpawnLocation` estava dentro do chão
- Peças giradas ocupavam células erradas (o bounding box era orientado, não alinhado ao mundo)
- Câmera da garagem era sobrescrita pela câmera padrão do Roblox (agora usa `BindToRenderStep`)

### Adicionado
- Placa translúcida mostrando a área de montagem
- Ocupação por células: peças ocupam o espaço real do modelo, com rotação em 90°
- Validação de conexão: todas as peças precisam estar encaixadas
- Salvar e carregar veículo em 3 slots (com `DataStore`, chave `User_<UserId>`)
- Compra de peça com confirmação em dois cliques
- Stats do veículo vindos do servidor
- `GarageConfig` (regras e área da garagem) e `GarageGrid` (grid compartilhado)

### Pendente
- Input Action System (precisa ativar `Workspace.PlayerScriptsUseInputActionSystem`)
- Ícones e sons do Creator Store
- Corrida, loja completa e recompensa diária com peça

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
