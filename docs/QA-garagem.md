# QA da garagem — 2026-12-18

Teste da garagem do jipe: os 8 upgrades em todos os níveis, os 5 estágios, a pintura, a interface
(PC e celular) e o ciclo garagem → corrida → garagem. Feito num lugar próprio
(`DirijaEmTudo-garagem.rbxl`, gerado com `rojo build`) no Roblox Studio, em Play, com scripts de teste
rodando no servidor e no cliente. Fotos em `docs/referencias-visuais/garagem-qa/`.

Legenda: **ok** = passou · **corrigido** = falhou e foi corrigido nesta rodada ·
**falha (design)** = funciona, mas não passa no critério do dono (o jipe tem de mudar de um jeito
que dá para notar a 1 metro numa tela de celular) e precisa de decisão de design ·
**falha (aberta)** = problema que ficou sem correção (motivo na tabela).

Os níveis vão de **1** (sem upgrade) ao máximo; não existe nível 0 nos dados (nível 0 ou negativo
é lido como 1, e acima do máximo é cortado: testado).

## 1. Lógica (servidor): estatística, preço e compra

Para cada upgrade e nível foi conferido: o stat bate com `base × (1 + perLevel × (nível − 1))` e os
outros stats não mudam; o preço bate com `floor(baseCost × costGrowth^(nível − 1))`; a compra com
1 moeda a menos é recusada sem cobrar; com moedas suficientes cobra o valor exato e sobe 1 nível;
no máximo é recusada sem cobrar; o estado enviado ao cliente já vem com o nível novo.

| Upgrade | Stat (1 → máx.) | Preços (nível 1→2 … último) | Total | Stat | Preço | Compra | Máximo | Sem moedas |
|---|---|---|---|---|---|---|---|---|
| Motor | speed 1,00 → 2,08 | 40, 58, 84, 121, 176, 256, 371, 539, 781 | 2.426 | ok | ok | ok | ok | ok |
| Pneus | grip 1,00 → 2,35 (raio 1,55 → 2,09) | 40, 58, 84, 121, 176, 256, 371, 539, 781 | 2.426 | ok | ok | ok | ok | ok |
| Suspensão | suspension 1,00 → 2,35 | 50, 72, 105, 152, 221, 320, 464, 673, 977 | 3.034 | ok | ok | ok | ok | ok |
| Tanque | fuel 30 → 97,5 s | 30, 43, 63, 91, 132, 192, 278, 404, 586 | 1.819 | ok | ok | ok | ok | ok |
| Blindagem | armor 1,0 → 2,8 (resistência 100 → 280) | 60, 87, 126, 182, 265, 384, 557, 808, 1.172 | 3.641 | ok | ok | ok | ok | ok |
| Turbo | turbo 1,00 → 2,08 | 80, 120, 180, 270, 405, 607, 911, 1.366, 2.050 | 5.989 | ok | ok | ok | ok | ok |
| Guincho | winch 1 → 5 usos | 100, 180, 324, 583 | 1.187 | ok | ok | ok | ok | ok |
| Iluminação | lights 1 → 5 | 70, 119, 202, 343 | 734 | ok | ok | ok | ok | ok |

Upgrade inexistente pedido pelo cliente: recusado. Tudo no máximo: estágio 5.

### Estágios (progresso = níveis comprados ÷ 62)

| Estágio | Mínimo | Níveis comprados para chegar | Cálculo | Visual no jipe |
|---|---|---|---|---|
| 1 Básico | 0 | 0 | ok | ok (foto 01) |
| 2 Exploração | 0,08 | 5 | ok | falha (design): só ganha o bagageiro com a mala; de frente quase não se vê (foto 02) |
| 3 Off-Road | 0,25 | 16 | ok | ok: snorkel (foto 03) |
| 4 Expedição | 0,50 | 31 | ok | falha (design): nenhuma peça própria do estágio; muda só pelo que os upgrades trazem (foto 04) |
| 5 Máximo | 0,85 | 53 | ok | ok: faixas douradas e luz embaixo (fotos 05 e 06) |

Observação: um único upgrade no nível 6 (5 níveis comprados) já leva o jipe ao estágio Exploração.

### Pintura (`CustomizationConfig` + `GarageManager.SetColor` / `GetPaint`)

| Caso | Resultado |
|---|---|
| Cor paga sem moedas (Azul com 249) | ok: recusa, não cobra, cor não muda, aviso "Moedas insuficientes" |
| Cor paga com moedas (Azul com 250) | ok: cobra 250, pinta, passa a "EM USO" |
| Voltar a uma cor já comprada / a padrão | ok: não cobra de novo ("Já é sua") |
| Cor inexistente | ok: recusa |
| As 6 cores (Vermelho, Azul, Verde, Amarelo, Roxo, Branco) | ok: preço certo e `GetPaint` devolve a cor da config |
| Cor no jipe da garagem e no da corrida | ok (foto 17 e corrida com o jipe azul) |

## 2. Visual do jipe por upgrade e nível

Conferido com um analisador de geometria (peças novas a cada nível, faces coincidentes que piscam,
peças soltas no ar, peças abaixo do chão, rodas no chão) e com fotos. "Muda?" = aparece alguma
peça nova ou alguma medida muda naquele nível.

| Upgrade | Nível 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|
| Motor | falha (design) | falha (design) | ok: 2 escapes + entrada de ar | falha (design) | falha (design)¹ | ok: 4 escapes com ponta neon | falha (design) | falha (design) | falha (design) |
| Pneus | ok²: pneu maior | ok² | ok²: aro cromado | ok² | ok² | ok²: aro laranja | ok² | ok² | ok: aro dourado |
| Suspensão | ok³: carroceria sobe 0,06 | ok³ | ok³ | ok³ | ok³ | ok³ | ok³ | ok³ | ok³ (foto 09) |
| Tanque | ok: bagageiro + galão no teto | falha (design) | ok: 2 galões | falha (design) | falha (design) | ok: barril | falha (design) | falha (design) | falha (design) |
| Blindagem | ok: protetores laterais | falha (design) | falha (design) | ok: quebra-mato (corrigido, ver 3) | falha (design)¹ | falha (design) | ok: chapas laterais | falha (design) | falha (design) |
| Turbo | ok: turbina no capô | falha (design) | falha (design) | falha (design) | ok: anel neon | falha (design) | falha (design) | falha (design) | falha (design) |
| Guincho | ok⁴: guincho e ganchos | falha (design) | falha (design) | falha (design) | — | — | — | — | — |
| Iluminação | ok: barra com 3 luzes | ok: faroletes no para-choque | ok: barra com 4 luzes | ok: giroflex (corrigido, ver 3) | — | — | — | — | — |

¹ No nível 6 o jipe passa para o estágio Exploração e ganha o bagageiro: muda, mas não por causa
deste upgrade.
² Pneus: o raio cresce 0,06 stud por nível (4 %). Entre um nível e o seguinte a diferença é pequena
num celular; só os níveis 4, 7 e 10 trocam a cor do aro.
³ Suspensão: a carroceria sobe 0,06 stud por nível. De um nível para o seguinte não dá para notar
num celular (falha pelo critério do dono); do 1 para o 10 (0,54 stud) dá (foto 09).
⁴ Guincho: a caixa do guincho é cinza-escura sobre o para-choque preto e os ganchos são pequenos;
de longe quase não aparece (foto 13).

Resumo do critério "notar a 1 metro no celular": dos 62 níveis compráveis, **15 trazem peça nova**
e 9 (Pneus) mudam de tamanho; **29 não mudam nada visível** e 9 (Suspensão) mudam pouco demais.

### Combinações extremas

| Combinação | Resultado |
|---|---|
| Tudo no nível 1 | ok (foto 01) |
| Tudo no máximo | ok depois das correções (fotos 05, 06) |
| Pneus 10 com o resto no 1 / Suspensão 10 com o resto no 1 | ok |
| Pneus 10 + Suspensão 10 + Blindagem 10 + Iluminação 5 | ok |
| Blindagem 5 + Iluminação 3 + Guincho 2 | corrigido (o quebra-mato atravessava os faroletes) |
| Tanque 4 sozinho | ok |
| Mínimo de cada estágio (2 a 5) | ok |

## 3. Erros visuais e de textura

| # | Problema | Situação |
|---|---|---|
| 1 | Rodas afundadas no elevador: com PrimaryPart, `Model.WorldPivot` é ignorado e o pivô era o centro do chassi. As rodas entravam 1,65 stud no elevador (2,7 com tudo no máximo) (fotos 20 e 21) | corrigido na `GarageView` (o `CarFactory` devolve `groundOffset`); a corrida continua igual |
| 2 | Cabelo do motorista atravessando o teto (0,5 stud acima do forro) | corrigido: cabine de 3,0 para 3,7 studs, folga de 0,2 (foto 15) |
| 3 | Galão do estágio Básico atravessando o estepe e pendurado atrás do para-choque (foto 22) | corrigido: vai para o teto, no mesmo lugar onde já ficava com bagageiro |
| 4 | Estepe entrando no para-choque traseiro e, com pneus grandes, cobrindo as lanternas (foto 23) | corrigido: estepe apoiado logo acima do para-choque |
| 5 | Quebra-mato (Blindagem 5) atravessando os faroletes (Iluminação 3) (foto 24) | corrigido: postes nas pontas, fora dos faróis |
| 6 | Giroflex (Iluminação 5) solto no ar, 0,1 stud longe da barra | corrigido |
| 7 | Faixa dourada (Máximo) com o topo coincidindo com o dos frisos das portas (piscava) | corrigido |
| 8 | Faces coincidentes da mesma cor e material (coluna × teto, assento × encosto, poste × barra do bagageiro) | sem efeito visível (mesma cor não pisca); deixado como está |
| 9 | Cravos do pneu passam 0,07 stud abaixo do chão (o pneu que colide é o cilindro) | deixado: imperceptível e mexer muda o desenho do pneu |
| 10 | Chapa lateral (Blindagem 8) entra um pouco no pneu e no para-lama traseiros | falha (aberta): fica escondida atrás do pneu; encurtar a chapa a deixaria minúscula com pneus grandes. Pergunta para o dono |
| 11 | Braço do motorista sentado sai pela lateral, na altura da porta (foto 15) | falha (aberta): vem da animação de sentar do Roblox e da posição do assento; mover o assento mexe no equilíbrio do carro na corrida |
| 12 | `rbxassetid://203785492` "Asset type does not match requested type" | não é do jogo: é o som de notificação do **plugin do Rojo** (`Rojo.Plugin.Assets`, `Sounds.Notification`, "Pop Close Sound"), que o Studio tenta carregar como imagem. Aparece mesmo sem nenhum script do jogo e sem personagem. Não dá para corrigir no projeto (some no jogo publicado) |
| 13 | `rbxassetid://81504106` "Request asset was not found" | não é do jogo: textura do cabelo "Cabelo Castanho" (62234425) do avatar de teste do Studio |
| 14 | Decals/Textures/MeshParts do jogo | ok: o jogo não usa nenhum; os assets de imagem e som do código (moeda 15993201893, clique 88442833509532, moeda na estrada 113730061669739) existem e têm o tipo certo |

## 4. Interface

| Item | Resultado |
|---|---|
| Nível "Nível X/Y", preço com moeda, botão verde (pode comprar) / cinza (sem moedas) / dourado "MÁX" | ok |
| Barra de nível em quadradinhos | corrigido: os vazios tinham a cor da linha e sumiam (foto 16) |
| Título do upgrade selecionado "Nível X → X+1" / "Nível máximo" | ok |
| Moedas no topo sobem/descem na hora da compra e da pintura | ok |
| Cartão do veículo: estágio com cor, stats com número e barra | ok (ver barras em 6) |
| Faixa de evolução destaca o estágio atual | ok |
| Carro do elevador redesenhado na hora da compra/pintura | ok |
| Avisos "Moedas insuficientes" / "Nível máximo" | ok |
| Ordem dos botões do menu | corrigido: sem LayoutOrder o UIListLayout trocava a ordem (UPGRADES ia para o fim) |
| Celular (Galaxy A06 706×339, iPhone 14 750×390) | corrigido: antes o cartão saía da tela e a faixa de evolução cobria o menu (foto 19); agora a tela encolhe e cabe (fotos 18 e 25) |
| Analógico e botão de pular por cima do menu no celular | corrigido: escondidos na garagem e de volta na corrida |
| Tamanho do texto e dos botões no celular | falha (design): cabe, mas encolhe para ~40–50 %; texto de ~7–9 pt e botões de comprar com ~13 pt de altura, pequenos para o dedo. Pede um layout próprio para celular |
| Painel de Upgrades/Personalização cobre metade do jipe no PC | falha (design): ao abrir o painel o jipe fica atrás dele (foto 16) |
| HUD da corrida no celular | falha (aberta, fora da garagem): o analógico e o botão de pular ficam por cima dos painéis de Resistência e da velocidade (foto 26) |
| Nome novo no logo ("DIRIJA POR TUDO" / "E PEGUE ANIMAIS") | ok no PC e no celular |

## 5. Console e fluxo completo

Abrir a garagem → comprar Motor pelo botão → tentar pintar sem moedas → pintar de Azul → JOGAR →
acelerar com W → DESISTIR → VOLTAR À GARAGEM: **console limpo** (só o aviso esperado de DataStore,
o "Save bloqueado" que vem dele e os dois avisos de asset externos do item 3.12/3.13).

Corrida depois das mudanças no jipe: anda com W e com o acelerador de teste, em nível 1 e no
máximo. Em largadas acelerando reto sem virar, o jipe nível 1 capotou nas pedras em 4 de 12 vezes
— **igual ao código original** (4 de 12 no mesmo teste); no máximo, 0 de 5. A física não foi mexida.

## 6. Perguntas de design para o dono

1. **Níveis sem mudança visível** (29 de 62, tabela 2): Motor 2, 3, 5, 6, 8, 9, 10; Tanque 3, 5, 6,
   8, 9, 10; Blindagem 3, 4, 6, 7, 9, 10; Turbo 3, 4, 5, 7, 8, 9, 10; Guincho 3, 4, 5. O nível 10
   (máximo) do Motor, do Tanque, da Blindagem e do Turbo é igual ao 7/8/6. Que peça nova cada
   nível deve trazer?
2. **Suspensão e Pneus** mudam pouco por nível (0,06 stud). Aumentar o passo, ou trocar o desenho
   em faixas (como o aro)?
3. **Estágios Exploração e Expedição** quase não aparecem no jipe. Que peça própria cada um ganha?
4. **Guincho** pouco visível (caixa cinza-escura no para-choque preto). Cor mais forte?
5. **Recompensa na compra**: hoje o jipe é redesenhado sem nenhum efeito (sem brilho, som de
   "upgrade" ou animação). Quer um efeito de comemoração na compra?
6. **Layout de celular**: a garagem cabe, mas fica pequena. Fazer um layout próprio (painel em
   tela cheia, botões maiores)?
7. **Galão no teto no estágio Básico**: estava "na traseira, ao lado do estepe", mas lá não cabe
   sem atravessar o estepe ou cobrir a lanterna. Pode ficar no teto?
8. **Chapa lateral da Blindagem 8**: fica parcialmente atrás do pneu traseiro. Manter, encurtar ou
   mudar de lugar?
9. **Barras do cartão** nunca enchem: no máximo a Velocidade fica em 59 % (2,08 de 3,5), Tração e
   Estabilidade em 67 %, Tanque em 81 % e Resistência em 93 %. As referências (`GarageConfig.statMax`
   e 300 de Resistência) são para veículos futuros, ou a barra deve encher com o jipe no máximo?

## 7. Achados fora da garagem (registrados, não corrigidos)

- O **RunManager** solta o carro pelo pivô do Model, que é o centro do chassi: com Pneus e
  Suspensão no máximo as rodas nascem 0,7 stud abaixo da pista (no nível 1, 0,35 acima). A garagem
  agora usa `groundOffset`; o RunManager pode usar o mesmo campo se quiser largar sempre 2 studs
  acima do chão (testado: assim o jipe nível 1 capota um pouco mais nas largadas, então vale testar
  antes).
- **Chat**: o jogo não desliga o chat (aparecem as GUIs "Chat" e "BubbleChat"), e a regra do projeto
  é zero chat.
- O botão **Diária** e o cartão de recorde funcionam, mas não foram testados a fundo.

## 8. O que não deu para verificar

- Celular de verdade e console (Xbox/PS): só o simulador do Studio; cliques no simulador não
  funcionaram pela ferramenta, então os painéis no celular foram vistos ligando a visibilidade direto.
- Salvamento no DataStore: o lugar não está publicado, então compras e pinturas só foram testadas em
  memória.
- Outros avatares (chapéus altos, cabelos volumosos): só o avatar de teste do Studio.

---

# Segunda rodada — 2026-12-18 (decisões do dono)

Critério: dá para notar a diferença entre o nível N e o N+1 numa tela de celular; cada compra tem
recompensa imediata (o jipe muda, a barra e o número sobem, comemoração). O visual de cada nível
está em `src/ReplicatedStorage/Config/JeepLookConfig.luau` (dados, não código).

Verificação automática (analisador de geometria, todos os níveis de todos os upgrades sozinhos e
combinações): **todo nível muda o modelo do jipe** (nenhum nível igual ao anterior), sem faces que
piscam com cores diferentes, sem peças soltas e com as rodas no chão. Fotos 27 a 46.

## R2.1 Matriz: o que muda no visual a cada nível

Resultado de todas as linhas: **ok** (muda o modelo; conferido no analisador e, nos casos marcados
com foto, a olho).

| Nível | Motor | Pneus (raio / largura) | Suspensão (carroceria) | Tanque |
|---|---|---|---|---|
| 1 | bloco pequeno, 1 escapamento | 1,55 / 1,0, aro cinza | de fábrica, molas escuras | 1 galão (teto) |
| 2 | 2 escapamentos (foto 33) | 1,65 / 1,1 | +0,18, molas escuras | 2 galões (bagageiro) |
| 3 | escapamentos mais altos (foto 33) | 1,75 / 1,2, aro prata | +0,36, molas prata | 3 galões |
| 4 | bloco grande + entrada de ar | 1,85 / 1,3, aro cromado | +0,54 (foto 34) | 4 galões |
| 5 | pontas dos escapamentos acesas (âmbar) | 1,95 / 1,4 | +0,72, molas vermelhas (foto 34) | barril + 2 galões (foto 35) |
| 6 | 3 escapamentos | 2,05 / 1,5, aro vermelho | +0,90 | 2 barris + 1 galão (foto 35) |
| 7 | V4: 4 escapamentos | 2,15 / 1,6, aro laranja | +1,08, molas amarelas | 3 barris |
| 8 | chama azul, escapamentos mais altos | 2,25 / 1,7 | +1,26 | anéis cromados nos barris |
| 9 | tampa do motor cromada | 2,35 / 1,8, aro amarelo | +1,44, molas azuis | tampas acesas nos barris |
| 10 | **motor dourado** | 2,45 / 1,9, **aro e calota dourados** | +1,62, **molas douradas** | **barris dourados** |

| Nível | Blindagem | Turbo | Guincho | Iluminação |
|---|---|---|---|---|
| 1 | — | — | — | faróis de fábrica |
| 2 | protetores laterais | turbina no capô (Ø 0,7) | guincho amarelo + gancho | barra de 3 luzes no teto |
| 3 | protetores de aço (maiores) | turbina Ø 0,85 | rolo de cabo cromado | faroletes no para-choque |
| 4 | para-choque de aço | anel vermelho | gancho grande + suporte vermelho | barra de 4 luzes |
| 5 | quebra-mato | turbina Ø 1,0 (foto 37) | **guincho dourado** | **giroflex + barra cromada** |
| 6 | grade no quebra-mato | anel aceso âmbar (foto 37) | — | — |
| 7 | chapas de aço no capô (foto 36) | tubo cromado até o motor | — | — |
| 8 | grades nas janelas (foto 36) | turbina Ø 1,15, anel azul | — | — |
| 9 | tudo em aço claro | hélice à mostra | — | — |
| 10 | **blindagem dourada** | **turbo dourado** | — | — |

Estágios: Básico (fábrica) → **Exploração: bagageiro com carga coberta de lona** (foto 28) →
Off-Road: snorkel (foto 29) → **Expedição: para-choque de expedição com luzes âmbar e snorkel
cromado** (foto 30) → Máximo: faixas douradas e luz embaixo (fotos 31 e 32).

Observação honesta sobre "notar no celular": as mudanças de cor pequenas (anel vermelho do turbo
sobre o capô vermelho, molas prata no nível 3, tampa cromada do motor) aparecem bem na foto de
perto, mas no celular com a câmera da garagem são as mais sutis. A mensagem da compra ("Motor
nível 3: Escapamentos mais altos!") e o "No jipe: ..." do painel dizem o que mudou.

## R2.2 Física (capotagem)

Teste: largada com acelerador fixo, sem virar, 10 s por largada.

| Situação | Antes (rodada 1) | Agora |
|---|---|---|
| Nível 1 | 4 de 12 | **0 de 8** (física nova da `ajuste-carro`); 0 de 12 com a direção rígida |
| Tudo no máximo | 0 de 5 | **0 de 10** (andou 224 a 485 studs) |
| Pneus 10 + Suspensão 10 | — | **0 de 6** |

- Pneus: raio +0,10 por nível (era 0,06) e largura +0,10. Na física anterior esse raio capotava 4 de
  6 no máximo; com a física nova (rodas esféricas que seguem o tamanho do pneu) não capotou.
  Efeito colateral: velocidade máxima maior com pneus grandes (giro × raio no RunManager).
- Suspensão: a carroceria sobe 0,18 por nível (só visual); o chassi que colide e o assento sobem
  0,06 como antes. Nada no RunManager foi mexido.

## R2.3 Outros itens

| Item | Resultado |
|---|---|
| Comemoração na compra | ok: pulinho no elevador, brilho dourado, faíscas e som "UI - Level Up" (1,5 s, Creator Store); mensagem com o que mudou (foto 39) |
| Celular: layout próprio | ok: botões do menu com ~40 pt, botão de comprar 124x52 (≈87x37 pt no Galaxy A06), lista que rola, cartão só na aba Garagem, sem logo/faixa (fotos 40, 41, 43) |
| PC: painel não cobre o jipe | ok: a câmera gira para pôr o carro entre o painel e o cartão (fotos 38, 44) |
| Barras do cartão | ok: normalizadas pelo valor com tudo no máximo (enchem no máximo) |
| Galão no teto no Básico | mantido |
| Chapa da Blindagem 8 | resolvido: virou grades nas janelas; protetores calculam o comprimento entre as rodas |
| Chat desligado | ok: TextChatService com janela, barra e balões desligados; chat antigo sem carregar (sumiram as GUIs Chat/BubbleChat) |
| HUD da corrida no celular | ok: resistência/combustível no canto superior esquerdo, velocímetro à direita embaixo da distância, Turbo/Guincho à esquerda do botão de pular (fotos 42, 45) |
| Console | limpo (só os avisos externos já conhecidos: DataStore, plugin do Rojo) |

## R2.4 O que não deu para verificar

- Som da comemoração: carregou (IsLoaded, 1,54 s), mas não dá para ouvir pela ferramenta.
- Celular de verdade: só o simulador (Galaxy A06 e iPhone 14). No simulador o clique pela
  ferramenta só funcionou dando nome temporário aos botões.
- A câmera da garagem com a janela do Studio em outros tamanhos de PC além de 1580x764 e 1296x764.
- Capotagem com o jogador dirigindo de verdade (virando): só largadas retas automáticas.
