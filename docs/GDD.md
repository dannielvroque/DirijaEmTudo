# Dirija por Tudo e Capture Monstros — Game Design Document

> Documento vivo. Tudo que foi decidido com o dono do projeto fica aqui.
> Referências visuais: [`docs/referencias-visuais/`](referencias-visuais/README.md).
> Última atualização: 2026-12-18.

## Onde estamos (2026-12-18, fim do dia)

Branch de trabalho: **`base_jogador`** (no GitHub). Histórico: `mvp-garagem-mapa-aberto-floresta` → `reconhecimento` → `base_jogador`.

**Pronto:**
- Jipe com 8 upgrades visíveis (5 estágios), física refeita, câmera interna, controles próprios no celular
  (pedais e arrastar para virar).
- Mapa aberto da Floresta (estrada curva, rio, ponte, paredões), **galões de combustível** e **bandeiras de
  recorde** (a sua e as dos outros, "PASSOU O FULANO!").
- **6 bases** em fila viradas para o funil até a largada (servidor de 6, serverSize ajustado), cercadinho com
  os monstros no tamanho sorteado, jipe estacionado virado para a largada, placa nome + $/s, **placa de ranking**
  no funil. Garagem removida; upgrades e cores pelo botão **Loja**.
- **Captura a pé** com o Lançador de Bolhas (duas mãos, luneta, mira assistida no celular) e tela de captura.
- **8 monstros ferozes** da Floresta (Espinhoto, Cogumelo Tóxico, Corujão Sombrio, Rochamusgo, Javacacto,
  Raposa-Lume, Lobo Cristal, Titã da Floresta), com raridade, variante, tamanho, rosnado e fuga.
- Economia: renda por segundo dos monstros (sem moedas na estrada), $ em nota verde, renda offline 25% até 2 h,
  preços reequilibrados (jipe inteiro ~$1,3 milhão).

**Rejeitado pelo dono:** manobras, combo e rampas (o jipe flutuando no ar); ranking na tela.

**Pendente com o dono:**
- Game Settings › Security › **Allow Mesh / Image APIs** (sem isso os monstros aparecem como as bolinhas antigas).
- Publicar o `DirijaEmTudo.rbxl` atualizado (File › Publish to Roblox) e testar no celular de verdade.
- Aprovar os monstros ferozes; decidir se troca o nome na página do Roblox (dá para fazer pelo Open Cloud).

**Próximas fases (ordem recomendada):** equipamentos de captura no jipe (canhão de bolha, lança-rede, laço,
estribos…) → Índice dos monstros → missões e recomeço rápido → loja com Robux (nunca sorte) → Nova Viagem →
próximo bioma com monstros novos. Pequenos: som do tiro e do estouro, galão um pouco mais fácil de pegar.

## Visão geral

| | |
|---|---|
| **Nome** | Dirija por Tudo e Capture Monstros (antes: "Pegue Animais" e "Dirija em Tudo: Road Trip Simulator") |
| **Plataforma** | Roblox (PC, celular, tablet, console) |
| **Engine** | Roblox Studio + Rojo (código em `src/`) |
| **Gênero** | Simulator + progressão + exploração (elementos de tycoon) |
| **Estilo visual** | Roblox 3D, low-poly/blocado, cores vivas, cartunesco |
| **Interação social** | Sem interação direta (sem chat, voz, troca ou roubo); exibição passiva: 6 bases lado a lado e placa de ranking |

O jogador começa com um **jipe** simples numa **garagem** e dirige por uma **estrada reta** que atravessa
biomas cada vez mais difíceis. Cada região tem obstáculos e condições que pedem melhorias específicas.
Quanto mais longe vai, mais dinheiro ganha, mais melhora o veículo e mais biomas descobre.

**O veículo é o protagonista.** Não é só um simulador de direção: é um jogo de progressão e exploração.

## Loop principal

1. **Garagem** (centro do jogo): comprar veículos, instalar melhorias, personalizar, preparar a viagem
2. **Estrada**: dirigir o mais longe possível, desviando de obstáculos e coletando moedas
3. **Resultado**: dinheiro (distância + moedas + checkpoints), recorde, biomas novos
4. **Melhorar** o veículo e voltar para ir mais longe

Regra de ouro: um obstáculo que o jogador **sente** ("atolei!") deve apontar para uma melhoria que resolve
("Pneus nível 2"). A garagem é a resposta para um problema vivido na estrada.

## Biomas e mundos

A estrada é uma linha reta contínua; cada bioma é um trecho, com portal neon e placa "Próximos biomas".
Ordem: **Floresta → Deserto → Neve → Vulcão → Oceano → Espaço** (e mundos futuros: planeta de gelo,
planeta de lava, Lua, cidade futurista, mundo radioativo, mundo de cristal, dimensão espacial).

| Mundo | Características | Exigências |
|---|---|---|
| Floresta (fácil) | Estrada de terra, árvores grandes, pedras, lama, poças, pontes, troncos | Pneus de lama, guincho |
| Deserto (média) | Dunas, areia fofa, cactos, rochas, tempestade de areia, pouca aderência | Pneus de areia, motor, combustível, radiador |
| Neve (média/alta) | Estrada congelada, nevasca, lagos congelados, deslizamentos | Pneus de inverno, suspensão, aquecimento |
| Vulcão (alta) | Estrada perto da lava, rochas vulcânicas, erupções, fendas | Proteção térmica, blindagem |
| Fundo do mar | Recifes, ruínas, cavernas, correntes; oxigênio, pressão, profundidade | Snorkel, veículo anfíbio, submarino |
| Planeta alienígena | Cristais, meteoros, gravidade diferente, estradas futuristas | Propulsor, proteção espacial, nave |

**Escopo por mundos (dono, 2026-12-18):** por enquanto só **o Jipe e os biomas do planeta Terra**. Os outros mundos
ficam para **atualizações futuras do jogo** (conteúdo novo depois do lançamento). Depois, o jogo
evolui por mundos: quem termina a Terra ganha a opção de começar um mundo novo (ex.: **Via Láctea**), do zero, com
um veículo novo (ex.: **nave**). Mesma física, mesmos sistemas (upgrades, coleção, economia); muda o tipo de veículo
e os biomas. **Aprovado pelo dono (2026-12-18):** a passagem de mundo é a **"Nova Viagem"** (o rebirth do jogo), com bônus
permanente para quem recomeça. Enquanto só houver a Terra, a Nova Viagem recomeça a Terra com o bônus. O código já prevê `terrain = "land" / "water" / "space"` nos veículos.

**Upgrades por bioma** (dão motivo para continuar melhorando mesmo depois de trocar de carro):
Floresta: pneus de lama e guincho · Deserto: pneus de areia e radiador reforçado · Neve: pneus de inverno e
aquecimento · Vulcão: proteção térmica · Oceano: snorkel e conversão anfíbia · Espaço: propulsor e proteção espacial.

## Veículos

Progressão: **Carros → Off-road → Veículos especiais → Submarinos → Naves**.
Garagem da referência: Jipe Off-Road, Caminhonete, Buggy, Monster Truck, Veículo Anfíbio, Submarino, Nave Espacial.
Cada veículo tem atributos reais (velocidade, aceleração, resistência, tração, combustível, obstáculos),
não só aparência. Todo veículo tem um tipo de terreno (`land`, `water`, `space`) para biomas futuros exigirem.

**Veículo inicial: Jipe off-road vermelho.** Para-lamas e para-choques pretos, pneus grandes com cravos,
faróis redondos, faroletes quadrados, guincho com ganchos vermelhos, bagageiro com barra de luzes, mala amarela
e galão vermelho, estepe na traseira, lanternas quadradas.

## Upgrades

Cada melhoria **aparece fisicamente no jipe**. Comprou pneus, os pneus mudam; suspensão, o carro sobe;
iluminação, aparecem luzes novas. O jogador olha o carro e sente que evoluiu.

| Upgrade | Níveis | Benefício | Visual no jipe |
|---|---|---|---|
| Motor | 10 | Velocidade e aceleração | Entrada de ar e escapamentos no capô |
| Pneus | 10 | Tração na lama, areia e neve | Pneus maiores, cravos, aro mais nobre |
| Suspensão | 10 | Altura e estabilidade em obstáculos | Carroceria mais alta |
| Tanque | 10 | Autonomia | Galões e tambor no bagageiro |
| Blindagem | 10 | Resistência a impactos | Para-choque reforçado, protetores |
| Turbo | 10 | Arrancada temporária | Turbina; chama no escapamento ao usar |
| Guincho | 5 | Sair da lama, remover obstáculos | Guincho e ganchos no para-choque |
| Iluminação | 5 | Visibilidade à noite e em cavernas | Barra de luzes e faroletes |

Acessórios especiais: **Bagageiro** (capacidade de carga), **Snorkel** (atravessar áreas alagadas).

**Evolução do jipe em 5 estágios** (pelo nível total dos upgrades):
1. **Básico**: pneus comuns, motor fraco, pouca autonomia
2. **Exploração**: bagageiro, pneus melhores, iluminação
3. **Off-Road**: suspensão elevada, guincho, blindagem
4. **Expedição**: pneus gigantes, motor potente, acessórios avançados
5. **Máximo/Extremo**: visual futurista, motor especial, tecnologia avançada

**Personalização:** cores sólidas (vermelho, azul, verde, amarelo, roxo, branco) e pinturas
(camuflado, chamas, listras, montanha, caveira, galáxia).

## Economia

Ganha dinheiro por: distância percorrida, moedas na estrada, checkpoints, descoberta de biomas,
missões, desafios e conquistas. Gasta em: veículos, upgrades, regiões, equipamentos e personalização.
A economia deve sempre empurrar o jogador a tentar ir mais longe. Dinheiro, compras e desbloqueios
são validados **só no servidor**.

## Mapa

- Estrada principal contínua atravessando os biomas, com transição visual entre regiões
- Arcos neon nos checkpoints, portal de largada, placa "Próximos biomas", fim com "Em breve"
- Obstáculos posicionados ao longo do percurso
- Construída por trechos a partir da config (`BiomesConfig.Track`), gerada com semente fixa
  (`TrackLayout`): permite expandir sem montar um mapa gigante de uma vez
- Mundos infinitos só depois de validar a jogabilidade

## Interface (identidade visual: referências 01 e 10)

- Painéis azul-marinho com borda clara, destaque amarelo-dourado no selecionado, botão de ação verde
- Fonte arredondada (FredokaOne) branca com contorno escuro, ícone em cada item, barras de nível em segmentos verdes
- **Menu principal** (coluna à esquerda): Jogar, Garagem, Upgrades, Loja, Pets, Conquistas, Configurações
- **Topo**: moedas e gemas com botão "+", VIP
- **Garagem**: veículo atual, lista de veículos, atributos, melhorias, preços, comprar e equipar
- **Upgrades**: lista com ícone, nível e seta verde; painel com a peça, "Nível 4 → 5", descrição, preço e "Melhorar"
- **Mapa de biomas**: ilhas ligadas por caminho, com cadeado nos bloqueados
- **HUD da corrida**: bioma atual no topo (pílula), distância no canto superior direito, velocímetro em arco
  no canto inferior direito, combustível com ícone e % no canto inferior esquerdo, dinheiro, progresso até o checkpoint

Fora do jogo por causa da regra "sem social": lista de outros jogadores na corrida.

## Multiplayer

Vários jogadores no mesmo servidor, cada um com seu veículo e suas moedas (desenhadas só para ele).
Carros não colidem entre si (grupo de colisão `Cars`). Ranking global por `OrderedDataStore` pode entrar
depois (não exige interação entre jogadores).

## Pesquisa de mercado (2026-12-18)

Pedido do dono: conferir se a ideia combina com o que o Roblox joga e evitar um jogo monótono que acaba rápido.

**Jogos parecidos (o gênero tem público):** Build a Car to Go Far (monta o carro, uma pista longa, moedas por
distância, peças liberadas por distância, motores em caixas com tempo de entrega, recompensa diária), Build
Your Car! (biomas gerados sem fim, quem vai mais longe), A Dusty Trip (viagem de sobrevivência no deserto,
missões em cadeia, uma por vez), Drive a Car (desviar, desbloquear carros, recorde de distância).

**Snipe For Animals (referência do dono):** o que segura o jogador não é só atirar, é **colecionar**:
- 18 biomas, da Fazenda ao Planeta Alienígena, liberados pelo alcance (o equivalente à nossa distância)
- 8 animais por bioma (144 no total), com índice de coleção
- Cada animal vai para o cercado e **rende dinheiro por segundo**, mesmo parado
- Tamanhos (Base → Colossal) e mutações (Prata, Ouro, Rubi, Arco-íris, Gelo) multiplicam a renda;
  a "sorte" da arma aumenta a chance de raros
- Eventos (nevasca com mariposas de gelo → Yeti congela animais) e códigos no Discord

**Padrões do gênero simulator:** coleção (pets/itens) com raridade, renda passiva, rebirth com
multiplicador permanente, recompensa diária com sequência, itens por tempo limitado (semanais), base
visível para os outros, missões em cadeia para ensinar o jogo.

**O que falta no nosso jogo hoje:** a corrida rende moedas, mas não há nada para colecionar, nenhuma renda
passiva e nenhum motivo para voltar a um bioma já vencido. Com a Floresta de 1.500 m e 8 upgrades, o
conteúdo acaba rápido. As ideias que saíram daqui foram aprovadas: ver "Sistemas de retenção".

## Monetização (rentabilidade é objetivo do projeto)

**2026-12-18, decisão do dono:** o jogo precisa dar retorno. O principal produto são **upgrades
exclusivos comprados com Robux**. A primeira ideia (`docs/PDV_4_Ideias.md`) já previa vendas em Robux
(2x moedas, VIP com peças exclusivas, pacotes de moedas); o código antigo disso está em `ShopConfig.luau`
e no `GameInit` (IDs zerados) e será refeito sobre o sistema de upgrades atual.

Outros produtos previstos: veículos exclusivos, pinturas premium, multiplicadores, passe de progressão,
VIP, cosméticos.

Regras:
- Compra com Robux sempre validada no servidor (`MarketplaceService.ProcessReceipt` /
  `UserOwnsGamePassAsync`), registrada no DataStore antes de confirmar o recibo
- **Nunca vender sorte** nem nada que mude chances de sorteio (dono, 2026-12-18); preferir itens comprados
  direto, sem aleatoriedade. Se algum dia houver item pago aleatório, mostrar as chances e checar `PolicyService`
- Item pago tem que ser **visivelmente especial no jipe** (é ele que vende para quem olha)
- Equilíbrio (aprovado pelo dono em 2026-12-18): o exclusivo dá vantagem moderada ou atalho, mas tudo
  continua alcançável jogando de graça; não bloquear biomas só para quem paga
- Ordem (dono, 2026-12-18): 1) garagem 100%; 2) testes de física e direção na Floresta (carro sem bugs);
  3) bichos da estrada e cercado; 4) loja com Robux; 5) Nova Viagem, missões e evento semanal

## Escopo e etapas

| Etapa | Conteúdo | Status |
|---|---|---|
| 0 | Estabilizar: voltar a ter o jogo jogável depois da troca do modelo de garagem | ✅ concluída (2026-12-18) |
| 1 | **Fatia vertical na Floresta**: garagem, jipe com upgrades e evolução visual, estrada com obstáculos, moedas, checkpoints, HUD. **Playtest com o dono** | ✅ aprovada, em andamento |
| 2 | Deserto e Neve com obstáculos próprios e upgrades por bioma | aguardando playtest |
| 3 | 5 veículos com diferenças reais; lista de veículos | |
| 4 | Polimento: efeitos (lama, poeira), sons, UI animada, tutorial | |
| 5 | Economia, missões diárias, conquistas, ranking, monetização | |
| 6 | Expansão: Vulcão, Oceano/submarino, Espaço/naves | |

MVP do GDD (meta das etapas 1 a 3): garagem, veículo básico, estrada funcional, 3 biomas terrestres,
distância, dinheiro, obstáculos, upgrades, 5 veículos, checkpoints e desbloqueio, interface básica, salvamento.

## Arquitetura

| Sistema (GDD) | Módulo |
|---|---|
| PlayerDataService | `ServerScriptService/DataManager` |
| VehicleService + VehicleUpgradeService | `ServerScriptService/GarageManager`, `Config/VehiclesConfig`, `Config/UpgradesConfig`, `Shared/VehicleStats` |
| BiomeService + RoadGenerationService | `Config/BiomesConfig`, `Shared/TrackLayout`, `ServerScriptService/WorldBuilder` |
| ObstacleService | `WorldBuilder` (constrói) + `RunManager` (efeitos: lama) |
| EconomyService + ProgressionService | `RunManager` (recompensas da corrida), `GarageManager` (compras) |
| Visual do veículo | `Shared/CarFactory` (só peças do Roblox, mostra os upgrades) |
| UIController | `StarterPlayerScripts/GarageUI.client`, `RunUI`, `UIStyle` |

Conteúdo novo = entrada nova de config (bioma, veículo, obstáculo, upgrade), sem mudar código.

## Sistemas de retenção (aprovados pelo dono em 2026-12-18)

Vieram da pesquisa de mercado. O dono aprovou **todos**.

### 1. Bichos da estrada (sistema principal de coleção)
Ideia do dono: "tu vai andar com o carro e vai ver que apareceu algum bicho".
- Durante a corrida, **bichos aparecem à beira da estrada** (cerca de 8 por bioma; Floresta: coruja, veado,
  esquilo, raposa, urso...). Passar perto com o jipe **pega** o bicho, que entra no álbum.
- **Raridade** do bicho: Comum, Incomum, Raro, Épico, Lendário.
- **Variante** sorteada à parte: Normal, Dourado, Arco-íris (e outras em eventos), que multiplicam o valor.
- **Multiplicador de sorte que cresce com a distância:** quanto mais longe na corrida, maior a sorte e a
  chance de raridade e variante melhores. Volta ao valor base na corrida seguinte. Isso amarra a coleção
  ao objetivo principal: ir mais longe. Upgrades (ex.: Iluminação) e itens podem somar sorte.
- Cada bicho vai para um **cercado/vitrine na garagem** e **rende moedas por segundo**, mesmo parado.
  Repetidos aumentam o nível/tamanho do bicho em vez de ocupar espaço.
- **Álbum** por bioma com silhuetas dos que faltam; completar um bioma dá recompensa.
- Técnica: o servidor decide se aparece, qual bicho e qual raridade/variante (moedas e prêmios só no
  servidor); o cliente só desenha. Tudo data-driven (novo bicho = entrada de config). Chances sempre
  visíveis no álbum.
- **2026-12-18 (dono, branch `reconhecimento`) — muda a captura:** "O boneco consegue sair do carro, então
  será assim que ele vai pegar os bichos: ele sairá e vai caçar eles, com arma, daí dá um tiro e o bicho é
  capturado, mas pode ser um tiro bem infantil, nada de tiro real." Ou seja: passar perto com o jipe **não**
  pega mais o bicho. O jogador para, desce e captura a pé com uma **arma de brinquedo**, sem bala, sem sangue,
  sem morte e sem visual de arma real. O bicho é capturado e vai para o álbum e o cercado.
  Arma aprovada pelo dono: **Lançador de Bolhas**, com mira assistida no celular.
- **2026-12-18 (dono) — sem moedas na estrada:** "Podemos tirar as moedas, e os bichos capturados rendem
  dinheiro por segundo, isso varia conforme classe e raridade. Deixamos o passeio do carro mais legal e sem
  aquele objetivo de pegar moeda, e só focado na caça aos bichos." A estrada não tem mais moedas para pegar
  (nem na pista nem nos grupos fora dela). **O dinheiro vem dos bichos:** cada bicho capturado rende moedas
  por segundo conforme a espécie (classe), a raridade e a variante. O passeio de jipe é o caminho até os
  bichos. Decisão do coordenador, **aprovada pelo dono**: o checkpoint e a distância continuam dando um
  prêmio pequeno no fim da viagem, para o jogador sem bichos não ficar travado no começo.
- **2026-12-18 (dono) — dinheiro em vez de moedas:** "Vamos trocar moedas por dinheiro mesmo, aquela notinha de
  dinheiro que todos os jogos usam." A moeda do jogo passa a ser **dinheiro**: ícone de nota verde e o
  símbolo **$** nos valores (ex.: $1.250, +$12/s). Os textos "moedas" viram "dinheiro" ou "$". Por dentro, o
  campo salvo continua `coins` (renomear quebraria os saves e não muda nada para o jogador).
- **2026-12-18 (dono) — referência de caça:** o dono mostrou um jogo de caçar animais com arma ("na base tem
  todos os animais ali, então é algo parecido com aquilo ali que eu quero fazer. Daí tem a mira e aí tem o tiro.
  E olha como é que é a tela de captura"). Fotos em `docs/referencias-visuais/caca-referencia/`. O que entra
  no nosso jogo, com visual próprio:
  - **Mira com zoom (luneta)** do Lançador de Bolhas, com botão grande de atirar e a raridade do bicho na mira.
  - **Tela de captura:** sorteio rápido com a sorte atual à vista, depois o bicho girando com nome, raridade,
    variante, **tamanho**, chance ("1 em N") e renda "+$X/s", e o aviso "toque para continuar".
  - **Tamanho do bicho** (ex.: Pequeno, Normal, Grande, Gigante, Colossal) como mais um multiplicador da renda,
    sorteado no servidor, com as chances à vista.
  - **Base/cercado com todos os bichos expostos**, cada um com a renda por segundo em cima.
  - Fica de fora: ver outros jogadores e as rendas deles (regra "sem social"), arma realista e vender sorte.
  - Dono, sobre a base: "Aqui é a base onde fica os cercadinhos com os bichos capturados. Vê que eles não têm
    um tamanho igual, então eles podem ser gigante, pode ser pequeno, e cada um rende dinheiro por segundo."
    Ou seja: na garagem, **cada bicho fica no seu cercadinho**, exposto no tamanho sorteado (um Colossal é
    visivelmente enorme), com placa da renda por segundo. Próxima fase depois da captura.

### 2. Nova Viagem (rebirth)
Ao chegar a um marco, o jogador pode recomeçar os upgrades em troca de um **multiplicador permanente** de
moedas e sorte e de um enfeite exclusivo no jipe.

### 3. Missões
Missões em cadeia (uma por vez) que ensinam o jogo nos primeiros minutos, missões diárias e uma sequência
de dias na recompensa diária.

### 4. Evento semanal
Um bicho, variante ou pintura que só aparece naquela semana (ex.: nevasca na Floresta com bicho de gelo).

### 5. Progressão que dura
Mais distância por bioma e custos que crescem de forma exponencial.

**Regra do dono (2026-12-18): NUNCA vender sorte.** Nada comprado com Robux pode mudar as chances de
raridade ou variante dos bichos; a sorte vem só de jogar (distância, upgrades, rebirth, eventos).
Robux ligado a esses sistemas, sem tocar em sorteio: cercado maior, bicho exclusivo com chance fixa e
visível (comprado direto, não sorteado), 2x moedas, enfeites do cercado.

## Mapa aberto (ideia do dono, feito na Floresta em 2026-12-18)

"Dirija em tudo": tirar as cercas e deixar a área toda andável, com o limite nas montanhas ou num rio.
O jogador continua indo para a frente (a distância conta só o avanço), e as moedas, obstáculos e bichos se
espalham pela área. Proposta do Claude:
- **Corredor aberto**: largura de ~150 a 250 studs, limitado por montanhas íngremes e rio (sem parede invisível)
- **A estrada continua** como caminho rápido e seguro (melhor aderência, trilha de moedas); **fora dela** fica
  mais lento (grama, lama, subidas), mas é onde estão os bichos e as moedas escondidas: risco × recompensa
- Distância = maior avanço na direção da pista (voltar não conta); combustível já limita passear à toa
- Moedas, obstáculos e bichos continuam data-driven (TrackLayout/BiomesConfig) e validados no servidor
- Cuidados: desempenho no celular (mais área visível), subidas que capotam, guincho levando para a estrada

**O que foi feito (2026-12-18):**
- **Estrada com curvas, subidas e descidas**: a linha central é dado (`BiomesConfig.Route`, um ponto a cada
  125 studs, spline Catmull-Rom). Raio mínimo de curva ~140 studs, inclinação máxima ~8° na estrada; a ponte
  fica num trecho reto e plano. `TrackLayout.ToWorld(distância, lateral)` segue a curva e já devolve o chão
  (estrada ou relevo); `Frame`/`FlatFrame` dão o referencial da estrada; `Project(posição)` devolve distância
  e lateral. Moedas, obstáculos, arcos, ponte, placas e cenário usam isso sem caso especial.
- **Corredor aberto** de ~170 a 230 studs de largura (`terrain.corridor`), sem cercas contínuas (só enfeite na
  largada e na ponte, `fenceSegments`), limitado por **paredões** com um pé de rampa curto e parede íngreme
  (`Shared/TerrainShape`, mesma conta no servidor e no cliente). Fora da estrada o campo ondula de leve.
- **Rio** atravessando o vale na ponte, com **vau raso** (lateral 55) como atalho fora da estrada: 1,4 stud de
  água, o jipe passa espirrando sem afundar.
- **Fora da estrada** (`offroad` no BiomesConfig, sorteio próprio): grupos de moedas (93), obstáculos (25:
  pedras, troncos, lama afundada no terreno) e 20 `animalSpots` (perto/longe, ainda sem bichos). Árvores do
  campo com tronco sólido (só o tronco colide). Trilha de moedas e obstáculos da estrada não mudaram.
- **RunManager**: distância = maior avanço pela estrada (`Project`; ré não soma, teleporte não rende metros);
  moedas, lama e queda usam `Project`; moedas não contam num quadro em que o carro "pulou" mais do que anda
  (anti-teleporte); **guincho** procura chão plano, sem água e sem obstáculo perto de onde o carro estava
  (raycast + caixa livre) e só se não achar volta para a estrada. Física do carro não foi mexida.
- **DriveEffects**: efeito de grama no campo (`Grass`/`LeafyGrass` → `grass`); raio sai 3 studs acima da
  roda para achar a água do vau.

## Ideia do dono: acessórios da cabine (2026-12-18)

Com a câmera interna, pequenos itens customizáveis no painel e na cabine que dão vontade de comprar:
conta-giros diferentes, GPS no painel, e outros pequenos (proposta do Claude: bonequinho de mola no painel,
dados de pelúcia no retrovisor, volante esportivo, bancos coloridos, adesivos no painel, aromatizante).
- Aparecem na câmera interna e também por fora (quem olha o jipe no pátio vê)
- Comprados com moedas na aba Personalizar; alguns exclusivos com Robux (só cosmético, sem sorteio,
  nunca vender sorte), dentro do equilíbrio aprovado
- Data-driven (nova peça = entrada de config), poucas peças cada (desempenho)
- O GPS pode ser útil de verdade quando o mapa aberto e os bichos existirem (seta para o bicho mais perto)
- **Quando (dono, 2026-12-18):** fazer depois do mapa aberto e da loja, junto com a loja ou logo em seguida

## Planejado para quando o projeto estiver mais maduro

- **Pátio de garagens ("fazenda") visível para os outros jogadores** — aprovado pelo dono em 2026-12-18.
  Como nos simuladores populares, mostrar a evolução para os outros é um grande motivo para continuar jogando.
  - Um pátio na frente da garagem com uma vaga por jogador do servidor
  - Em cada vaga: o jipe da pessoa com estágio de evolução e pintura, e uma placa com nome, recorde e bioma
    mais distante
  - Exibição passiva: sem chat, voz, troca ou disputa direta
  - Quando entrar, a regra "sem social" passa a ser: "sem chat, voz ou interação direta; exibição passiva
    permitida" (atualizar `CLAUDE.md` junto)
  - Mudança técnica: hoje o carro da garagem é só do cliente; no pátio, os carros passam a ser do servidor
    (visíveis para todos)
  - **2026-12-18 (dono) — vira a base com cercadinhos e entra antes:** "Essa base com cercadinhos pode ser no
    mesmo estilo das fotos que mandei de referência, e precisamos ter mais uns 3 ou mais jogadores juntos, para
    ter aquela competição." Ou seja: servidor com vários jogadores (4 a 6). Cada um tem a **sua base** lado a
    lado com as dos outros: jipe + cercadinhos com os bichos no tamanho sorteado + placa com nome e renda total
    "$/s". Ranking do servidor por renda. Estilo blocado e colorido como nas fotos (visual nosso). Continua sem
    chat, voz, troca, roubo ou disputa direta; carros não colidem. A regra "sem social" passa a valer como
    "sem interação direta; exibição passiva permitida" (CLAUDE.md atualizado).
  - **2026-12-18 (dono) — planta das bases (croqui `docs/referencias-visuais/12-croqui-bases-e-inicio-da-rua.jpg`):**
    "Nada de praça central. [...] 5 quadradinhos com um X dentro, cada quadradinho com X seria um cercadinho. Aí
    teria um pedacinho de rua ali. E a partir daquela linha vermelha seria a nossa largada. Então vai ter o início
    da rua ali que vai para a floresta, que vai para os outros biomas." Ou seja: **5 jogadores por servidor**, 5
    bases em fila lado a lado, todas viradas para um pátio em funil (o "início da rua") que afunila até a
    **largada**; a rua segue para a Floresta e os próximos biomas. Cada jogador sai da própria base, passa pelo
    funil e cruza a largada.
  - **2026-12-18 (dono) — sai a garagem:** "Eu acho que a gente nem precisaria ter uma garagem. Então eu vou ter
    o cercadinho com os bichinhos ali dentro que foram capturados. E o Jeep vai ficar parado na frente do
    cercadinho, ali onde tem aquela rua que vai afunilar. A gente pode remover a garagem, tudo que faz parte da
    garagem. E os itens para fazer upgrade no carro, a gente pode ter um botão na tela, como se fosse um
    botãozinho de lojinha. E ali aparece a opção de carro e fazer upgrade no carro. [...] Aí a gente vai ter bem
    menos código, bem menos coisas para cuidar."
    - Cada base = **cercadinho com os bichos** + **jipe estacionado na frente**, virado para o funil.
    - **Remover a garagem inteira** (prédio, plataforma giratória, estações de upgrade, câmera da garagem e o
      código ligado só a ela).
    - **Botão "Loja" na tela** (como o das referências) abre um painel com o jipe, os upgrades e as cores. A
      evolução visual do jipe continua: aparece no jipe estacionado na base.
    - Decisão minha (coordenador): ao abrir a Loja, a câmera vai para o **jipe real estacionado** (mais leve que
      uma cópia do jipe numa janela) e cada compra aparece nele na hora.
  - **2026-12-18 (dono) — fase das bases aprovada**, com: etiquetas "$X/s" só nos bichos da própria base (as das
    vizinhas embolavam; dos outros fica a placa com a renda total), enfeites no funil (trilha de pedras até a
    largada, flores e bandeirinhas) e, pedido do dono, uma **placa de ranking** física no lado direito do funil
    (o ranking na tela saiu: "Não precisa ranking na tela"). Colossal pode passar por cima da cerca do cercado (fica assim).
  - **2026-12-18 (dono) — 6 jogadores:** "pode ser 6, vamos de 6". Agora são **6 bases** em fila
    (`BasesConfig.Count = 6`) e o place publicado foi ajustado para **serverSize = 6** pelo Open Cloud
    (antes estava em 50).
- **2026-12-18 (dono) — economia fácil demais:** "No começo é bem fácil, no meio e no final muito fácil também,
  então o dinheiro é muito e eu consegui comprar tudo praticamente. Upei o carro todinho no level máximo e ainda
  sobrou muito dinheiro." Diagnóstico (coordenador): o jipe inteiro no máximo custava ~$61 mil e a renda chegava a
  ~$330/s (3 min de renda); a sorte ia até 4 (Dourado em 1 de cada 4 capturas) e repetidos somavam 25%.
  Reequilíbrio:
  - Preços: costGrowth 1,45 → **2,3** (upgrades de 10 níveis) e ~1,75 → **3,2** (5 níveis). Jipe inteiro no
    máximo: ~$61 mil → **~$1,3 milhão**. O começo não muda (primeiro upgrade em 2–3 min).
  - Sorte: teto 4 → **2,5** (chega no fim da Floresta). Renda média por captura no fim: ~$20/s → ~$11/s.
  - Repetidos: 25% → **10%** da renda de cada.
  - Renda com o jogo fechado: 50% → **25%** (até 2 h).
  - Meta: Floresta inteira com o jipe no máximo em ~2–3 h de jogo. Próximos ralos de dinheiro (quando o jipe
    estiver no máximo): Nova Viagem (rebirth), vagas do cercado, upgrades do Lançador e o próximo bioma.
- **2026-12-18 (dono) — referência "Subida de Colina" (Hill Climb Racing, Fingersoft):** "ver se a gente consegue
  pegar algumas ideias dele, principalmente a parte de fazer o jogador ficar jogando." O que segura o jogador lá e
  como entraria aqui. **Dono aprovou 1, 2 e 3** (galões, manobras com combo, bandeiras de recorde). Depois de ver
  pronto, o dono **rejeitou as manobras** ("Não achei legal esse negócio de manobra"): saem manobras, combo, o
  jipe flutuando no ar e as rampas; ficam galões e bandeiras de recorde:
  1. **Galões de combustível na estrada:** a viagem dura o quanto o jogador consegue chegar ao próximo galão
     ("dá ou não dá?"). Dá sentido a dirigir bem, sem voltar às moedas.
  2. **Manobras pagam:** tempo no ar, giro e "aterrissou de pé" dão bônus de dinheiro e sobem um combo com
     multiplicador temporário (rampas e lombadas na pista). Feedback grande na tela.
  3. **Marca de recorde na estrada:** bandeira "SEU RECORDE" no lugar exato; e as bandeiras dos outros jogadores
     do servidor (exibição passiva, sem interação) — "falta pouco para passar o fulano".
  4. **Missões em sequência:** sempre 3 ativas ("ande 800 m", "pegue 2 bichos Raros", "fique 3 s no ar"); ao
     completar, entra outra e paga prêmio.
  5. **Baú por marco de distância** (500 m, 1.000 m...) com prêmio de dinheiro: nunca sorte paga.
  6. **Recomeço rápido:** acabou o combustível → resultado curto → "DE NOVO" em 1 toque.
  7. **Corrida contra o seu fantasma** (o melhor percurso) e **evento semanal** com pista especial.
- **2026-12-18 (dono) — IDEIA: monstros no lugar de animais:** "Ao invés de pegue animais, seria capture os
  monstros, daí os upgrades do carro, além dos que já tem, seriam armas para colocar no carro, estribos e essas
  coisas! Daí ao invés de termos um cercadinho com animais, teríamos um cercadinho com os monstros capturados. Com
  isso, podemos ter uma temática infinita dentro do jogo."
  **Decidido pelo dono (2026-12-18):**
  - Nome do jogo: **Dirija por Tudo e Capture Monstros**.
  - **Agora, já na Floresta:** os 8 animais viram 8 **monstros originais da Floresta** (nada de Pokémon ou de
    outro jogo). Captura continua com o Lançador de Bolhas; raridade, variante, tamanho, renda, cercadinho e bases
    seguem iguais (por dentro os dados continuam `animals`, para não quebrar os saves).
  - **Armas do jipe = equipamentos de captura** de brinquedo (canhão de bolha, lança-rede, laço, raio de prender,
    ímã), que ajudam a capturar da estrada e aparecem no jipe; também estribos e afins. Nunca machucar: só
    capturar. Fase própria depois dos galões/manobras.
  - Cada bioma novo traz seus monstros (Deserto, Neve, Vulcão...): temática infinita por atualização.
  - **2026-12-18 (dono) — dúvida sobre a direção:** "Ah sei lá, não tô gostando da ideia, parece mais do mesmo no
    Roblox." / "Queria inventar algo inovador! Top! Legal demais!" Propostas do coordenador para fugir do
    "captura + base com $/s" comum (aguardando escolha): (A) **Volta pra Base** — o monstro só é seu se você
    voltar com ele no reboque-jaula antes de anoitecer (risco x recompensa, viagem de ida e volta);
    (B) **Jipe Vivo** — monstros instalados no jipe mudam como ele anda (asas planam, garras sobem paredão,
    casco atravessa rio); (C) **Noite na Floresta** — de noite os monstros caçam o jipe e o farol vira arma de
    captura.
  - **Dono aprovou as três ("faz as 3, a, b e c")** — 2026-12-18. Branch `jipe-dos-monstros`. Ordem (coordenador):
    **A primeiro** (é a base do ciclo e cria o relógio do dia), depois **B e C**. Regras que valem para as três:
    - **A — Volta pra Base:** capturar põe o monstro no **reboque-jaula** atrás do jipe (visível, sacudindo); ele
      só vira seu ao **cruzar a largada de volta** para o funil. Capacidade da jaula cresce com o upgrade novo
      **Reboque**. Relógio do dia: a viagem começa de tarde e escurece aos poucos (aviso "VAI ANOITECER").
      Capotar abre a jaula e 1 monstro foge (o mais raro primeiro não: sorteado, para não frustrar). Acabou o
      combustível: o resgate leva de volta à base e metade da jaula foge. Desistir no meio = resgate.
    - **B — Jipe Vivo:** monstros da coleção podem ser **instalados** no jipe (vagas por estágio), cada espécie
      dá uma habilidade e muda o visual do jipe; data-driven por espécie.
    - **C — Noite na Floresta:** com o relógio de A, a noite chega; de noite os monstros ficam bravos, correm atrás
      do jipe e tentam batê-lo/virá-lo; o **farol** do jipe vira arma de captura de noite. Tudo cartunesco, sem
      machucar o personagem.
  - **2026-12-18 (dono):** "Os monstros são meio ruins, não parecem monstros furiosos e tal, capricha mais."
    Direção de arte nova (coordenador, como expert em monstros): criaturas **ferozes** de desenho animado —
    sobrancelha brava em V, olhos brilhando, presas à mostra, chifres/espinhos/garras, silhueta forte de "fera
    chibi" (cabeça grande, corpo atarracado), base escura com um destaque que brilha, pose agressiva e rosnado.
    Sem sangue/gore; originais. O Lendário vira um colosso (Titã da Floresta) — o mais impressionante.

## Decisões registradas

- **2026-12-17**: montagem livre peça por peça no grid foi abandonada (física imprevisível, difícil no celular,
  difícil de balancear).
- **2026-12-18**: adotado o GDD "Road Trip Simulator": veículos + upgrades, estrada reta por biomas.
  Nome: **Dirija em Tudo: Road Trip Simulator**. Etapas 0 e 1 aprovadas; foco só em Floresta, garagem e customização.
- **2026-12-18**: garagem é o ponto central do jogo; a referência 01 é a identidade visual de todas as telas.
- **2026-12-18**: cada upgrade aparece no jipe; 5 estágios de evolução; personalização de cor e pintura;
  upgrades por bioma.
- **2026-12-18**: pedida a **reformulação visual da Floresta** (referência 11), só visual e ambiental: não mexer em
  física, controles, progressão, distância, economia, compras, salvamento nem multiplayer. Em 7 fases (diagnóstico,
  iluminação, terreno, vegetação, ambiente, acabamento dos jipes, otimização), com foto antes/depois do mesmo ponto
  a cada fase e aprovação antes de modificar. Prioridade alta: iluminação, estrada/terreno, vegetação, profundidade;
  média: jipes. Regra: poucos modelos bem feitos e reutilizáveis, não centenas de peças.
- **2026-12-18**: fase 2 (iluminação) concluída: `LightingStyle = Realistic` + `PrioritizeLightingQuality`,
  sol às 14h45, sombra 0,3, bloom contido (0,35), mais contraste nas sombras, cor levemente quente, névoa leve
  no horizonte. Fotos em `referencias-visuais/antes-depois/02-*` e `03-*`.
- **2026-12-18**: o dono aprovou o pátio de garagens visível ("fazenda") para quando o projeto estiver mais
  maduro (ver "Planejado para quando o projeto estiver mais maduro").
- **2026-12-18**: fase 3 (estrada e terreno) concluída, só terreno (nenhuma peça nova; Track continua com 1379
  peças). Estrada em terra marrom com trechos escuros, marcas de pneu (faixas x = ±6), pedrinhas e borda de terra
  misturada com grama; grama em dois tons. A lama deixou de ser um `FillBlock` (calombo acima da pista) e passou a
  ser só repintura + afundamento de 0,5 stud, sem rampa. Colinas e montanhas de terreno até o horizonte
  (x = ±452, até 280 studs depois do fim), com faces de rocha nas encostas íngremes: acabou o vazio azul depois
  das cercas. Varredura por raycast em 5 faixas: a pista nunca passa de y = 2,0 (antes a lama passava) e o maior
  degrau é 0,06 stud. A paleta do chão e as alturas ficam em `BiomesConfig` (`terrain.palette` e `terrain.hills`).
  Fotos em `referencias-visuais/antes-depois/04-*` (comparar `03-ajuste-fino-depois-estrada.jpg` com
  `04-fase3-depois-estrada.jpg`). Próximas fases (3b em diante) aguardam o ok do dono: prioridade agora é a garagem.
- **2026-12-18**: **fase 3 aprovada pelo dono**, com as fases 3b, 4, 5 e 7 liberadas (a 6, jipes, fica com a
  frente da garagem). Ajustes pedidos: a rocha das colinas saía lilás (era o Rock refletindo o céu) e virou
  Limestone em cinza quente; a estrada vista do alto tinha cinza demais (Mud escuro dominando): marcas de pneu
  agora são intermitentes, os trechos escuros cobrem menos e a lama ficou um pouco mais quente. Fotos
  `05-fase3-ajustes-*`. Critérios do dono para as próximas fases: celular de entrada é o alvo (PC é bônus),
  legibilidade da estrada e dos obstáculos em tela pequena vem antes do cenário, e efeitos de pista curtos e
  satisfatórios, nunca uma nuvem que tapa a visão.
- **2026-12-18**: fase 3b (efeitos de pista) concluída. Novo `StarterPlayerScripts/DriveEffects.luau`, ligado
  pelo `RunUI` (Start na largada, Stop no resultado): só no carro do próprio jogador, lê o chão embaixo das rodas
  traseiras por raycast e emite partículas com taxa proporcional à velocidade, rajada curta ao entrar no material,
  e desliga parado, no ar ou fora do material. Tudo por dados: `BiomesConfig.DriveEffects` (lama, terra, respingo,
  poeira, neve) e `terrain.driveEffects` por bioma (Floresta: Mud → lama, Ground → terra, Water → respingo;
  Deserto: Sand → poeira; Neve: Snow/Glacier → neve). Poças: continuam peças de Glass (a solução mais barata),
  agora com `CanQuery` e atributo `DriveEffect = "splash"`, que tem prioridade sobre o material. Texturas do
  próprio Roblox (`SquareParticle.png` para torrões e gotas blocadas, `smoke_main.dds` para poeira). Teto:
  36 a 40 partículas/s por roda, 2 rodas, vida de 0,3 a 0,6 s (no máximo ~80/s e ~40 vivas por vez).
  Fotos `06-fase3b-*`.
- **2026-12-18**: fase 4 (vegetação) concluída. 9 modelos montados uma vez em `ServerStorage/DecorTemplates`
  e clonados (`PivotTo` + `ScaleTo`): carvalho, copa larga com cipós, pinheiro, árvore jovem, gigante de fundo,
  arbusto, samambaia, flores vermelhas e cogumelo (mais pedras de 1 peça). O cenário segue faixas com regra
  (`BiomesConfig.decorZones`): **perto** (x 17–25, fora da cerca) só coisas baixas, para não esconder obstáculos;
  **meio** (x 28–48) grupos de árvores; **fundo** (x 60–150) árvores grandes assentadas nas colinas. O cenário usa
  gerador próprio no `TrackLayout`, então nunca muda obstáculos, moedas nem checkpoints. Agrupado em Models
  (Perto/Meio/Fundo); só as copas das árvores do meio fazem sombra (351 peças). Grama animada do terreno
  (`Terrain.Decoration`) ligada no `default.project.json` (scripts não podem mudá-la): só cobre o material Grass,
  não a estrada; o Roblox reduz/desliga nos gráficos baixos. Peças do cenário: 553 → 1509 (Track 1379 → 2335;
  as cercas da fase 5 compensam). FPS no Studio: 60 (pior quadro 18 ms). Mud da paleta mais quente (86,56,32):
  a estrada perdeu o cinza. Fotos `07-fase4-*`.
- **2026-12-18**: fase 5 (profundidade e ambiente) concluída. **Ponte de madeira** sobre um **rio de terreno**
  (feature `bridge` com `river` no `BiomesConfig`): o canal é cavado só nas colunas do rio, serpenteia longe da
  estrada, nasce num paredão com cachoeira e afina do outro lado. O tabuleiro colide, fica exatamente na altura
  da pista e entra 2 studs na estrada em cada ponta: travessia testada sem degrau (altura do carro 3,58–3,66;
  na estrada, 3,64). Corrimão de corda com parede invisível (o carro não cai no rio) e lampiões Neon, sem luz
  dinâmica. **Cercas**: trilhos de 48 studs e postes a cada 16 (730 → 320 peças), com falha na ponte.
  **Marcos fora da estrada** (`landmarks` no `BiomesConfig`, não afetam obstáculos e moedas): torre de vigia com
  telhado vermelho, barraca, estandarte, placas "FLORESTA" e "PONTE" e dois paredões com cachoeira ao fundo.
  **Bandeiras quadriculadas** cruzadas em cima de todos os arcos (painel com xadrez em SurfaceGui: 2 peças cada).
  Cachoeiras: cortina de água (SmoothPlastic + ForceField animado), espuma e névoa leve (6 partículas/s cada).
  O cenário evita a área do rio e dos marcos. Track: 2335 → 1913 peças (1,39x da original, 1379). Luzes: 9
  (só as da garagem). FPS no Studio: 60 na estrada e na ponte. Fotos `08-fase5-*`.
- **2026-12-18**: fase 7 (otimização e medição) concluída. A fase 6 (acabamento dos jipes) ficou com a frente
  da garagem. Medições no Play (Studio, PC):

  | Item | Antes da reformulação | Depois (fases 3 a 5) |
  |---|---|---|
  | Peças na pasta Track | 1379 | 1913 (1,39x) |
  | Cenário | 553 | 1393 (+ marcos 37, ponte 39) |
  | Cercas | 730 | 320 |
  | Obstáculos | 65 | 65 (sem mudança) |
  | Peças no Workspace | 1477 | 2131 |
  | Luzes dinâmicas | 9 (garagem) | 9 (garagem), nenhuma na pista |
  | Partículas | nenhuma | rodas: até 40/s por roda × 2 + rajada de 20 ao entrar; cachoeiras: 3 × 6/s |
  | FPS (Studio) | 57–60 | 60 na estrada e na ponte; 60 na qualidade gráfica 1 |

  Memória gráfica (cliente, PC): terreno 70 MB (a maior fatia: colinas até o horizonte), peças 2,2 MB,
  partículas 11,9 MB (texturas); CPU de renderização 4,7 ms por quadro, GPU 1,9 ms. Partículas no pior caso
  (lama ou poça perto de uma cachoeira): ~100/s, no limite recomendado para celular. **StreamingEnabled
  continua desligado**: o mundo tem só ~2.100 peças (ganho pequeno) e, com o raio padrão (~1.024 studs), as
  montanhas e o fundo do vale sumiriam no horizonte; a saída do Roblox para isso (SLIM) exige lugar publicado
  com Team Create (só o dono pode fazer). Reavaliar quando a pista crescer com novos biomas: aí ligar com raio
  ajustado e terreno grosso, e marcar paredões/ponte como modelos persistentes ou SLIM.

- **2026-12-18**: o dono mudou o nome do jogo para **Dirija por Tudo e Pegue Animais**, refletindo os
  bichos da estrada como segundo pilar (dirigir + colecionar). Pasta/repositório continuam `DirijaEmTudo`.

- **2026-12-18**: física do jipe refeita na branch `ajuste-carro` a partir do playtest do dono (câmera virada,
  rodas da frente moles, carro solto): assento de frente para a estrada, direção rígida, suspensão com molas,
  rodas com colisor esférico sem quique, lastro baixo e motor sem tranco. Regras na skill `dirija-jipe-fisica`
  (`docs/skills/dirija-jipe-fisica.md`). Medido: 0 capotagens em 3 largadas (antes 4 em 12).

- **2026-12-18**: dono aprovou a 2ª rodada da garagem (todo nível muda o jipe, estágios marcantes, comemoração
  na compra, layout de celular, chat desligado). Decisão: pneu maior **não** deixa o jipe mais rápido; a
  velocidade vem só do Motor (o giro das rodas é compensado pelo raio do pneu).
- **2026-12-18**: **mapa aberto na Floresta** feito (ideia do dono + complemento "a estrada pode fazer curvas,
  subidas, descidas, atravessando o rio, mas foco no desempenho"). Ver a seção "Mapa aberto". Testado no
  Studio: o jipe nível 1 e o jipe no máximo (pneu de raio 2,45) não sobem o paredão (no máximo 8 studs além da
  borda, no pé de rampa); batendo de frente a toda velocidade o jipe pode capotar no pé do paredão e o guincho
  resolve; moedas fora da estrada são coletadas; guincho fora da estrada devolve de pé perto (desviando de
  pedra); distância não sobe dando ré (446 → 446); descida do morro e ponte com o jipe nível 1 sem capotar
  (lateral máx. 3 studs, ponte com 1° de inclinação); vau atravessado com respingo (34/s). Desempenho (Studio,
  PC): peças na Track 1.913 → 1.523; peças no Workspace 2.011 → 1.621; instâncias no cliente 3.872 → 3.163;
  memória gráfica do terreno 69,5 → 69,8 MB (horizonte reduzido de ±452 para ±384 para não crescer); voxels
  4,3 → 3,2 MB; 60 FPS em todas as vistas, também na qualidade gráfica 1; nenhuma luz nova; partículas só no
  carro local (máx. ~80/s). **Grama animada (`Terrain.Decoration`) continua ligada**: na qualidade gráfica 1 a
  GPU gasta o mesmo com ela ligada ou desligada (o Roblox já não desenha a grama em gráficos baixos); no PC em
  qualidade alta custa ~0,2 ms. **StreamingEnabled continua desligado**: testado com raio padrão, stream out
  oportunista e modelos "Improved", reduziu a memória gráfica do terreno de 79 para 48 MB e a Track no cliente
  (na garagem) de 1.523 para 722 peças, moedas e chão embaixo do carro apareceram, mas a câmera do Roblox
  parou de acompanhar o jipe (ficou na largada) — risco grande; reavaliar junto com a câmera nova (CarCamera).
  Fotos `10-mapa-aberto-*` (antes/depois do ponto fixo, vistas do alto, ponte e vau, quadros do vídeo da curva).

- **2026-12-18**: câmera interna pedida pelo dono: "Faz a câmera interna com um ângulo bem grande, que dê para
  ver o retrovisor do carro, mas não coloca efeito no retrovisor, porque a gente não vai ver nada atrás mesmo."
  Feito: na corrida, botão **Câmera** no HUD (no PC ao lado do Desistir; no celular acima do Turbo), tecla **V**
  e **D-pad ↑** no controle alternam **Atrás** (a câmera de sempre, que continua sendo a do começo) e **Interna**
  (olhos do motorista, olhando para a frente do jipe, FOV vertical 95°, abrindo até 110° em telas estreitas
  como tablet 4:3). A escolha vale para as próximas corridas da mesma sessão. Direção acompanha na hora;
  inclinação e balanço da suspensão são suavizados (não enjoa no celular). A cabeça e os acessórios do próprio
  boneco somem só para quem dirige, e o para-brisa fica mais claro por dentro. No jipe: 2 retrovisores
  laterais e 1 interno (só peças, espelho claro, **sem reflexo**), painel com velocímetro de peças (ponteiro
  fixo); 15 peças sem massa, sem colisão e sem sombra, em todos os estágios e na garagem. Fotos em
  `docs/referencias-visuais/camera-interna/`.
- **2026-12-18**: dono testou e **aprovou** a câmera interna, os retrovisores, o painel, os **escapamentos altos
  pela coluna direita do para-brisa** (estilo jipe) e o jogo **só na horizontal** (`StarterGui.ScreenOrientation
  = LandscapeSensor`; não haverá modo em pé). O teste em todos os celulares do simulador foi feito pelo próprio
  dono. Tudo junto com o mapa aberto na branch `mvp-garagem-mapa-aberto-floresta`.

- **2026-12-18**: **captura a pé com o Lançador de Bolhas, renda por segundo e dinheiro ($)** implementados
  (worktree da branch `reconhecimento`; aguarda o reteste e o ok do dono). Fotos em
  `docs/referencias-visuais/bichos-bolhas/`.
  - **Ciclo**: com o jipe quase parado (≤ 4 studs/s) aparece **DESCER** (PC: E ou botão; controle: B; celular:
    o DESCER do `MobileDrive`, verde quando dá para descer). Descer é no cliente: solta do banco, espera soltar e
    só então põe o boneco ao lado da porta (mover o boneco ainda soldado dava tranco no jipe; medido 0,08 stud de
    deslocamento depois da mudança). A pé **o combustível não gasta** e o relógio da viagem para; coleira de
    80 studs (aviso a partir de 65, puxada suave no cliente; o servidor traz de volta além de 105).
    **VOLTAR AO JIPE** (R, Y, botão ou o prompt Entrar) usa sempre o `sitDriver`.
  - **Bichos** (`Config/AnimalsConfig.luau`, data-driven): 8 da Floresta — Coelho e Esquilo (Comum), Coruja e
    Javali (Incomum), Veado e Raposa (Raro), Lobo (Épico), Urso (Lendário); 10 a 12 peças cada, sem colisão.
    Aparecem nos 20 `animalSpots`, no máximo 6 por jogador, só perto (170 studs; somem a 240). Cada lugar sorteia
    uma vez por viagem (sair e voltar não ressorteia). Quem ainda não tem bicho: o primeiro é Comum.
    Passeiam e **fogem** de quem chega correndo (ou do jipe passando rápido); raro foge mais rápido e precisa de
    2 bolhas, Lendário de 3. Movimento barato: o servidor decide trechos a 5 Hz (`Shared/AnimalMotion`) e manda só
    quando mudam; o cliente desenha (`AnimalView`).
  - **Sorteio só no servidor** (`ServerScriptService/AnimalManager.luau`): raridade (Comum 60, Incomum 25, Raro 10,
    Épico 4, Lendário 1), variante (Normal 90, Dourado 8, Arco-íris 2) e **tamanho** (Pequeno 25, Normal 50,
    Grande 18, Gigante 6, Colossal 1), com a **sorte que cresce com a distância** (1,0 na largada, +1 a cada 500
    studs, máximo 4; volta a 1 na viagem seguinte). As chances ficam visíveis (`RarityChances`, `VariantChances`,
    `SizeChances`, `OneIn`). O tamanho escala o modelo e o alvo. Nunca vender sorte.
  - **Bolhas**: o servidor confere intervalo (0,5 s), coleira, alcance (55 studs), linha de visão e acerto
    contra a posição prevista do bicho quando a bolha chega. Bolha = 1 esfera ForceField; estouro = rajada curta.
  - **Luneta (MIRA)** — referência de mecânica do dono (`caca-referencia/`, visual próprio): Q, LT ou botão MIRA.
    Primeira pessoa com FOV 28, retícula, raridade do bicho no centro, aviso "ALCANCE MÁXIMO" e, no celular,
    ATIRAR vira um círculo grande à direita. Mira assistida: com a luneta, o bicho mais perto do centro (5°);
    sem a luneta, o mais perto à frente (40°) no celular/controle/F; no clique, onde o mouse aponta.
  - **Tela de captura** (`CaptureScreen`): sorteio rápido (~1,5 s) com "Sorte xN" à vista (só suspense: o servidor
    já sorteou), depois o bicho girando (ViewportFrame) com raios na cor da raridade, nome, raridade, variante,
    tamanho, "Chance: 1 em N", renda "+$X/s" e "TOQUE PARA CONTINUAR" (toque, Espaço, Enter ou A).
  - **Lançador nas duas mãos**: brinquedo grande (7 peças: cano azul com faixas amarelas, boca rosa, tanque de
    sabão, cabo roxo, bolha na ponta), na altura do ombro, mãos por `IKControl` (direita no cabo, esquerda embaixo
    do cano). Só a pé; no jipe some. Na luneta fica preso à câmera, só a ponta no canto (não tapa a mira).
  - **Moedas da estrada removidas** (dono): nem desenhadas nem pagas. O sorteio delas continua no `TrackLayout`
    só para os obstáculos e os lugares dos bichos não mudarem de posição. A viagem paga só um prêmio pequeno
    (0,02/stud e 8 por checkpoint).
  - **Renda por segundo** (só servidor, `AnimalManager`): espécie × raridade (1, 2, 5, 12, 30) × variante (1, 3, 10)
    × tamanho (0,75, 1, 1,5, 2,5, 5); repetidos do mesmo bicho/variante/tamanho somam 25% cada. Paga a cada 1 s,
    também na garagem, no cache do `DataManager` (o DataStore grava no salvamento automático de 2 min e no fim da
    viagem: nenhuma escrita a mais). O passe "2x Dinheiro" dobra a renda (não mexe em sorte).
  - **Dinheiro ($)**: todo texto com "moedas" virou "$"/"dinheiro" ("$1.250", "+$1,2/s", "Dinheiro insuficiente");
    ícone de nota verde feito em UI (`UIStyle.MoneyIcon`), valores em verde (`UIStyle.Colors.Money`); o dourado
    fica para raridade/variante. Por dentro o campo salvo e os remotes continuam `coins`. Item "Auto-coletar
    Moedas" da `ShopConfig` marcado `disabled`; missão "Colete moedas" virou "Pegue N bichos".
  - **Álbum salvo** (pronto para os cercadinhos da próxima fase): `animals[animalId] = { total, variants,
    sizes, items = { ["variante|tamanho"] = n } }`; a renda sai de `items` (`AnimalsConfig.TotalIncome`).
  - **Equilíbrio**: dinheiro inicial 0 (jogador novo); upgrades mais caros: Tanque 100, Motor/Pneus 120,
    Suspensão 150, Blindagem 180, Iluminação 200, Turbo 250, Guincho 300 (crescimento por nível igual). Conta:
    o primeiro lugar de bicho fica a ~75 studs da largada e o primeiro é Comum (1 bolha, ~$1 a $1,2/s): captura
    em 30–60 s. Com só esse bicho, $100 chegam ~100 s depois; somando a viagem (~$15–25) e um segundo bicho
    comum/incomum, o primeiro upgrade sai em 2–3 min. Medido no Studio: esquilo pego em ~1 min de teste, raposa
    (Raro) aos ~3 min, $1.284 com +$7,5/s aos ~4 min.
  - **Desempenho** (Studio, PC; 60 FPS antes e depois): peças no Workspace 1.772 (garagem) → 1.809 a 1.822 na
    corrida com 2 a 3 bichos perto (bicho 10–12 peças, lançador 7, bolha 1); teto 6 bichos = 72 peças. Pior
    quadro 18 ms antes e depois. Nenhuma luz; partículas só no estouro (≤ 22 por captura, 0,6 s) e brilho de
    2/s nos Dourado/Arco-íris. Simulador: iPhone 14 e Galaxy A06 deitados, sem botões sobrepostos.

- **2026-12-18**: **fase "as bases" implementada** (worktree a partir de `base_jogador`; aguarda o reteste e o ok
  do dono). Segue o croqui (`referencias-visuais/12-...jpg`) e as decisões "base com cercadinhos", "sai a garagem"
  e "renda com o jogo fechado". Fotos e vídeo em `docs/referencias-visuais/bases/`.
  - **Mapa**: 5 bases em fila (40 × 46 studs, 6 de folga com sebe baixa), todas viradas para um **pátio em funil**
    de terra que afunila até a **largada atual** (distância 0, arco LARGADA): a rota, os checkpoints, os obstáculos
    e os lugares dos bichos não mudaram. Funil com cercas nas bordas inclinadas e faixa branca na largada; sem
    praça central. O pátio é plano (`TerrainShape`), com o paredão logo atrás das bases. Medidas em `BasesConfig`.
  - **Sai a garagem inteira**: prédio, elevador/plataforma, luzes da garagem (9 `PointLight`), `GarageView`,
    `GarageUI`, `GarageConfig`, Baseplate, chão e SpawnLocation do Workspace. O jogador **nasce na própria base**,
    ao lado do jipe (o personagem só carrega depois de a base estar pronta e de `Player.Presence` = Connected).
  - **Base** (`BaseManager`): cercadinho com os bichos capturados + **jipe estacionado** na vaga, virado para o
    funil, com a evolução e a pintura (CarFactory, ancorado) + **placa grande** com nome e renda total $/s. Base
    livre ao entrar (do meio para as pontas), vazia e neutra (cinza, "BASE LIVRE") ao sair.
  - **Bichos expostos**: cada combinação bicho+variante+tamanho aparece uma vez ("x2" nos repetidos), **no tamanho
    sorteado**, passeando de leve no cercado, com etiqueta "$X/s". No cercado os bichos ficam 1,7× maiores que na
    estrada (todos na mesma proporção), para o Colossal ficar enorme ao lado do Pequeno. **Limite: os 12 de maior
    renda por base** (`BasesConfig.MaxShownAnimals`); o resto só conta na renda. Quem desenha e anima é o cliente
    (`BaseView`), com os dados que o servidor põe no atributo `Display` do lote.
  - **Loja**: botão LOJA na tela (quadrado, como o das referências) abre o painel com Upgrades e Cores; a câmera
    vai para o **jipe real estacionado** e cada compra aparece nele na hora (o servidor refaz o jipe; comemoração
    com pulinho, brilho e som). A compra continua só no servidor (`GarageManager`). Saiu o cartão de atributos da
    garagem; a faixa de evolução ficou (PC, com a Loja aberta) e o estágio aparece no topo do painel.
  - **Viagem**: botão DIRIGIR ou prompt "Dirigir" no jipe (tecla E; prompt local, só o dono vê). O jipe da corrida
    nasce na vaga, o jogador sai pelo funil e a distância só conta depois da largada (antes dela também não gasta
    combustível). No fim ou ao desistir volta para a base e o jipe estaciona de novo. `sitDriver`,
    `seat.CanTouch = false` e o `MobileDrive` sem mudança.
  - **Ranking do servidor** por renda $/s, pequeno, no canto superior direito (só nome e renda). A lista de
    jogadores do Roblox foi desligada (regra "sem interação direta").
  - **Sem colisão entre jogadores**: carros não colidem entre si nem com personagens; personagens não se empurram
    (grupos `Cars` e `Characters`).
  - **Renda com o jogo fechado**: o servidor grava `lastLogout` (os.time) na saída; ao voltar, renda × tempo fora
    (até 2 h) × 50%. Relógio voltando = zero; menos de 60 s não aparece. Fica pendente até **COLETAR** (tela
    "Enquanto você estava fora: +$X") e entra sozinha na saída se o jogador não coletar. Coleta é uma vez só.
    Nenhuma escrita a mais no DataStore (o campo vai junto no salvamento de sempre).
  - **5 jogadores por servidor**: `Players.MaxPlayers` é só leitura para scripts; **o dono precisa pôr Server
    Size = 5** em Game Settings > Places. Se entrar um 6º (Studio), ele fica sem base e nasce no funil, com aviso.
  - **Desempenho** (Studio, PC, 5 bases cheias com 4 jogadores de teste e 20 combinações de bicho cada):

    | Item | Antes (garagem, 1 jogador) | Depois (5 bases cheias) |
    |---|---|---|
    | FPS / pior quadro | 60 / 18,6 ms | 60 / 18,7 ms |
    | Peças no Workspace (cliente) | 1.772 | 3.543 (bases 1.272 com 5 jipes; bichos 686) |
    | Peças por jipe estacionado | — | ~212 (miudezas sem sombra; longe da câmera, 75 delas somem) |
    | Bichos desenhados | — | 60 (12 × 5), só os perto da câmera andam |
    | Luzes dinâmicas | 9 | 0 |
    | Memória gráfica: peças / texturas | 2,0 / 39,7 MB | 3,4 / 39,7 MB |
    | Memória gráfica: terreno | 48,3 MB (câmera na garagem) | 62,1 MB (câmera nas bases; terreno +10% atrás das bases) |
    | Render CPU / GPU por quadro | 4,7 / 1,9 ms (fase 7) | 5,0 / 2,0 ms, 268 draw calls, 317 mil triângulos |

    Etiquetas só até 36 studs, placa até 260 studs, partículas só a comemoração da compra e o brilho dos
    Dourado/Arco-íris (2/s), nenhuma luz nova.
  - **StreamingEnabled (avaliado, continua desligado)**: ligado com o raio padrão (1.024), a câmera de trás, a
    interna e a da Loja funcionaram (o problema antigo da câmera parada na largada não voltou). Mas com esse raio o
    mapa inteiro (1.500 studs de pista) quase todo fica carregado: na base, a Track no cliente caiu de 1.567 para
    985 peças e a memória do terreno não caiu. Ganho pequeno hoje; reavaliar com Deserto/Neve (pista maior), aí com
    raio menor e os paredões/bases como modelos persistentes ou SLIM (precisa do lugar publicado com Team Create).

- **2026-12-18**: **bichos mais reais e etiquetas do cercado** (dono: "arrumem esses animais... deixe eles mais
  reais"; foto e600 com etiquetas embolando). Worktree a partir de `base_jogador`; **substituído pelos monstros**
  (entrada seguinte): os animais realistas não vão para o jogo, mas o sistema abaixo é o mesmo dos monstros:
  - **Desenho por receita, sem upload** (`Shared/AnimalMesh` + `Shared/AnimalModel`): cada bicho é uma receita no
    `AnimalsConfig` (`mesh`: elipsoides e tubos afinados, cor por vértice) que o cliente transforma em **até 4
    MeshParts** (corpo, patas A/B, cauda, orelhas ou asas) com `EditableMesh`, convertido logo em conteúdo fixo
    (`CreateDataModelContentAsync`): no cliente a verba de EditableMesh é pequena (no Studio cabem ~8 de uma vez).
    **686 a 1.880 triângulos por bicho** (teto 2 mil), sem textura, sem luz, sem SurfaceAppearance. Feito uma vez
    por sessão (Normal ~1 s antes de desenhar as bases; Dourado e Arco-íris em segundo plano) e só clonado.
  - **Variantes e tamanhos**: Dourado = rampa dourada nas cores + material Metal (Reflectance deixava a malha cinza);
    Arco-íris = faixas de cor ao longo do corpo; brilho de 2 partículas/s como antes. Tamanhos pelo `ScaleTo` (o
    cercado passa a escala extra no `Build`). `radius`/`height` do AnimalsConfig medidos na malha.
  - **Movimento sem Humanoid**: `AnimalModel.Pose` move as até 4 peças com `BulkMoveTo` (trote em diagonal, pulo do
    esquilo, coelho pulando, cauda abanando, orelhas, asas da coruja). 60 bichos = 0,28 ms por quadro. Na estrada só
    perto da câmera (90 studs); no cercado só nos cercados "anim".
  - **Reserva**: se `EditableMesh` falhar (no jogo publicado precisa ligar **"Allow Mesh / Image APIs"** em Game
    Settings > Security), volta sozinho para as peças antigas. Atributo `DebugAnimalParts` no Workspace força as peças
    (comparação de desempenho).
  - **Etiquetas "$X/s"** (`BaseView`): menores (112×30 px), presas acima do bicho, nunca AlwaysOnTop; a cada 0,2 s
    aparecem no máximo 4 (`BasesConfig.LabelMaxShown`), as dos bichos mais perto do jogador primeiro, e somem as que
    encostariam em outra, ficariam no topo da tela (barra de dinheiro, `LabelTopMargin`) ou em cima de botões.
  - **Desempenho** (Studio, PC, 6 bases cheias, A/B na mesma sessão): peças → **210 MeshParts no lugar de 686 peças**
    nos bichos (Workspace 3.679 → 3.203); FPS 58–60 nos dois; quadro mediano 16,6–16,7 ms; render CPU 5,7–7,2 ms
    (peças) × 5,5–5,8 ms (malhas), GPU 2,0–2,9 × 2,0–2,5; memória gráfica de peças 3,9 → 3,7 MB, malhas 2,8 → 2,7 MB.
    Os picos de 180–290 ms apareceram nos dois casos (outras janelas do Studio abertas), não são dos bichos.
  - Assets: **nenhum** (tudo gerado no jogo). Pesquisados na Creator Store e descartados (estilos diferentes entre si,
    poucos bichos da lista, sem animação): "Bear/Lynx/Reindeer (Low Poly)" de PeppiIy, "Low Poly-Deer", "deer mesh",
    "cow deer and fox", packs de fazenda. Fotos em `referencias-visuais/bichos-realistas/`.

- **2026-12-18**: **8 monstros originais da Floresta** (decisão do dono: "Dirija por Tudo e Capture Monstros").
  **Rejeitados pelo dono (fofos demais) e refeitos como ferozes (entrada seguinte)**; o sistema abaixo continua.
  - **Os 8** (mesmas raridades e ids internos dos animais, para não quebrar os saves):

    | Id interno | Monstro | Raridade | Como é | Mexe |
    |---|---|---|---|---|
    | coelho | **Brotinho** | Comum | bolinha de folha verde, dois brotos e um botão que brilha | pula, brotos balançam |
    | esquilo | **Cogumelito** | Comum | cogumelo de chapéu vermelho com pintas que brilham | pula |
    | coruja | **Corujão Sombrio** | Incomum | coruja roxa, olhos amarelos e joia no peito que brilham | flutua, bate as asas |
    | javali | **Musgão** | Incomum | bloco de musgo com olhos, pernas de pedra, flores que brilham | balança, passinho |
    | veado | **Javacacto** | Raro | javali de casca de cacto, espinhos e flor que brilham | trote, rabo abana |
    | raposa | **Raposa-Lume** | Raro | raposa azul, cauda cheia de vaga-lumes que brilham | trote, cauda abana |
    | lobo | **Lobo Cristal** | Épico | lobo azul-ardósia com cristais verdes que brilham | trote, cauda |
    | urso | **Golem Ancião** | Lendário | golem de pedra e raízes, musgo, olhos e runas que brilham | passo pesado, balança |

  - **Estilo**: fofo e colorido, olhos grandes com brilhinho, partes blocadas (Musgão, Golem) e partes que brilham
    em **Neon** (sem luz dinâmica). Nada copiado de outro jogo (nomes e desenhos próprios; as runas do Golem são um
    losango e rachaduras, sem símbolo de verdade).
  - **Como é feito** (sem asset de fora, sem upload): receita no `AnimalsConfig` (`mesh`: elipsoides, tubos e blocos)
    → `Shared/AnimalMesh` → `Shared/AnimalModel` (EditableMesh convertido em conteúdo fixo). **716 a 1.448
    triângulos e 3 a 7 peças por monstro** (corpo, olhos, brilho, patas A/B, cauda, brilho da cauda, brotos ou asas).
  - **Movimento barato** (`AnimalModel.Pose`, só no cliente, até 7 peças com `BulkMoveTo`): pular, flutuar
    (`float`), balançar (`sway`), trote, cauda, brotos/asas e **olhos piscando** (achata a peça dos olhos por 0,12 s a
    cada 2,5–5,5 s). Na estrada só perto da câmera (90 studs); no cercado só nos cercados perto da câmera.
  - **Variantes e tamanhos**: Dourado (rampa dourada + Metal, partes Neon douradas) e Arco-íris (faixas de cor + brilho);
    o branco dos olhos não muda. Tamanhos Pequeno a Colossal pelo `ScaleTo`. `radius`/`height` medidos na malha.
  - **Textos**: "bicho/animal" → "monstro" no que o jogador vê (MONSTRO PERTO, "Capture N monstros", MONSTRO NOVO!,
    "Seus monstros renderam", resultado da viagem, dica de teclas, passe 2x) e o título da tela virou
    **"DIRIJA POR TUDO E CAPTURE MONSTROS"**. Por dentro tudo continua `animals`.
  - **Etiquetas "$X/s"** do cercado: pequenas, no máximo 4, sem encostar uma na outra, fora da barra de dinheiro e dos
    botões, nunca AlwaysOnTop (ver a entrada anterior).
  - **Desempenho** (Studio, PC, 6 bases cheias): 60 FPS, quadro mediano 16,6 ms, p99 18,3 ms (igual ao antes), render
    CPU 5,7–5,8 ms e GPU 2,3–2,7 ms; peças dos bichos nas bases 686 → 318 MeshParts (Workspace 3.679 → 3.311); memória
    gráfica de peças 3,9 → 4,7 MB e de malhas 2,8 → 3,0 MB. Montagem das malhas ~1 s por sessão (Normal) + variantes
    em segundo plano. Nenhuma luz nova; partículas só o brilho de sempre dos Dourado/Arco-íris.
  - **Para o jogo publicado**: ligar **"Allow Mesh / Image APIs"** (Game Settings > Security). Sem isso, os monstros
    caem no desenho antigo de peças (os animais de bolinha) e o jogo segue funcionando.

- **2026-12-18**: **monstros FEROZES** (dono: "Os monstros são meio ruins, não parecem monstros furiosos e tal,
  capricha mais"). Os 8 foram refeitos com a direção de arte de criatura feroz de desenho animado (sem sangue, nada de
  outro jogo). Substituem os monstros fofos da entrada anterior. Worktree a partir de `base_jogador`; aguarda o
  reteste e o ok do dono. Fotos (frente e 3/4 de cada um) em `referencias-visuais/monstros/`.

    | Id interno | Monstro | Raridade | Como é | Brilho (Neon) |
    |---|---|---|---|---|
    | coelho | **Espinhoto** | Comum | broto bravo, folhas-espinho como chifres, sorriso de dentes pontudos, garras | olhos vermelhos |
    | esquilo | **Cogumelo Tóxico** | Comum | chapéu roxo, presas, braços com garras, esporos no ar | olhos, pintas e esporos verde-tóxico |
    | coruja | **Corujão Sombrio** | Incomum | tufos-chifre, bico afiado, asas abertas com penas-ponta, garras | olhos amarelos enormes, joia no peito |
    | javali | **Rochamusgo** | Incomum | brutamontes de pedra e musgo, queixo saliente com presas, punhos com garras | olhos e rachaduras verdes |
    | veado | **Javacacto** | Raro | javali em investida, presas curvas enormes, cabeça baixa | olhos vermelhos, espinhos laranja |
    | raposa | **Raposa-Lume** | Raro | raposa de sorriso afiado, orelhas grandes, garras | olhos de fenda âmbar, cauda de chama de vaga-lumes |
    | lobo | **Lobo Cristal** | Épico | lobo curvado rosnando, dentes à mostra, garras | olhos e cristais pontudos (costas, ombros, testa) |
    | urso | **Titã da Floresta** | Lendário | colosso de pedra e árvore (saiu o Golem Ancião), galhos-chifre, punhos enormes, braços de tronco, musgo | olhos de fogo, runa grande pulsando no peito, rachaduras, brotos nos galhos |

  - **Cara brava em todos**: sobrancelhas grossas em V, olhos estreitos com pupila de fenda (Neon), boca aberta com
    presas brancas triangulares e uma **mandíbula que mexe** (peça própria). Corpo inclinado para a frente.
  - **Animação** (só no cliente, até 6 peças com `BulkMoveTo`, só perto da câmera): respiração pesada, **rosnado** de
    4 a 9 s (a boca abre, o corpo dá um tranco e treme), brilho pulsando (mais forte no rosnado), olhos piscando,
    pulo/trote/flutuar/asas como antes. **Quando o jogador chega perto, o monstro rosna e dá o tranco antes de
    fugir** (o servidor decide a fuga; o cliente toca o rosnado na hora).
  - **Peças e triângulos**: 4 a 6 peças e 1.068 a 1.594 triângulos (Titã: 2.556), dentro do teto de ~3 mil e 6 peças.
  - **Desempenho** (Studio, PC, 6 bases cheias): 60 FPS, pior quadro 18,8–19,6 ms, p99 18,3 ms (antes: 60 / 18,7 ms),
    render CPU 4,7–5,4 ms e GPU 0,8–1,7 ms; 329 MeshParts dos monstros nas bases; memória gráfica de peças 4,1 MB e de
    malhas 2,8 MB.

- **2026-12-18**: **galões e bandeiras de recorde implementados** (ideias 1 e 3 da referência "Subida de Colina";
  worktree a partir de `base_jogador`; aguarda o reteste do coordenador e o ok do dono). Valores em
  `Config/TripConfig.luau`, posições em `BiomesConfig.Biomes.floresta.fuelCans`. Vídeo em
  `docs/referencias-visuais/galoes/`.
  - **Manobras e rampas: REJEITADAS pelo dono (2026-12-18)** — "Não achei legal esse negócio de manobra." A ideia 2
    (tempo no ar, giro e pouso pagando $ com combo, o jipe flutuando no ar, rampas e lombadas na estrada e no campo)
    chegou a ser feita e testada e **saiu inteira**: o jipe voltou à física de antes no ar (gravidade normal), não há
    rampas nem lombadas, nem bônus de manobra. No reteste o jipe também ficou preso no campo perto de uma rampa ou de
    um tronco. Não trazer de volta sem o dono pedir.
  - **Galões**: 6 na estrada da Floresta (de ~150 m a ~1.340 m); o intervalo cresce de ~180 para ~300 m
    (`everyStart`/`everyEnd`) e a lateral foge de pedra, tronco e lama. Cada um enche **30% do tanque cheio** (sem
    passar do máximo). **Só o servidor** confere (centro do chassi a até 6,5 studs, uma vez por viagem, nunca num
    quadro de "teleporte" nem até 2,5 s depois do guincho). O cliente desenha só os 3 mais perto (4 peças cada, sem
    colisão, sem sombra, reaproveitados) e cada galão some só para quem pegou. HUD: linha "Próximo galão  X m" no
    quadro do combustível (vermelha com o tanque abaixo de 25%) e aviso "GALÃO! +30% COMBUSTÍVEL".
  - **Conta do combustível** (combustível = segundos acelerando; jipe nível 1 anda 17 studs/s, nível 10 ~35):
    | | Tanque | Galão enche | Floresta inteira em linha reta | Sobra no fim (reto) |
    |---|---|---|---|---|
    | Nível 1 | 45 s | 13,5 s | 88 s | ~29 s |
    | Tanque 4 + Motor 4 | 65 s | 19,5 s | ~66 s | sobra muito |
    | Tudo no 10 | 106 s (antes 146) | 32 s | ~43 s | nunca acaba na estrada |
    Em linha reta o nível 1 já termina a Floresta, mas cada ida a um monstro fora da estrada (lateral 20–78, no campo
    o jipe anda ~10–12 studs/s) custa 5–15 s e a lama com pneu 1 dobra o gasto: com 4 ou 5 paradas de caça o tanque
    nível 1 acaba entre ~900 e 1.200 m (estimativa, não medida com caça de verdade). O tanque base continua 45 s; o
    upgrade **Tanque** caiu de +25% para **+15% por nível**, porque agora conta duas vezes (tanque maior e galão maior).
    O limite de 240 s por viagem continua.
  - **Bandeiras de recorde**: o recorde continua em `records.pista` e agora guarda a **lateral** em `records.pista_x`
    (o ponto exato onde o maior avanço aconteceu). O servidor publica em `ReplicatedStorage.RecordFlags` (um
    Configuration por jogador: distância, lateral, nome de exibição) e o cliente desenha: dourada "SEU RECORDE  N m" e
    azuis com o nome dos outros (até 6), 2 peças + 1 nome cada, sem colisão, sem toque, sem raycast (exibição passiva,
    regra 5). Ao passar: "PASSOU O SEU RECORDE!" / "PASSOU ANA!"; a 120 m da próxima, a linha do checkpoint vira
    "Faltam 36 m para passar Ana".
  - **Anti-teleporte do galão**: a posição do jipe chega do cliente em rajadas; a conta "andou mais do que consegue"
    usa o tempo desde a última posição recebida (com o dt do quadro, rajadas comuns bloqueavam o galão e o jogador
    passava por cima sem pegar). Teleporte de verdade ou guincho: 2,5 s sem galão.
  - **Desempenho** (Studio, PC, bases cheias com `fill 20`, com os monstros novos): na base 3.262 peças no cliente,
    60 FPS, pior quadro 19,3 ms; dirigindo 3.287 peças, 60 FPS, pior quadro 19,2 ms (p99 18,7). Peças desta fase:
    bandeiras 2 cada e galões 12 (só na viagem). Nenhuma luz nem partícula nova.
  - **Celular**: iPhone 14 e Galaxy A06 deitados, sem sobreposição; no toque o aviso do galão/bandeira fica a 1/3 da
    tela, longe dos botões do MobileDrive.
  - **Fica para depois**: missões em sequência, baú por marco, recomeço rápido e fantasma (ideias 4 a 7).

## Notas técnicas (aprendidas na implementação)

- **Galões e bandeiras (2026-12-18)**: `require` de um módulo do servidor no `execute_luau` cria outra cópia (cache
  de dados separado): para testar use os DebugHooks: `Bases:Invoke("levels", 10)` (todos os upgrades),
  `("flag", {name, distance, lateral})` (bandeira de jogador falso) e `("record", {distance, lateral})`. Teleportar o
  jipe bloqueia o galão por 2,5 s (anti-teleporte): espere antes de passar por ele. Sem as rampas, com a gravidade
  normal o jipe quase não sai do chão numa rampa de peça: um pulo "de verdade" exigiria mexer na física no ar (foi
  feito e rejeitado).
- **Bases (2026-12-18)**: o Roblox põe o personagem no SpawnLocation logo depois do `CharacterAdded`; para nascer
  na base, espere o `HumanoidRootPart` e mova no quadro seguinte. `Players.MaxPlayers` é só leitura em script.
  Com `CharacterAutoLoads = false` (no `default.project.json` e no GameInit), quem carrega o personagem é o
  servidor (`LoadCharacterAsync`), também depois de morrer. A grama animada do terreno atravessa peças finas
  (pisos): embaixo das bases o terreno é terra (Ground), sem grama. No Studio, cliques do `user_mouse_input` por
  coordenada chegam deslocados; clique pelo `instance_path` (os botões da base e do resultado têm nome). Para
  testar sem 5 contas: `ServerStorage.DebugHooks.Bases:Invoke("fill" | "album" | "offline", n | "coins")` (só
  no Studio) e, no cliente, o atributo local `DebugShop` abre a Loja (o simulador de aparelhos não recebe cliques).

- `Lighting.Technology` (Future/ShadowMap/Voxel) foi **descontinuado** e some do Studio. O equivalente ao Future é
  `Lighting.LightingStyle = Realistic` ("a iluminação e as sombras mais avançadas") com
  `Lighting.PrioritizeLightingQuality = true`. `Soft` é o visual plano/retrô. **Scripts do jogo não podem mudar
  essas duas** (erro "lacking capability PluginOrOpenCloud"), então elas ficam no `default.project.json`
  (`$properties`). É preciso gravar também `"Technology": "Future"`: sem ele, o Studio converte o arquivo de
  volta para Soft ao abrir. Testado com o Rojo 7.7.1. Na comparação, o Realistic faz as lâmpadas da garagem
  iluminarem de verdade; ao ar livre os dois estilos ficam parecidos.

- `HingeConstraint` gira em volta do eixo **X** do attachment; `AlignOrientation` usa o eixo **Y** como principal.
- `WedgePart` desce em direção a −Z; o carro anda em +Z, então capô e bico usam cunha girada 180°.
- `Model:GetBoundingBox()` devolve caixa orientada; para ocupar espaço no mundo, converter para caixa alinhada.
- Sentar com `Seat:Sit()` solda o personagem ao assento; leve o personagem até o carro antes, senão o carro
  é puxado até o personagem (a física do personagem é do cliente).
- `VehicleSeat.Throttle/Steer` vêm do cliente do motorista; o servidor só lê. Para testes automáticos,
  `RunManager` aceita os atributos `DebugThrottle`/`DebugSteer` no assento (só o servidor define).
- Rojo 7.7.1 pode cair ("arquivo não encontrado"); se o plugin não reconectar, `rojo build -o DirijaEmTudo.rbxl`
  e reabrir o lugar no Studio funciona sem clicar em Connect.
- **Terreno da pista**: a faixa da pista tem uma única camada de voxels (célula de y = −4 a 0), que o Roblox
  desenha com a superfície em y ≈ 2 (`TrackSurfaceY`). Ocupação 0,88 nessa célula afunda a superfície ~0,5 stud.
  Dois `FillBlock` dividindo a mesma célula (estrada e grama em x = 14) deixavam ocupação parcial e um buraco de
  1 stud embaixo da cerca; o `paintStrip` agora nivela.
- **Slots de material de terreno** (`Terrain:SetMaterialSlot`): os índices são gravados e replicados, e o raycast
  devolve o material **base** do slot (útil para os efeitos de pista). Mas, neste Studio (2026-12-18), a cor própria
  do slot **não aparece**: o slot é desenhado como o material base com a cor global de `SetMaterialColor`, mesmo com
  `Workspace.ExpandedTerrain = Enabled` gravado pelo Rojo no `default.project.json` (propriedade não acessível por
  script). Por isso a paleta usa um material base diferente para cada papel (Ground = estrada, Mud = lama/escuro,
  Cobblestone = pedrinhas, Sandstone = barranco, Rock = rocha, Grass/LeafyGrass = grama) e o `WorldBuilder` aplica
  `SetMaterialColor` com a primeira cor de cada base. Quando o Expanded Terrain passar a valer (talvez exija ligar
  pela janela Properties do Studio, que reinicia o lugar), as cores individuais dos slots aparecem sem mudar código.
  Limitação: com a reserva, a cor é uma por material no lugar todo; um bioma futuro que use o mesmo material base
  com outra cor vai conflitar.
- Materiais que **não** aceitam bem a cor no terreno (testado): Salt e Asphalt ficam cinza-claro/lilás; Mud precisa de
  cor bem escura; Pebble não é material de terreno (erro "baseMaterial is not a terrain material").
- Mudar a cor ou a base de um slot com o jogo rodando não atualiza o que já está desenhado no cliente; para
  comparar cores, reconstrua o lugar.
- **O terreno só é refinado perto do `Camera.Focus`.** Com câmera Scriptable para fotos, o foco fica onde estava
  (na garagem) e o terreno longe dele aparece com malha antiga ou grosseira: o rio parecia não ter sido cavado,
  embora o raycast achasse a água. Para fotos, atualize `Camera.Focus` junto com a câmera a cada quadro
  (BindToRenderStep) e espere alguns segundos. No jogo não acontece: a câmera segue o carro.
- `Terrain.Decoration` (grama animada) também não pode ser mudada por script do jogo ("lacking capability
  PluginOrOpenCloud"); fica no `default.project.json`, num nó `Terrain` dentro do `Workspace`. A grama aparece
  alguns segundos depois de o terreno ser criado.
- Cortina de cachoeira colada num bloco de terreno some: o terreno arredonda a face para fora (grade de 4 studs).
  Deixe uns 3 studs de folga.
- `Workspace.ExpandedTerrain = Enabled` continua no `default.project.json`, mas as cores próprias dos slots ainda
  não aparecem; a cor de reserva por material base segue valendo.
- **Lateral positivo = +X do mundo no começo da pista = ESQUERDA de quem dirige para +Z** (no Roblox, olhando
  para +Z, o +X fica à esquerda). Com a física nova do jipe, `DebugSteer` positivo vira para a direita do
  motorista: num controle de teste que mira um ponto da estrada, use `steer = -erro` com o erro medido no
  vetor `Vector3.yAxis:Cross(frente)`.
- Terreno: a superfície do **sólido** fica ~2 studs acima do nível de preenchimento (célula cheia de −4 a 0 →
  chão em 2), mas a superfície da **água** fica exatamente no nível do líquido. Um vau com fundo "1,4 abaixo da
  água" na conta do sólido sai seco; desconte os 2 studs.
- `TerrainShape` (Shared) é a fonte da altura do chão fora da estrada para servidor e cliente (moedas, cenário,
  guincho). Rios e lamas são recortados só no WorldBuilder.
- No Studio, disparar `StartRun` logo depois do Play (antes de a garagem terminar de abrir) pode deixar a câmera
  presa em Scriptable na garagem; pelo botão JOGAR não acontece.
- Teste de direção automático: o `DebugSteer` com controle proporcional não segura o carro em linha reta (ele
  puxa para um lado e capota na cerca). Para fotografar efeitos, a física do carro é do cliente: dá para fixar
  x e velocidade no cliente por quadro (só em teste). Teleportar o carro no meio da corrida não serve.
- **Malha gerada no cliente (2026-12-18)**: no cliente a verba de `EditableMesh` é minúscula (no Studio, só ~8 ao
  mesmo tempo; o 9º falha com "memory budget"). Para muitas malhas: monte o EditableMesh, converta com
  `AssetService:CreateDataModelContentAsync(Content.fromObject(em))` (devolve resultado + Content opaco), crie o
  MeshPart com esse Content e dê `Destroy()` no EditableMesh. Clonar o MeshPart reaproveita a malha. Cor por vértice
  (`AddColor`/`SetFaceColors`) aparece no MeshPart; `Reflectance` deixa a malha acinzentada (use Metal para dourado).
  `BillboardGui` sem AlwaysOnTop aparece no `screen_capture`; com AlwaysOnTop não.
- **Bichos e lançador (2026-12-18)**: o `execute_luau` do MCP desfaz mudanças de `CameraType` feitas durante a
  execução (volta para Scriptable); para testar a corrida, dispare `StartRun` e **retorne logo** (sem `task.wait`
  depois) ou use o botão JOGAR. No simulador de aparelhos, os cliques do `user_mouse_input` não chegam aos botões;
  teclado troca o `PreferredInput` para teclado (layout de PC). Para testar no layout de toque, acelere com o
  atributo `DebugThrottle` no servidor. A captura de tela não mostra `BillboardGui`. Um `require` de módulo do
  cliente no `execute_luau` cria outra cópia (não é o mesmo estado do jogo).
- `ForceField` numa esfera dá uma bolha de sabão boa e barata. `Model:ScaleTo` escala o bicho em volta do
  `WorldPivot` (chão). Na primeira pessoa o Roblox esconde as peças do personagem: o lançador fica fora do
  personagem (Workspace) para continuar visível.
