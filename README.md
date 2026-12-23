# Experiment 404 – Laboratório 404

Terror cooperativo de investigação e extração para Roblox. Primeira pessoa, até 6 jogadores por missão.

## Autoria e uso de IA

Projeto de Vinicius. **Foi usada inteligência artificial no desenvolvimento**, no código, nos testes e na documentação, com direção, decisões e testes de jogo do autor.

## Documentos

- [Especificação](docs/ESPECIFICACAO.md): o que o jogo deve ser.
- [Análise técnica](docs/ANALISE_TECNICA.md): arquitetura, riscos e critérios de conclusão das etapas.
- [Progresso](docs/PROGRESSO.md): o que está pronto e o que falta.
- [Publicação privada](docs/PUBLICACAO.md): como publicar para testar com outras pessoas.

## Abrir o jogo

| De onde | O que abre |
|---|---|
| `build/Laboratorio.rbxl` | O laboratório, com um mapa novo a cada F5 |
| `build/Experiment404.rbxl` | O jogo principal, que começa na base |
| Roblox Studio, em *Arquivo > Abrir da Roblox* | A cópia salva na conta, com o nome `Experiment 404` |

Em `Laboratorio.rbxl`, o editor mostra uma amostra de mapa, vista de cima e sem teto (`tools/map/Preview.luau`). Ao apertar F5 ela é apagada e outro mapa é sorteado. Nos outros dois, o mapa só existe durante o jogo, e o editor mostra apenas a área de treino.

Abra com dois cliques ou, na raiz do projeto, com `.\tools\open-game.ps1 -Place Laboratorio` (ou `-Place Experiment404`). A pasta `build` tem sempre a última versão montada. **A cópia na conta é uma foto do dia em que foi salva:** para atualizá-la, abra `build/Experiment404.rbxl`, use *Arquivo > Salvar na Roblox como* e escolha a experiência `Experiment 404`. Salvar não publica: a experiência continua privada.

## Montar e abrir no Studio

1. Monte o arquivo do jogo, na raiz do projeto:

   ```powershell
   .tools\rojo\rojo.exe build default.project.json -o build\Experiment404.rbxl
   ```

   Se `assets` ainda não tiver os arquivos `.rbxm`, gere-os antes com `.tools\lune\lune.exe run tools/build-assets`.

2. Abra `build/Experiment404.rbxl` no Roblox Studio e aperte **F5**.

Para entrar direto no laboratório, abra `build/Laboratorio.rbxl`, uma cópia que já começa como servidor de missão. O mapa é sorteado a cada F5. `tools/check.sh` gera os dois arquivos. **Publique sempre o `Experiment404.rbxl`.**

| Ação | PC | Controle | Toque |
|---|---|---|---|
| Andar | WASD | Analógico | Direcional na tela |
| Olhar | Mouse | Analógico direito | Arrastar na tela |
| Correr (segurar) | Shift | L3 | Botão CORRER |
| Pular | Espaço | A | Botão de pulo |
| Interagir | E (segurar quando pedido) | X | Tocar no aviso |
| Fechar uma tela | E ou o botão Fechar | B | Botão Fechar |
| Escolher espaço | 1 a 5 ou roda do mouse | L1 e R1 | Tocar no espaço |
| Usar item ou disparar | Clique | R2 | Botão USAR ou DISPARAR |
| Recarregar | R | Y | Botão RECARREGAR |
| Ligar a lanterna | F | Direcional para cima | Botão LANTERNA |
| Largar item | G | B | Botão LARGAR |
| Pedir ajuda, derrubado | H | Direcional para baixo | Botão AJUDA |
| Trocar de colega, como espectador | Clique | R1 | Botão PRÓXIMO |

O código-fonte é a pasta `src`. **Alterações feitas nos scripts dentro do Studio se perdem** na próxima montagem.

### Como se joga uma missão

1. Na base, use o **Painel de missões** (recepção ou sala de comando), crie um grupo, escolha a missão e o tamanho e inicie. Quem entra no grupo confirma que está pronto.
2. A missão começa sem energia: religue o gerador.
3. Cumpra os objetivos principais, no canto da tela. Os secundários são opcionais.
4. Chame a retirada no painel da sala de extração. O alarme dura 60 segundos; ao fim, embarca quem estiver na sala.
5. Depois dos resultados, todos voltam à base.

No Studio, a missão roda no mesmo servidor, porque o teletransporte só funciona no jogo publicado: a base some durante a partida e volta no fim.

### Criaturas

O EX-001, o Observador, só percebe quem se mexe. É mais rápido que quem anda e mais lento que quem corre. Os valores dele (velocidades, visão, desconfiança, dano) ficam em `ExperimentConfig.luau`; os alcances dos ruídos, em `NoiseConfig.luau`.

- `Rules/AIBrain.luau` decide, a partir do que a criatura percebe: é puro e testado fora do Studio.
- `AI/ExperimentAgent.luau` monta a percepção, anda, abre portas e causa dano.
- `ExperimentService` faz as criaturas surgirem na missão e as conduz no mesmo laço.
- Para fazer barulho, chame `NoiseService.emit(posição, tipo)`.

No Studio, o atributo **StudioExperiments** de `ServerScriptService` liga ou desliga as criaturas da missão.

### Combate e equipamentos

| Item | Espaço | O que faz |
|---|---|---|
| Pistola de contenção | Arma | Atordoa; seguido, cada atordoamento dura menos |
| Rifle experimental | Arma | Causa dano; no olho, o dobro. Deixa mais lento |
| Lanterna | Defesa | Ilumina, com bateria que recarrega apagada. Todos começam com uma |
| Detector de movimento | Defesa | Na mão, mostra quem se mexe a até 60 studs |
| Escudo portátil | Defesa | Na mão, segura três golpes de frente |
| Dispositivo de distração | Consumível | Lançado, atrai as criaturas por 10 segundos |
| Carga de contenção, célula do rifle | Consumível | Gastas para recarregar |

Os números ficam em `WeaponConfig.luau` e `EquipmentConfig.luau`; a carga inicial e o peso, em `ItemConfig.luau`; quantos aparecem no mapa, em `GenerationConfig.luau`; o que cada um leva no começo, em `MissionConfig.StartingItems`.

- `CombatService` recebe só a direção da mira e decide o resto. `Rules/CombatRules.luau` tem o cálculo do que o disparo acerta, testado fora do Studio.
- `DefenseService.strike` aplica os golpes das criaturas, e é onde o escudo age. Uma criatura nunca deve chamar `CharacterService.damage` direto.
- `InventoryService.Changed` avisa quando muda o inventário ou o item na mão.
- **Nova arma:** acrescente-a em `ItemConfig` e `WeaponConfig` com o mesmo nome e crie o modelo, com uma peça `Muzzle` na ponta.
- **Novo efeito ao usar um item:** `InventoryService.registerEffect`, no `Init` de um serviço.

### Derrubado, socorro e espectador

Na missão, um golpe fatal derruba em vez de matar. O derrubado rasteja, sem usar armas nem acionar nada, e as criaturas perdem o interesse nele.

- **Socorro:** um colega segura **E** por 5 segundos e gasta um kit de revivificação, o dele ou o do derrubado. O tempo de espera para enquanto isso.
- **Sem ninguém de pé:** o derrubado pode usar o próprio kit. Quem parte sozinho já leva um.
- **Tempo:** 60 segundos na primeira queda, 45 na segunda e 30 na terceira. Depois, ou se o tempo acabar, o jogador é eliminado, larga tudo e passa a acompanhar os colegas.
- **Fim da missão:** se ninguém mais puder se levantar, a missão fracassa em 4 segundos. A retirada não espera por eliminados, e quem estiver derrubado dentro da sala embarca.

Na base, morrer continua levando ao renascimento comum. Os números ficam em `LifeConfig.luau`.

- `LifeService` guarda o estado de cada um por UserId: sair e voltar não devolve quedas. `Rules/LifeRules.luau` tem as regras, testadas fora do Studio.
- O estado é publicado nos atributos `LifeState` e `BleedLeft` do Player; no cliente, leia-o por `Core/Life.luau`.
- Todo dano deve passar por `CharacterService.damage`: é ele que decide entre ferir, derrubar e matar.

### Base ou missão

O mesmo arquivo serve aos dois tipos de servidor. No Studio, escolha o papel em `ServerScriptService`, atributo **StudioServerRole**: `Lobby` ou `Mission`. O valor padrão fica em `default.project.json`. No jogo publicado o atributo é ignorado: servidores reservados são missões, e os demais são a base.

### Escolher o mapa

No Studio, dois atributos de `ServerScriptService` valem para o servidor de missão:

- **StudioMapSeed:** a semente. A mesma semente dá sempre o mesmo mapa; `0` sorteia.
- **StudioMapSize:** `Small`, `Medium`, `Large` ou `Fixed`, a planta fixa com todos os módulos.

A semente em uso aparece no Output e no atributo `MapSeed` de `ReplicatedStorage.SessionState`. Para desenhar um mapa no terminal, sem abrir o Studio:

```powershell
.tools\lune\lune.exe run tools/show-map 404 Medium
```

No Studio, também é possível escolher a missão de quem já começa no laboratório: atributo **StudioMission** (`BiologicalRecovery`, `ContainmentFailure` ou `Investigation`).

## Estrutura

| Pasta | No jogo | Conteúdo |
|---|---|---|
| `src/shared/Configurations` | ReplicatedStorage/Configurations | Valores ajustáveis |
| `src/shared/Shared` | ReplicatedStorage/Shared | Contratos entre cliente e servidor: remotes e atributos |
| `src/shared/Modules` | ReplicatedStorage/Modules | Módulos reutilizáveis |
| `src/server` | ServerScriptService | `Main`, `Core` (rede e papel do servidor), `Services` e `Rules` (regras puras) |
| `src/client` | StarterPlayerScripts/ClientController | Inicialização, `Core` (rede e sessão), `Controllers` e `UI` |
| `src/character` | StarterCharacterScripts | Desliga a regeneração automática de vida do Roblox |
| `assets` | Workspace/Lobby e ReplicatedStorage/Assets | Modelos gerados por `tools/map`; não edite à mão |
| `tests`, `tools` | – | Testes, ferramentas e gerador do cenário |

### Inicialização

1. `Main` lista os serviços. `Lifecycle` roda todos os `Init`, em ordem, e depois os `Start`.
2. `SessionService` marca `ServerReady` em `ReplicatedStorage.SessionState`.
3. O cliente espera essa marca, inicia seus controladores e envia `ClientReady`.

**Novo serviço:** crie o módulo em `src/server/Services` com `Init` e, se precisar, `Start`, e acrescente uma linha em `Main.server.luau`. O `Init` não pode ter espera (`task.wait`, `WaitForChild`).

### Comunicação

**Novo remote:** declare-o em `src/shared/Shared/RemoteDefinitions.luau`.

```lua
BuyItem = {
	Kind = "Request",
	Args = { Validate.string(30) },
	Rate = { Max = 4, Seconds = 1 },
},
```

No servidor, registre o tratador no `Init` de um serviço:

```lua
Network.onRequest("BuyItem", function(player, itemId)
	return ShopRules.buy(player, itemId)
end)
```

No cliente, `Network.request("BuyItem", "Flashlight")` retorna `true, ...` ou `false, motivo`. O motivo é `RateLimited`, `InvalidArguments` ou `ServerError`.

A rede confere formato e frequência. **As regras do jogo são responsabilidade do serviço**, que nunca deve aceitar do cliente preço, dano, saldo ou resultado.

### Personagem

O `CharacterService` é o único dono de vida, energia, contaminação, velocidade e posição. O cliente só informa se quer correr. Os valores saem em atributos do `Player` (`Health`, `Energy`, `EnergyLimit`, `Contamination`, `IsSprinting`, `IsExhausted`), que o HUD lê.

Os outros serviços usam as funções dele:

| Função | Uso |
|---|---|
| `damage`, `heal` | Vida |
| `addContamination` | Contamina; com valor negativo, trata |
| `setModifier(player, stat, source, multiplier)` | Efeito temporário em `Speed`, `EnergyDrain` ou `EnergyRegen`; `nil` o retira |
| `teleport` | Move o personagem |

**Não mova personagens mudando o `CFrame` direto.** O servidor confere o deslocamento de todos e traria o personagem de volta.

**Região contaminada ou de tratamento:** marque uma peça sem colisão com a tag `ContaminationZone` e defina o atributo `ContaminationPerSecond` (negativo trata).

Os valores ficam em `CharacterConfig.luau`, a câmera em `CameraConfig.luau` e os textos em `Texts.luau`.

### Interações

Todo objeto com a tag `Interactable` precisa do atributo `InteractionType` e de uma peça filha `PromptAnchor`, onde fica o aviso. O `InteractionService` confere vida, distância, paredes, tempo segurado e frequência antes de chamar o serviço do tipo.

| Tipo | Atributos | Serviço |
|---|---|---|
| `Door` | `Label`, `Open`, `Locked`, `Channel` (opcional); também a tag `Door` | `DoorService` |
| `Button` | `Label`, `Channel`, `HoldSeconds` (opcional) | `ButtonService` |
| `Item` | `ItemId` | `PickupService` |

- **Botão e mecanismo:** o botão dispara `ButtonService.Activated` com o nome do canal. Todas as portas com o mesmo `Channel` reagem. Novos mecanismos, como geradores, escutam o mesmo sinal.
- **Novo tipo:** acrescente-o em `InteractionConfig.Types` e chame `InteractionService.registerHandler` no `Init` do serviço.
- **Novo item:** acrescente-o em `ItemConfig` e crie o modelo em `tools/map/Items.luau`. `tools/check.sh` acusa se faltar um dos dois.
- **Item no mapa:** uma peça com a tag `ItemSpawn` e o atributo `ItemId`.

### Módulos do mapa

O Complexo Biológico tem 15 módulos em uma grade de 24 studs. Cada um existe em dois lugares:

- `src/server/Rules/ModuleCatalog.luau`: nome, tamanho, categoria e conectores.
- `tools/map/Modules.luau`: o conteúdo. Paredes, piso, teto e vãos saem do catálogo.

`LayoutRules` descobre as ligações de uma planta e acusa sobreposição ou sala isolada. `MapAssembler` a constrói, com porta entre sala e corredor, passagem disfarçada para a sala secreta e vãos sem vizinho selados. 

### Geração dos mapas

1. `LayoutGenerator` sorteia a planta: corredores, extração na abertura mais distante, salas obrigatórias e as demais. Depois retira corredores sem saída.
2. `MapAssembler` constrói a planta.
3. `ContentRules` distribui itens, amostras, criaturas e contaminação.
4. `NavigationCheck` confere os caminhos com o navegador do Roblox.
5. Só então os personagens são criados. Um mapa reprovado é trocado pelo da semente seguinte; depois de três reprovações, entra a planta fixa (`FixedLayout`).

Tamanhos, quantidades e distâncias mínimas ficam em `GenerationConfig.luau`. Quantas vezes cada sala aparece, e quais são obrigatórias, em `ModuleCatalog.luau`.

**Use sempre `NavigationAgent` para calcular caminhos.** Com um raio maior, algumas portas abertas são recusadas conforme a posição no mapa.

Qualquer mudança no catálogo, nos pesos ou no gerador muda os mapas de todas as sementes. O teste da semente 404 avisa quando isso acontece; se for de propósito, atualize a assinatura em `tests/generation.luau` e em `tests/ingame/Stage05.luau`.

| Tag nos módulos | Para quê |
|---|---|
| `ResourcePoint` | Onde pode haver um item |
| `ObjectivePoint` | Onde pode haver um objetivo (atributo `Kind`) |
| `ExperimentPoint` | Onde um experimento pode surgir |
| `LightFixture` | Luminária: `Mode` (`Steady`, `Flicker`, `Off`) e `Powered` |

**Novo módulo:** acrescente-o ao catálogo e crie o conteúdo. `tools/check.sh` reprova o módulo se houver passagem obstruída, saída para fora do mapa, falta de piso ou teto, ponto inacessível, peça fora dos limites ou peças demais.

A iluminação geral da base e da missão fica em `AmbienceConfig.luau`.

### Cenário

`tools/map/Kit.luau` tem as peças prontas: parede com vãos, porta, painel, mesa e ponto de item. `tools/check.sh` gera os modelos de novo a cada execução; para gerar só eles:

```powershell
.tools\lune\lune.exe run tools/build-assets
```

## Testes

No Git Bash, na raiz do projeto. Monta o jogo, checa tipos e roda os testes que não precisam do Studio:

```bash
bash tools/check.sh
```

Depois, dentro do jogo. Abre o Studio, testa sozinho, fecha e mostra o relatório:

```powershell
.\tools\studio-test.ps1 lobby
```

```powershell
.\tools\studio-test.ps1 mission
```

As criaturas e o combate, na planta fixa:

```powershell
.\tools\studio-test.ps1 creature -TimeoutSeconds 560
```

```powershell
.\tools\studio-test.ps1 combat -TimeoutSeconds 400
```

Com jogadores de verdade, cada um em sua janela. Dois já pesam em um PC com 8 GB de memória; feche outras janelas do Studio antes:

```powershell
.\tools\studio-test.ps1 multi -Players 2 -TimeoutSeconds 570
```

Derrubado, socorro e espectador, sozinho e com dois jogadores:

```powershell
.\tools\studio-test.ps1 solo -TimeoutSeconds 540
```

```powershell
.\tools\studio-test.ps1 life -Players 2 -TimeoutSeconds 580
```

```powershell
.\tools\studio-test.ps1 generation -TimeoutSeconds 540
```

O ciclo completo, da base às três missões e de volta, leva de 4 a 8 minutos:

```powershell
.\tools\studio-test.ps1 flow -TimeoutSeconds 590
```

Com três projetos testando no Studio ao mesmo tempo, um PC de 8 GB fica sem memória e os testes travam ou falham sem motivo. Rode um de cada vez.

Depois de mexer na geração, confira mil sementes, o que leva cerca de meio minuto (`check.sh` confere só 150):

```powershell
.tools\lune\lune.exe run tests/generation 1000
```

Os números de desempenho só valem com a janela do Studio na frente; `-Focus` a mantém lá:

```powershell
.\tools\studio-test.ps1 mission -Focus
```

Para conferir o visual, `tour` para 12 segundos em cada sala do laboratório, e `preview` para em três pontos, 45 segundos em cada, na base. `creaturetour` mostra a criatura; `combattour`, cada arma e equipamento na mão; e `lifetour`, com dois jogadores, o derrubado e o espectador:

```powershell
.\tools\studio-test.ps1 tour
```

Evite usar o PC durante os testes: tirar o foco da janela solta a corrida. Uma falha só é repetida quando houve perda de foco ou travada, e a repetição aparece no relatório.

Se o PowerShell recusar o script, rode-o com `powershell -ExecutionPolicy RemoteSigned -File` na frente.

## Ferramentas

Ficam em `.tools`, fora do Git. Em outro computador, baixe e extraia:

| Pasta | Origem | Versão |
|---|---|---|
| `.tools/rojo` | github.com/rojo-rbx/rojo | 7.8.0 |
| `.tools/lune` | github.com/lune-org/lune | 0.11.2 |
| `.tools/luau-lsp` | github.com/JohnnyMorganz/luau-lsp | 1.71.0 |
| `.tools/types/globalTypes.d.luau` | `scripts/` do repositório do luau-lsp | – |
