# Como Configurar no Roblox Studio

Guia passo a passo para importar os scripts do projeto no Roblox Studio.

---

## 1. Criar o Projeto

1. Abra o **Roblox Studio**
2. Clique em **New** → **Baseplate**
3. Salve como **"Dirija em Tudo"**

---

## 2. Criar a Estrutura de Pastas

No painel **Explorer** (lado direito), crie:

### ReplicatedStorage
```
ReplicatedStorage/
├── Config/          (Folder)
│   ├── BiomesConfig  (ModuleScript)
│   ├── PartsConfig   (ModuleScript)
│   ├── ShopConfig    (ModuleScript)
│   └── EventsConfig  (ModuleScript)
├── Shared/          (Folder)
│   ├── Remotes       (ModuleScript)
│   ├── Utils         (ModuleScript)
│   ├── VehicleBuilder(ModuleScript)
│   └── PartFactory   (ModuleScript)
└── Remotes/         (Folder - criada automaticamente pelo Remotes.lua)
```

### ServerScriptService
```
ServerScriptService/
├── GameInit          (Script — NÃO ModuleScript!)
├── DataManager       (ModuleScript)
└── GarageManager     (ModuleScript)
```

### StarterPlayerScripts
```
StarterPlayer/
└── StarterPlayerScripts/
    └── BuildController (LocalScript)
```

### StarterGui
```
StarterGui/
└── GarageUI          (LocalScript)
```

---

## 3. Importar os Scripts

Para cada arquivo `.lua` na pasta `src/` do projeto:

1. Clique com botão direito no local correto do Explorer
2. **Insert Object** → tipo correto (ver tabela abaixo)
3. Renomeie para o nome do arquivo (sem .lua)
4. Abra o arquivo `.lua` do projeto (C:\Projetos\DirijaEmTudo\src\...)
5. Copie todo o conteúdo
6. Cole no script do Roblox Studio

### Tabela de Tipos

| Arquivo | Local no Explorer | Tipo |
|---|---|---|
| `config/BiomesConfig.lua` | ReplicatedStorage/Config | **ModuleScript** |
| `config/PartsConfig.lua` | ReplicatedStorage/Config | **ModuleScript** |
| `config/ShopConfig.lua` | ReplicatedStorage/Config | **ModuleScript** |
| `config/EventsConfig.lua` | ReplicatedStorage/Config | **ModuleScript** |
| `shared/Remotes.lua` | ReplicatedStorage/Shared | **ModuleScript** |
| `shared/Utils.lua` | ReplicatedStorage/Shared | **ModuleScript** |
| `shared/VehicleBuilder.lua` | ReplicatedStorage/Shared | **ModuleScript** |
| `shared/PartFactory.lua` | ReplicatedStorage/Shared | **ModuleScript** |
| `server/GameInit.lua` | ServerScriptService | **Script** (normal!) |
| `server/DataManager.lua` | ServerScriptService | **ModuleScript** |
| `server/GarageManager.lua` | ServerScriptService | **ModuleScript** |
| `client/BuildController.lua` | StarterPlayerScripts | **LocalScript** |
| `client/GarageUI.lua` | StarterGui | **LocalScript** |

> **IMPORTANTE**: GameInit é um **Script** (não Module!), pois precisa rodar automaticamente.
> BuildController e GarageUI são **LocalScripts**, pois rodam no cliente.
> Todo o resto é **ModuleScript**.

---

## 4. Configurar o Workspace

### Área da Garagem
1. No Workspace, crie uma **Folder** chamada `Garages`
2. Crie uma **Part** (Baseplate) para o chão da garagem:
   - Size: 40, 1, 64 (20 studs largura x 32 studs comprimento do grid)
   - Position: 0, 0, 0
   - Material: SmoothPlastic
   - Color: cinza escuro (40, 40, 50)
   - Anchored: true
   - Name: "GarageFloor"

### Grid Visual (opcional mas recomendado)
Para ajudar o jogador a ver onde colocar peças:
1. Adicione uma **Texture** no GarageFloor
2. Use uma textura de grid quadriculado
3. Scale: 2, 2 (para bater com GRID_SIZE = 2)

### Iluminação
1. Em **Lighting**:
   - Ambient: 150, 150, 160
   - Brightness: 2
   - ClockTime: 14 (tarde)
2. Adicione um **Atmosphere**:
   - Density: 0.3
   - Color: 200, 220, 255

---

## 5. Configurar Game Passes (quando pronto para monetizar)

1. Vá ao **Roblox Creator Dashboard** (create.roblox.com)
2. Selecione seu jogo
3. Em **Monetization** → **Game Passes**, crie cada um:
   - 2x Velocidade (99 Robux)
   - 2x Combustível (99 Robux)
   - 2x Moedas (149 Robux)
   - VIP (249 Robux)
   - Modo Noturno (49 Robux)
   - Auto-coletar (79 Robux)
4. Copie os IDs gerados
5. Substitua os `gamePassId = 0` em `ShopConfig.lua` pelos IDs reais

6. Em **Monetization** → **Developer Products**, crie:
   - +500 Moedas (49 Robux)
   - +2.000 Moedas (149 Robux)
   - +5.000 Moedas (299 Robux)
   - Reviver (29 Robux)
   - Caixa Rara (99 Robux)
7. Substitua os `productId = 0` em `ShopConfig.lua` pelos IDs reais

---

## 6. Testar

1. Clique em **Play** (F5) no Roblox Studio
2. Verifique o **Output** (View → Output) por mensagens:
   - `[GameInit] Dirija em Tudo v1.0 inicializado!`
   - `[GameInit] Jogador conectado: ...`
3. A GarageUI deve aparecer com hotbar de peças
4. Selecione uma peça e clique no grid para colocar

### Checklist de Teste
- [ ] GarageUI aparece com tabs de categorias
- [ ] Peças aparecem na hotbar ao clicar nas tabs
- [ ] Ghost preview aparece ao selecionar peça
- [ ] Peça é colocada ao clicar no grid
- [ ] Stats atualizam quando peça é adicionada
- [ ] Rotação funciona com R/T
- [ ] Limpar funciona com C
- [ ] Moedas aparecem no topo
- [ ] Output não mostra erros vermelhos

---

## Dúvidas Frequentes

**P: Posso usar Rojo para sincronizar os scripts automaticamente?**
R: Sim! Rojo é ideal para manter os scripts em sincronia. Configurar isso é o próximo passo quando o projeto crescer.

**P: Os dados salvam de verdade?**
R: Em modo Studio (Play), o DataStore funciona em modo simulado. Os dados reais só persistem quando o jogo está publicado no Roblox.

**P: Como adicionar uma peça nova?**
R: Adicione uma entrada em `PartsConfig.lua` na categoria certa. O jogo carrega automaticamente.
