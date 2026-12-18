# Referências visuais — Dirija por Tudo e Pegue Animais

Imagens **conceituais** do estilo que o jogo deve seguir. Não são assets do Roblox nem telas prontas:
tudo é reproduzido no Studio com peças, terreno, fontes e efeitos do próprio Roblox.

| Arquivo | O que mostra | O que reproduzir |
|---|---|---|
| `01-identidade-visual-telas.png` | **Referência principal de identidade.** Menu, garagem, upgrades, mapa de biomas e HUD de corrida | Paleta, painéis e botões de todas as interfaces |
| `02-garagem-plataforma-giratoria.png` | Garagem como centro do jogo: carro numa plataforma giratória com anel luminoso, peças em pedestais, portão aberto para a estrada | Cena da garagem e câmera |
| `03-garagem-estacoes-de-upgrade.png` | Estações de upgrade com ícones neon (motor, pneus, suspensão, tanque), elevador com faixas amarelas e pretas | Estações de upgrade no mundo |
| `04-quadro-jornada-de-biomas.png` | Estrada com arcos neon, placa "Próximos biomas", painel de upgrades com barras, HUD de distância e combustível | Pista, placa e HUD |
| `05-jipe-floresta.png` | Jipe vermelho na estrada de terra da Floresta, cercas de madeira, árvores blocadas, cogumelos, poças | Jipe e bioma Floresta |
| `06-jipe-deserto.png` | Jipe no Deserto: estrada de areia, cactos, arcos de pedra, pirâmide, moedas na pista | Bioma Deserto (etapa 2) |
| `07-floresta-traseira-ponte-lampioes.png` | Traseira do jipe (estepe, lanternas quadradas), ponte de madeira, postes com lampião, poças, cachoeira | Traseira do jipe, ponte, lampiões |
| `08-floresta-obstaculos-troncos-pedras.png` | Troncos atravessados, pedras, poças de lama, arco de chegada quadriculado | Obstáculos da Floresta |
| `09-floresta-ponte-rio-moedas.png` | Ponte de madeira com corrimão de corda sobre um rio, moedas douradas com estrela, arcos neon | Ponte sobre o rio, moedas |
| `11-plano-melhoria-visual.png` | **Referência de chegada da reformulação visual.** Floresta densa, cachoeiras, montanhas, torre de vigia, estrada de lama com poças, 5 jipes, configurações recomendadas de Lighting | Iluminação, terreno, vegetação, profundidade, detalhes |
| `camera-interna/` | Câmera interna pedida pelo dono (2026-12-18): vista de dentro no PC e no celular com os retrovisores e o painel, câmera de trás, jipe na garagem (Básico e Máximo) com os retrovisores | Câmera da corrida e cabine do jipe |
| `antes-depois/` | Fotos do mesmo ponto da estrada antes e depois de cada etapa visual (câmera em x=0, y=9, z=440 olhando para z=490) | Comparação |
| `10-upgrades-evolucao-personalizacao.png` | **Referência de upgrades.** Lista com nível e seta verde, peças apontadas no jipe, 5 estágios de evolução, personalização de cor e pintura | Tela de upgrades, evolução visual e personalização |

## Upgrades do jipe (da referência 10)

| Upgrade | Níveis | Benefício | Aparece no jipe |
|---|---|---|---|
| Motor | 10 | Velocidade e aceleração | Entrada de ar e escapamentos no capô |
| Pneus | 10 | Tração na lama, areia e neve | Pneus maiores, cravos, aro mais nobre |
| Suspensão | 10 | Altura e estabilidade em obstáculos | Carroceria mais alta |
| Tanque | 10 | Autonomia | Galões e tambor no bagageiro |
| Blindagem | 10 | Resistência a impactos | Para-choque reforçado, protetores laterais |
| Turbo | 10 | Arrancada temporária | Turbina, chama no escapamento ao usar |
| Guincho | 5 | Sair da lama e remover obstáculos | Guincho e ganchos vermelhos no para-choque |
| Iluminação | 5 | Visibilidade à noite e em cavernas | Barra de luzes no teto e faroletes |

Também na referência: **Bagageiro** (capacidade de carga) e **Snorkel** (atravessar áreas alagadas), como acessórios.

**Evolução do jipe (5 estágios):** Básico → Exploração → Off-Road → Expedição → Máximo.

**Personalização:** cores sólidas (vermelho, azul, verde, amarelo, roxo, branco) e pinturas (camuflado, chamas, listras, montanha, caveira, galáxia).

## Guia de estilo extraído

**Interface**
- Painéis azul-marinho escuros com borda fina clara e cantos arredondados
- Destaque em amarelo/dourado (item selecionado, botão "Equipado")
- Botão de ação principal verde ("Jogar", "Melhorar"); voltar com seta num quadrado
- Texto branco em negrito, fonte arredondada (FredokaOne), com contorno escuro
- Barras de nível segmentadas em verde; tag de raridade colorida (ex.: roxo = Épico)
- Ícone ao lado de cada item de menu e de cada stat

**HUD de corrida**
- Bioma atual numa pílula no topo central, com ícone
- Distância numa caixa no canto superior direito
- Velocímetro em arco no canto inferior direito
- Barra de combustível com ícone e porcentagem no canto inferior esquerdo

**Mundo**
- Low-poly / blocado, cores muito saturadas, céu azul com nuvens
- Estrada reta com arcos neon (checkpoints) e cercas de madeira
- Garagem iluminada: luminárias no teto, faixas amarelas e pretas no piso, ferramentas e pneus
- Floresta: árvores grossas com copas em cubos e cipós, samambaias, flores vermelhas, pedras grandes,
  cachoeiras e paredões ao fundo, poças d'água na lama, ponte de madeira com corda sobre rio
- Moedas: douradas, grandes, com estrela, flutuando em fileira na pista

**Jipe**
- Vermelho, para-lamas e para-choques pretos, pneus grandes com cravos
- Frente: faróis redondos, 2 faroletes quadrados no para-choque, guincho com gancho vermelho
- Teto: bagageiro preto com barra de luzes, mala amarela e galão vermelho
- Traseira: estepe na porta e lanternas quadradas vermelhas

**Fora do escopo da regra "sem social" (não reproduzir):** lista de outros jogadores na corrida.

## caca-referencia/ — jogo de caça a animais que o dono mostrou (2026-12-18)

Referência de **mecânica**, não de visual: o nosso jogo mantém a identidade própria (jipe, biomas, Lançador
de Bolhas no lugar da arma real). Não copiar nomes, personagens, artes ou telas desse jogo.

- `01-tela-captura-nome-raridade-renda.png` — tela de captura: nome do bicho, raridade, tamanho, renda "+$/s",
  opção de vender e "toque para continuar".
- `02-captura-chance-1-em-12-tamanho.png` — destaque da chance do bicho ("1 em 12") e do tamanho (GRANDE).
- `03-sorteio-sorte-dados.png` — animação de sorteio antes da revelação, com o multiplicador de sorte à vista.
- `04-mira-luneta-botao-fogo.png` — mira de luneta com zoom, raridade do bicho na mira, botão FOGO grande e
  alcance máximo.
- `05-base-com-animais-e-renda.png` — base do jogador com os bichos expostos, cada um com a renda por segundo,
  barra com os bichos e dinheiro total com multiplicador. **Não reproduzir:** outros jogadores e as rendas deles
  na tela, chat e voz (regra "sem social").
- `06-arma-colorida-na-mao-barra-de-bichos.png` — a arma na mão do boneco é colorida e de fantasia (não
  realista), e a barra de baixo mostra a arma e os bichos com a renda de cada um. Para o nosso Lançador de
  Bolhas: brinquedo colorido, grande e bem visível na mão.
- `07-boneco-segurando-arma-com-duas-maos.png` — o boneco segura a arma com as duas mãos, apoiada no ombro e
  mirando para a frente (dono: "precisamos pôr a arma na mão do boneco"). O nosso Lançador de Bolhas deve ser
  segurado assim, a pé.

## 12-croqui-bases-e-inicio-da-rua.jpg — desenho do dono (2026-12-18)

Planta do começo do mapa: **5 bases (cercadinhos) em fila**, uma ao lado da outra, todas de frente para um
**pátio em funil ("início da rua")** que afunila até a **linha vermelha = largada**. Dali sai a rua que vai para a
Floresta e depois para os outros biomas. Sem praça central.

## bases/ — fase "as bases" implementada (2026-12-18)

Fotos e vídeo do teste no Studio (5 bases cheias: o jogador + 4 jogadores de teste):
- `01-bases-de-cima.jpg` e `02-bases-de-frente-funil-largada.jpg` — as 5 bases em fila, o funil e o arco LARGADA
  (comparar com o croqui `12-croqui-bases-e-inicio-da-rua.jpg`)
- `03-base-cheia-tamanhos-e-etiquetas.jpg` — cercadinho com bichos de tamanhos diferentes (Pequeno ao lado de
  Colossal) e as etiquetas "$X/s"; `19-placa-nome-e-renda.jpg` — placa da base com nome e renda total
- `04-base-do-jogador-pc.jpg` e `11-de-volta-na-base-ranking.jpg` — HUD da base: LOJA, DIÁRIA, DIRIGIR, ranking
- `05` a `07` — Loja com a câmera no jipe real; compra e pintura aparecendo no jipe na hora
- `08` a `10` — saindo da base pelo funil, distância contando só depois da largada, fim da viagem de volta à base
- `12` a `14` — tela "Enquanto você estava fora" (1h30, teto de 2 h) e coleta
- `15` a `18` — iPhone 14 e Galaxy A06 deitados (base e Loja)
- `20-streaming-camera-interna.jpg` — teste do StreamingEnabled (câmera interna seguindo o jipe)
- Vídeo (não versionado, 43 MB): `video-loja-sair-da-base-ate-a-largada-e-voltar.mp4`

## bichos-realistas/ (2026-12-18, substituído pelos monstros)
Bichos feitos por receita no próprio jogo (EditableMesh, sem asset de fora, sem licença a declarar).
- `01a` a `01d` — os 8 bichos (Normal) na primeira versão (lobo e urso foram ajustados depois)
- `02-variantes-normal-dourado-arcoiris.jpg` — Normal, Dourado e Arco-íris lado a lado
- `10`, `11` — base cheia (6 bases) e etiquetas "$X/s" pequenas, no máximo 4, sem embolar
- `20` a `24` — estrada: coelho, esquilo fugindo, raposa dourada, coelho preso na bolha, raposa andando
- `30-tela-de-captura-coelho.jpg` — tela de captura com a malha no ViewportFrame
- Vídeos (não versionados): `video-captura-coelho.mp4`, `video-raposa-andando-estrada.mp4` (scratchpad do agente)

## monstros/ (2026-12-18, "Dirija por Tudo e Capture Monstros")
Os 8 monstros da Floresta, feitos por receita no próprio jogo (EditableMesh): **nenhum asset de fora, nada a licenciar**.
- `01` — Brotinho, Cogumelito, Corujão Sombrio e Musgão · `02` — Javacacto, Raposa-Lume, Lobo Cristal e Golem Ancião
- `03` — Golem Ancião de frente (olhos e runas Neon) · `04` — Normal, Dourado e Arco-íris (Raposa-Lume, Corujão, Musgão)
- `05` — tamanhos Pequeno, Normal, Grande, Gigante e Colossal (Cogumelito, escala do cercado)
- `10`, `11`, `12` — base cheia com etiquetas pequenas sem embolar, título "E CAPTURE MONSTROS", cercado de perto
- `20`, `21` — estrada: "MONSTRO PERTO: Brotinho" e Brotinho preso na bolha · `30` — tela de captura
- Vídeos (não versionados, scratchpad do agente): `video-monstro-estrada-captura.mp4`, `video-cercado-monstros.mp4`
