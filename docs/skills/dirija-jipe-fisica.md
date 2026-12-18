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
