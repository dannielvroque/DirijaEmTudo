--[[
    BasesConfig.luau
    Bases dos jogadores e o começo do mapa (croqui do dono: docs/referencias-visuais/12-croqui-bases-e-inicio-da-rua.jpg).

    - 6 bases em fila (o croqui tinha 5; o dono passou para 6), lado a lado, todas viradas para o pátio em funil ("início da rua").
    - O funil afunila até a LARGADA (distância 0 da pista); dali a rua segue para a Floresta.
    - Cada base: cercadinho com os bichos capturados + jipe estacionado na frente (virado para o
      funil) + placa grande com o nome e a renda total $/s.
    - Um jogador por base; ao sair, a base volta a ficar vazia (neutra).

    Coordenadas: em "distância da pista" (d < 0 = atrás da largada) e lateral (x, 0 = meio da rua).
    O começo da rota é reto em +Z, então a fila de bases fica de frente para a largada.
    Mudar o tamanho, a quantidade ou o espaço entre as bases é só mexer aqui.
]]

local BasesConfig = {}

-- Jogadores por servidor = quantidade de bases. (Players.MaxPlayers só muda nas configurações do
-- jogo: serverSize do place = 6, ajustado pelo Open Cloud em 2026-12-18. O código aguenta mais gente: quem
-- passa do limite fica sem base, nasce no funil e vê o aviso.)
BasesConfig.Count = 6 -- dono, 2026-12-18: servidor de 6 (serverSize do place = 6, ajustado pelo Open Cloud)

-- Medidas de cada base (studs): largura (x) e profundidade (ao longo da pista)
BasesConfig.Width = 40
BasesConfig.Depth = 46
BasesConfig.Gap = 6                 -- espaço entre duas bases vizinhas (sebe baixa)

-- Frente da fila de bases (a borda virada para o funil), em distância da pista
BasesConfig.RowFront = -150

-- Funil: da frente da fila (largo) até a largada (a largura da rua). Cercas nas bordas inclinadas.
BasesConfig.Funnel = {
    roadHalf = 14,                  -- meia largura da rua na largada (TrackLayout.ROAD_WIDTH / 2)
    margin = 8,                     -- folga além das bases mais de fora
}

-- Dentro de cada base (coordenadas locais: x = lateral, z = para a frente, rumo ao funil;
-- origem = centro da base, no chão)
BasesConfig.Pen = {
    size = Vector2.new(32, 24),     -- cercadinho (x, z)
    center = Vector2.new(0, -9),    -- fica no fundo da base
    fenceHeight = 2.6,
}
BasesConfig.Parking = Vector3.new(0, 0, 15)   -- onde o jipe fica estacionado (virado para o funil)
BasesConfig.Spawn = Vector3.new(-9, 0, 15)    -- onde o jogador nasce (ao lado do jipe)
BasesConfig.Sign = {
    center = Vector3.new(0, 0, -21.5),        -- atrás do cercadinho, de frente para o funil
    size = Vector2.new(22, 7),                -- placa grande (largura, altura)
    height = 13,                              -- altura do meio da placa (acima dos bichos Colossais)
}

-- Cores de cada base (borda/placa), em ordem; base vazia usa a cor neutra
BasesConfig.Colors = {
    Color3.fromRGB(235, 70, 70),
    Color3.fromRGB(255, 170, 35),
    Color3.fromRGB(70, 200, 90),
    Color3.fromRGB(55, 150, 245),
    Color3.fromRGB(170, 90, 235),
    Color3.fromRGB(255, 120, 200),
}
BasesConfig.NeutralColor = Color3.fromRGB(140, 146, 160)

-- ==================== BICHOS EXPOSTOS (desempenho) ====================
-- Cada combinação bicho+variante+tamanho aparece uma vez no cercado (repetidos viram "x2", "x3").
-- Só os de MAIOR renda aparecem; o resto continua contando na renda, mas não é desenhado.
-- 12 por base × 6 bases = no máximo 72 bichos (~840 peças) com o servidor cheio.
BasesConfig.MaxShownAnimals = 12

-- Cliente (BaseView): bichos passeiam só perto da câmera; longe ficam parados. Durante a viagem,
-- longe das bases, os bichos nem são desenhados.
BasesConfig.AnimateRadius = 110     -- studs da câmera até o cercado para os bichos andarem
BasesConfig.HideRadius = 420        -- além disso (estrada adentro) os bichos das bases somem
BasesConfig.LabelMaxDistance = 36   -- etiqueta "$X/s" em cima de cada bicho (só de perto: muitas poluem)
-- Etiquetas sem embolar (dono, foto e600): no máximo LabelMaxShown, as dos bichos mais perto do jogador
-- primeiro; uma etiqueta que encostaria em outra na tela, ou em cima da barra de dinheiro e dos botões, some.
BasesConfig.LabelMaxShown = 4
BasesConfig.LabelTopMargin = 84     -- pixels do topo da tela livres de etiqueta (barra de dinheiro)
BasesConfig.LabelSize = Vector2.new(112, 30) -- tamanho da etiqueta em pixels
-- No cercado os bichos ficam maiores que na estrada (todos na mesma proporção): assim o Colossal
-- fica enorme ao lado do Pequeno, como na referência do dono
BasesConfig.PenAnimalScale = 1.7
BasesConfig.SignMaxDistance = 260   -- placa com nome e renda (SurfaceGui)
-- Jipes estacionados longe da câmera perdem as miudezas (peças menores que JeepDetailSize: ~35% do
-- jipe): de longe não fazem diferença e economizam desenho no celular
BasesConfig.JeepDetailRadius = 90
BasesConfig.JeepDetailSize = 1.2

-- ==================== RENDA COM O JOGO FECHADO ====================
-- Ao voltar, o jogador recebe a renda do tempo fora (calculada no servidor pelo os.time salvo).
BasesConfig.Offline = {
    maxSeconds = 2 * 60 * 60,       -- até 2 horas
    rate = 0.25,                    -- a 25% da renda por segundo (50% dava quase metade do jipe numa volta)
    minSeconds = 60,                -- menos que isso não mostra a tela
}

-- ==================== CONTAS (servidor e cliente usam as mesmas) ====================

-- Meia largura da fila de bases
function BasesConfig.RowHalf()
    return (BasesConfig.Count * BasesConfig.Width + (BasesConfig.Count - 1) * BasesConfig.Gap) / 2
end

-- Fundo da fila (distância da pista)
function BasesConfig.RowBack()
    return BasesConfig.RowFront - BasesConfig.Depth
end

-- Lateral do centro da base `index` (1 = um lado, Count = o outro)
function BasesConfig.LateralOf(index)
    return -BasesConfig.RowHalf() + BasesConfig.Width / 2 + (index - 1) * (BasesConfig.Width + BasesConfig.Gap)
end

-- Meia largura do funil numa distância da pista (só vale entre RowFront e 0)
function BasesConfig.FunnelHalf(distance)
    local wide = BasesConfig.RowHalf() + BasesConfig.Funnel.margin
    local t = math.clamp(distance / BasesConfig.RowFront, 0, 1) -- 0 na largada, 1 na frente das bases
    return BasesConfig.Funnel.roadHalf + (wide - BasesConfig.Funnel.roadHalf) * t
end

return BasesConfig
