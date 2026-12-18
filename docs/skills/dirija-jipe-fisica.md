# Skill "dirija-jipe-fisica" (cópia versionada)

> Criada no Roblox Studio (aba Skills → Personal) em 2026-12-18. Esta cópia fica no repositório para
> histórico e para outros agentes. Se mudar a física do jipe, atualize as duas.

Regras e armadilhas da física do jipe: ver o conteúdo completo da skill no Studio. Resumo:

- A frente do jipe é o **+Z do chassi**; o `LookVector` é o −Z. O assento gira 180° para o motorista olhar a estrada.
- Por roda: chassi ─ Prismatic vertical + Spring ─ Hub (massa 2) ─ Hinge motor ─ Roller (esfera que colide) ─ pneu visual.
- Direção gira o Attachment0 da Prismatic no próprio X (para cima). D = ângulo negativo = direita.
- Mola: `k = carga/sag`, `FreeLength = springTop + sag`, amortecimento `2·ζ·√(k·m)`; a carga inclui `driverMass`.
- Lastro baixo (massa 30), AlignOrientation só como ajudante, motor 14000 com aceleração limitada a 50 rad/s².
- Nunca ligar peça muito leve a roda pesada (proporção máx. ~1:10). Roda que colide é esfera, sem quique.
- O dono da física é o cliente: meça suspensão no contexto Client.
- Teste: `StartRun`/`EndRun` no cliente, `DebugThrottle`/`DebugSteer` no servidor, vídeo com W/A/D.

## No ar (2026-12-18, manobras)

- O chassi ganha `AirAttachment`, `AirLift` (VectorForce, mundo, no centro de massa) e `AirSpin` (AngularVelocity no
  referencial do chassi), criados **desligados** pelo servidor (`RunManager.buildCar`). Quem liga é o cliente do
  motorista (`StarterPlayerScripts/AirControl`), dono da física.
- Flutua com 2+ rodas no ar subindo > 3 studs/s (saída de rampa) ou 4 rodas no ar por 0,08 s; para com 3 rodas no
  chão ou 2 sem subir. Força = 90% do peso de jipe + rodas + boneco (`TripConfig.Stunts.air.liftFraction`).
- No ar o `Upright` é desligado e o `AirSpin` nivela (5 rad/s por rad, teto 4 rad/s); ré segurada 0,25 s = mortal
  para trás, virar segurado = pião. No chão nada disso age: suspensão, motor e direção não mudaram.
- Rampa: larga (12) e de ~18°. Estreita e de 24° = a última roda dá tranco de lado e o jipe nível 1 capota.
- O servidor só lê a física para pagar (raycast das rodas, rotação acumulada); nunca confia no cliente.
