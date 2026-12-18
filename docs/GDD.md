# Dirija em Tudo — Game Design Document

## Visão Geral
**Nome:** Dirija em Tudo
**Plataforma:** Roblox (PC, Mobile, Xbox, PS — cross-platform)
**Gênero:** Vehicle Builder + Endless Runner por biomas
**Público-alvo:** Crianças 7-14 anos
**Estilo visual:** Blocos coloridos estilo LEGO, peças de encaixe, mapas low-poly quadradinhos
**Interação social:** Nenhuma (sem chat, sem voz — jogo de tema livre)
**Monetização:** Game Passes + Developer Products (Robux)

---

## Conceito Central
Monte um veículo peça por peça. Escolha um bioma. Dirija o mais longe possível.
Cada bioma tem física, obstáculos e desafios diferentes.
O mesmo veículo NÃO serve para tudo — adapte com peças específicas.

**Core Loop:**
1. GARAGEM → Montar veículo com peças (blocos, rodas, motores, especiais)
2. BIOMA → Escolher terreno para correr
3. CORRIDA → Ir o mais longe possível, coletando moedas
4. RESULTADO → Ganhar moedas + XP + desbloquear peças/biomas
5. UPGRADE → Comprar peças melhores, adaptar veículo
6. REPETIR

---

## Biomas (13 total, 4 fases)

### Fase 1 — Terra (Inicial)
| Bioma | Desafio | Peças-chave | Desbloqueio |
|---|---|---|---|
| Floresta | Lama, raízes, rios | Rodas off-road, para-choque | Início |
| Deserto | Areia fofa, calor, dunas | Pneus largos, radiador | 1,500 studs Floresta |
| Neve | Gelo, derrapagem, avalanche | Esteiras, correntes, limpa-neve | 1,500 studs Deserto |

### Fase 2 — Extremo
| Bioma | Desafio | Peças-chave | Desbloqueio |
|---|---|---|---|
| Vulcão | Lava, rochas caindo, calor | Blindagem térmica, molas | 2,000 studs Neve |
| Mar | Ondas, correnteza, ilhas | Casco de barco, hélice | 2,000 studs em qualquer Fase 1 |
| Pântano | Lama profunda, vegetação | Esteiras grandes, guincho | 2,500 studs Vulcão |

### Fase 3 — Profundo
| Bioma | Desafio | Peças-chave | Desbloqueio |
|---|---|---|---|
| Fundo do Mar | Pressão, escuridão, correntes | Casco submarino, farol, propulsor | Mestre do Mar |
| Dentro da Lava | Tudo derrete, bolhas | Cápsula térmica, escudo | Mestre do Vulcão |
| Fossa Abisal | Sem luz, monstros | Sonar, armadura, turbo | Complete Fundo+Lava |

### Fase 4 — Espaço
| Bioma | Desafio | Peças-chave | Desbloqueio |
|---|---|---|---|
| Lua | Baixa gravidade, crateras | Propulsor, pneus magnéticos | Complete Fase 3 |
| Marte | Tempestades de areia, frio | Escudo, aquecedor | 3,000 studs Lua |
| Asteroide | Sem gravidade, fragmentos | Jato lateral, gancho | 3,000 studs Marte |
| Buraco Negro | Gravidade invertida, distorção | ??? Secretas | Complete tudo |

---

## Sistema de Peças (Estilo LEGO)

### Categorias
1. **Estrutura** — Blocos, placas, barras (base do veículo)
2. **Rodas** — Normal, off-road, esteiras, ski, magnéticas
3. **Motores** — Básico, turbo, V4, foguete, propulsor
4. **Combustível** — Tanque P/M/G, solar, nuclear
5. **Especial** — Blindagem, boia, casco, escudo, farol, gancho
6. **Frontal** — Para-choque, limpa-neve, broca, lâmina

### Raridades
- **Comum** (cinza) — Grátis ou barato
- **Incomum** (verde) — Moedas
- **Raro** (azul) — Muitas moedas ou missão
- **Épico** (roxo) — Boss ou evento
- **Lendário** (dourado) — Desafio extremo

---

## Monetização (Game Passes e Dev Products)

### Game Passes (compra única)
| Pass | Preço (R$) | Efeito |
|---|---|---|
| 2x Velocidade | 9,90 | Veículo anda 2x mais rápido sempre |
| 2x Combustível | 9,90 | Tanque dura o dobro |
| 2x Moedas | 14,90 | Ganha o dobro de moedas por run |
| VIP | 24,90 | Peças VIP exclusivas + badge |
| Modo Noturno | 4,90 | Biomas com visual noturno |

### Developer Products (compra repetível)
| Produto | Preço (R$) | Efeito |
|---|---|---|
| +500 Moedas | 4,90 | Crédito instantâneo |
| +2000 Moedas | 14,90 | Crédito com bônus |
| Reviver (1x) | 2,90 | Continua de onde parou naquela run |
| Caixa Rara | 9,90 | 1 peça aleatória rara+ |

### Recompensas Gratuitas
- Daily reward (moedas crescentes por sequência)
- Missões diárias (ex: "ande 3,000 studs no deserto")
- Conquistas por bioma (badges)

---

## Arquitetura Técnica

### Princípios
1. **Data-driven** — Biomas, peças e preços em tabelas de config (mudar sem recodificar)
2. **Cross-platform** — UI responsiva, controles touch + teclado + gamepad
3. **Performance** — Streaming de terreno, LOD, cleanup de objetos distantes
4. **Segurança** — Toda lógica de moedas/compras no servidor
5. **Sem chat/voz** — Zero moderação necessária

### Estrutura Roblox Studio
```
game
├── ServerScriptService/
│   ├── GameManager.lua        -- Loop principal do jogo
│   ├── DataManager.lua        -- Salvar/carregar dados do jogador
│   ├── ShopManager.lua        -- Compras e monetização
│   └── BiomeManager.lua       -- Gerar terreno dos biomas
├── ReplicatedStorage/
│   ├── Config/
│   │   ├── BiomesConfig.lua   -- Tabela de todos os biomas
│   │   ├── PartsConfig.lua    -- Tabela de todas as peças
│   │   ├── ShopConfig.lua     -- Preços e game passes
│   │   └── EventsConfig.lua   -- Eventos temporários
│   ├── Shared/
│   │   ├── VehicleBuilder.lua -- Lógica de montagem
│   │   └── Utils.lua          -- Funções auxiliares
│   └── Remotes/               -- RemoteEvents/Functions
├── StarterGui/
│   ├── MainMenu.lua           -- Tela inicial
│   ├── GarageUI.lua           -- Interface da garagem
│   ├── BiomeSelectUI.lua      -- Seleção de bioma
│   ├── HUD.lua                -- HUD durante corrida
│   └── ShopUI.lua             -- Loja
├── StarterPlayerScripts/
│   ├── VehicleController.lua  -- Controle do veículo
│   └── CameraController.lua   -- Câmera follow
└── Workspace/
    ├── Garage/                -- Área de montagem
    └── Biomes/                -- Templates de bioma
```

### Sistema de Eventos (Ponto 7)
Eventos temporários são controlados por `EventsConfig.lua`:
- Ativar/desativar evento mudando UMA linha na config
- Eventos podem: dobrar moedas, adicionar bioma temporário, peça exclusiva
- Suporte a datas (Natal, Páscoa, Férias)
- Sem mudança de código — só config

---

## Controles Cross-Platform

| Ação | PC | Mobile | Xbox/PS |
|---|---|---|---|
| Acelerar | W | Botão direita | RT |
| Frear/Ré | S | Botão esquerda | LT |
| Virar | A/D | Tilt ou botões | Analógico |
| Turbo | Shift | Botão turbo | A/X |
| Câmera | Mouse | Touch drag | Analógico dir |

---

## KPIs Alvo
- D1 Retention: >40%
- D7 Retention: >20%
- Session Length: 15-25 min
- ARPDAU: R$0.05-0.15
- Like Ratio: >85%
