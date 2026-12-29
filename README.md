# Experiment 404 – Laboratório 404

Terror cooperativo de investigação e extração para Roblox. Primeira pessoa, até 6 jogadores por missão.

## Autoria e uso de IA

Projeto de Vinicius. **Foi usada inteligência artificial no desenvolvimento**, no código, nos testes e na documentação, com direção, decisões e testes de jogo do autor.

## Documentos

- [Especificação](docs/ESPECIFICACAO.md): o que o jogo deve ser.
- [Análise técnica](docs/ANALISE_TECNICA.md): arquitetura, riscos e critérios de conclusão das etapas.
- [Progresso](docs/PROGRESSO.md): o que está pronto e o que falta.
- [Guia de testes](docs/GUIA_DE_TESTE.md): o que mudou na última etapa, como jogar e o que conferir.
- [Publicação privada](docs/PUBLICACAO.md): como publicar para testar com outras pessoas.
- [Créditos](CREDITOS.md): obras de outros autores usadas no jogo.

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
| Correr (segurar, ou alternar nas opções) | Shift | L3 | Botão CORRER |
| Pular | Espaço | A | Botão de pulo |
| Interagir | E (segurar quando pedido) | X | Tocar no aviso |
| Fechar uma tela | E ou o botão Fechar | B | Botão Fechar |
| Escolher espaço | 1 a 5 ou roda do mouse | L1 e R1 | Tocar no espaço |
| Usar item ou disparar | Clique | R2 | Botão USAR ou DISPARAR |
| Recarregar | R | Y | Botão RECARREGAR |
| Ligar a lanterna | F | Direcional para cima | Botão LANTERNA |
| Largar item | G | B | Botão LARGAR |
| Usar a habilidade da classe | Q | L2 | Botão HABILIDADE |
| Sinalizar para a equipe | T ou botão do meio do mouse | Direcional para a direita | Botão SINALIZAR |
| Abrir o menu | M | Select | Botão MENU, no alto |
| Pedir ajuda, derrubado | H | Direcional para baixo | Botão AJUDA |
| Trocar de colega, como espectador | Clique | R1 | Botão PRÓXIMO |

O código-fonte é a pasta `src`. **Alterações feitas nos scripts dentro do Studio se perdem** na próxima montagem.

### Como se joga uma missão

1. No **Terminal do agente** (recepção ou preparação), desbloqueie uma classe. Os créditos iniciais pagam uma. Dá para jogar sem classe, mas sem habilidade.
   No **Balcão de equipamentos**, a tela verde do outro lado do painel, compre e escolha o que levar.
2. Na base, use o **Painel de missões** (recepção ou sala de comando), crie um grupo, escolha a missão e o tamanho e inicie. Quem entra no grupo confirma que está pronto.
3. A missão começa sem energia: religue o gerador.
4. Cumpra os objetivos principais, no canto da tela. Os secundários são opcionais.
5. Chame a retirada no painel da sala de extração. O alarme dura 60 segundos; ao fim, embarca quem estiver na sala.
6. Depois dos resultados, todos voltam à base.

No Studio, a missão roda no mesmo servidor, porque o teletransporte só funciona no jogo publicado: a base some durante a partida e volta no fim.

### Criaturas

O EX-001, o Observador, só percebe quem se mexe. É mais rápido que quem anda e mais lento que quem corre. Os valores dele (velocidades, visão, desconfiança, dano) ficam em `ExperimentConfig.luau`; os alcances dos ruídos, em `NoiseConfig.luau`.

- `Rules/AIBrain.luau` decide, a partir do que a criatura percebe: é puro e testado fora do Studio.
- `AI/ExperimentAgent.luau` monta a percepção, anda, abre portas e causa dano.
- `ExperimentService` faz as criaturas surgirem na missão e as conduz no mesmo laço.
- `Modules/ObserverPose.luau` calcula onde fica cada osso, a partir do estado, da velocidade e do tempo. O servidor o usa para saber onde estão o olho e o corpo que os disparos acertam; cada cliente, para mover o que aparece.
- `CreatureController`, no cliente, aplica os ossos. O servidor só envia a posição da raiz e os atributos `Pose`, `PoseAt` e `Hits`.
- Para fazer barulho, chame `NoiseService.emit(posição, tipo)`.

**Mudar uma postura:** edite os números em `POSTURES`, em `ObserverPose.luau`. Os testes de unidade acusam ossos esticados, cabeça mais alta que as portas, pés que escorregam e saltos entre posturas.

**Trocar a malha:** ela fica na conta do Roblox, e o jogo guarda só os endereços, em `assets/models/Observer.rbxm`.

1. Gere o arquivo com `tools/model/build_observer.py`.
2. Em um lugar vazio do Studio, use **Importar**, com a unidade em **Quadrícula** e **Manter ossos de influência zero** marcado. Salve o lugar no disco.
3. Rode `lune run tools/model/extract LUGAR.rbxl Observer assets/models/Observer.rbxm` e depois `bash tools/check.sh`, que acusa um osso faltando ou fora do lugar.

O primeiro desenho da malha trava o jogo por meio segundo; por isso o `CreatureController` o faz atrás da tela de carregamento. Os modelos em `ReplicatedStorage.Assets.Creatures` servem só para isso.

O EX-027, o Rastejante, usa a mesma máquina de estados, com o que é só dele nos campos opcionais do perfil: ouve mais longe (`HearingFactor`), segue passos (`HuntsBySound`), é mais lento no claro (`LitSpeedFactor`), viaja por dutos (`DuctSpeed`) e foge da lanterna (`Glare`).

- `Rules/DuctRules.luau` escolhe os dutos e `AI/DuctTravel.luau` conduz a viagem. Uma boca de duto é uma peça com a tag `Duct`; `Furniture.duct`, em `tools/map`, monta uma completa.
- `GlareService` diz quem o ilumina, pela direção do corpo no servidor; `Rules/GlareRules.luau`, quanto ele aguenta.
- O servidor só tem a raiz dele. O corpo é montado em cada cliente por `CrawlerPuppet`, com as peças de `tools/map/Crawler.luau` e as posturas de `Modules/CrawlerPose.luau`.
- **Nova criatura:** um perfil em `ExperimentConfig`, um modelo em `tools/map/Experiments.luau` e um cálculo de postura em `CreatureRigs.luau`.

No Studio, o atributo **StudioExperiments** de `ServerScriptService` liga ou desliga as criaturas da missão.

### Acontecimentos

| Acontecimento | O que faz | Como responder |
|---|---|---|
| Apagão | Um setor perde a energia, inclusive os corredores | Religar o gerador, ou esperar 75 s |
| Contenção violada | O EX-027 sai pelos dutos por 150 s | Reativar a contenção, usar a lanterna, não correr |
| Alarme falso | Uma sirene atrai as criaturas para uma sala | Console da segurança, ou aproveitar a distração |
| Vazamento químico | Uma sala ou corredor contamina por 60 s | Evitar o lugar; descontaminante |
| Bloqueio de segurança | Até quatro portas trancam por 50 s | Console da segurança, ou esperar |

O primeiro vem de 60 a 90 segundos depois do início; os seguintes, a cada 45 a 75. Os números ficam em `EventConfig.luau`.

- `Rules/EventRules.luau` diz o que pode acontecer: no máximo dois ao mesmo tempo, um limite de dificuldade (menor para quem joga sozinho ou com alguém derrubado) e pares proibidos. Nada começa depois de chamada a retirada.
- O bloqueio nunca prende ninguém nem fecha o caminho até corredores, gerador, segurança, contenção e extração.
- `EventService` conduz; cada acontecimento é um módulo de `src/server/Events`, com `prepare`, `warn`, `start` e `stop`. Os ativos ficam em `ReplicatedStorage.Events`.
- `PowerService.isPoweredAt(posição)` diz se um equipamento funciona ali; `isLitAt`, se há luz comum.
- **Novo acontecimento:** um item em `EventConfig`, um módulo de mesmo nome em `src/server/Events` e os textos em `Texts.Events`. O teste de eventos cobra os três.

**Testar sem esperar o sorteio**, só no Studio: durante a missão, aperte `/` e escreva no chat `/evento` seguido de `apagao`, `fuga`, `alarme`, `vazamento` ou `bloqueio`. `/evento pular` vai para a fase seguinte, e `/evento fim` encerra tudo. O atributo **StudioEvents** de `ServerScriptService` liga ou desliga os sorteios.

### Som e iluminação

Todo som toca no cliente, em reação ao que o servidor já publica.

- `Configurations/SoundConfig.luau` lista os sons: gravações, volume, alcance. `Peak` é o pico medido da gravação; com ele, `Volume` 1 é sempre um som forte.
- `Core/Audio.luau` os toca: `Audio.play(nome, lugar)` uma vez, `Audio.loop` sem parar, `Audio.fade` e `Audio.stop`. O lugar é uma peça, um ponto ou `nil`, para a interface.
- `CreatureSoundController`, `AgentSoundController`, `WorldSoundController` e `SoundscapeController` decidem o que tocar. `Modules/Tension.luau` calcula o perigo em volta.
- **Novo som:** um item em `SoundConfig` e quem o toque. O teste `tests/atmosphere` acusa um som que falta ou que sobra.
- A claridade da missão fica em `AmbienceConfig.luau` (`Lighting` e `Lamps`), e a chance de corredores queimados, em `GenerationConfig.luau`.

### Agentes

Cada jogador recebe um número, o menor livre no servidor, e a cor sai dele. Os dois aparecem no uniforme e na lista da equipe.

- `UniformService` tira as roupas do avatar, mantém rosto, cabelo e chapéu, e solda as peças do uniforme. As medidas saem do corpo de cada um, em proporção, na tabela `PIECES`.
- `Modules/AgentPose.luau` tem as posturas de rastejar, ser socorrido, socorrer e levantar; `AgentPoseController` as aplica em cada cliente, por cima da animação do Roblox.
- `ViewmodelController` mostra o item e as mãos em primeira pessoa. Onde cada mão segura cada item fica em `GripConfig.luau`: um item novo precisa de uma entrada, e o teste de unidade cobra.
- As cores ficam em `AgentConfig.luau`.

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

Os números ficam em `WeaponConfig.luau` e `EquipmentConfig.luau`; a carga inicial e o peso, em `ItemConfig.luau`; quantos aparecem no mapa, em `GenerationConfig.luau`. O que cada um leva no começo é o que escolheu na loja.

- `CombatService` recebe só a direção da mira e decide o resto. `Rules/CombatRules.luau` tem o cálculo do que o disparo acerta, testado fora do Studio.
- `DefenseService.strike` aplica os golpes das criaturas, e é onde o escudo age. Uma criatura nunca deve chamar `CharacterService.damage` direto.
- `InventoryService.Changed` avisa quando muda o inventário ou o item na mão.
- **Nova arma:** acrescente-a em `ItemConfig` e `WeaponConfig` com o mesmo nome e crie o modelo, com uma peça `Muzzle` na ponta.
- **Novo efeito ao usar um item:** `InventoryService.registerEffect`, no `Init` de um serviço.

### Classes, recompensas e progresso

| Classe | O tempo todo | Habilidade (Q) |
|---|---|---|
| Segurança | Armas mais fortes, recarga mais rápida, sofre menos dano | Segura todos os golpes por alguns segundos |
| Cientista | Reconhece criaturas à vista, ganha mais dados | Mostra criaturas e amostras através das paredes |
| Engenheiro | Aciona equipamentos mais rápido, gerador mais silencioso, baterias recarregam antes | Recarrega baterias e aciona em um terço do tempo |
| Médico | Kits curam mais, socorro mais rápido | Cura quem está por perto e trata contaminação |
| Explorador | Passos mais silenciosos, percebe itens à vista | Mostra itens e objetivos através das paredes |

Cada classe tem cinco níveis, e o último traz um efeito a mais. Subir custa créditos, dados experimentais e nível de agente. Os números ficam em `ClassConfig.luau`; as recompensas, em `EconomyConfig.luau` e `ProgressionConfig.luau`.

- `Modules/ClassStats.luau` diz o que a classe de um jogador muda. Quem calcula dano, tempo ou ruído pergunta a ele.
- `AbilityService` confere e executa as habilidades; cada uma é um módulo de `src/server/Abilities`.
- `EconomyService` anota o que cada um faz e paga no fim. `Rules/RewardRules.luau` faz a conta: o que é da equipe depende de como o jogador terminou e de quanto tempo esteve presente; o que ele fez é dele por inteiro.
- `ProfileService` carrega e salva. Todo o progresso muda por `ProfileService.change`, e o formato é conferido por `Rules/ProfileRules.luau`. **Ao mudar o formato**, aumente `ProfileConfig.Version`.
- **No Studio, o progresso fica só na memória** e some ao fechar. No jogo publicado, vai para o DataStore `Profiles`.

**Testar sem juntar recursos**, só no Studio, pelo chat: `/classe medico 5` (ou `seguranca`, `cientista`, `engenheiro`, `explorador`, com o nível de 1 a 5) troca a classe na hora, mesmo na missão; `/creditos 1000`, `/xp 500` e `/dados 10` somam ao progresso.

### Loja e equipamento

| Tipo (`Kind`) | O que é | Exemplos |
|---|---|---|
| `Equipment` | Desbloqueio permanente; o agente passa a poder levar | Pistola, rifle, escudo, detector |
| `Supply` | Unidades em estoque. Saem ao serem levadas e voltam se quem as levou embarcar com elas | Kits, cargas, distração |
| `Upgrade` | Melhoria permanente, sempre valendo | Solas de borracha, luvas isolantes |
| `Suit` | Uniforme; só aparência | Operação noturna, contenção |

Tudo custa créditos e dados ganhos em missão. Nada é vendido por Robux.

- `ShopConfig.luau` tem o catálogo e os preços. `Rules/ShopRules.luau` decide compra, estoque e o que cabe na mochila, testado fora do Studio.
- `ShopService` atende só na base. `LoadoutService` entrega o equipamento no começo da missão e devolve ao estoque o que sobrou.
- Uma melhoria multiplica uma característica de `ClassConfig.Neutral`, e `ClassStats` a soma ao que a classe faz.
- **Novo produto:** um item em `ShopConfig.Products` e na `Order`. Um uniforme precisa também das cores em `AgentConfig.Suits`.

### Menus e opções

- `UI/Screen.luau` é a base de toda tela; `UI/Layout.luau`, `Button`, `RowButton` e `Slider`, as peças.
- `MenuController` abre o menu (M); `TitleController`, a tela inicial, que não aparece para quem volta de uma missão.
- `SettingsConfig.luau` lista as opções. `Core/Preferences.luau` guarda as deste jogador e avisa quando mudam; o servidor as salva com o progresso. **Nova opção:** um item na lista, o nome em `Texts.Settings.Names` e quem a aplique.
- `ArchiveController` mostra as fichas das criaturas vistas e os documentos lidos, guardados ao fim de cada missão.
- `PingService` acha o que o jogador aponta e manda a marca à equipe. O cliente envia só a direção.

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
| `src/server` | ServerScriptService | `Main`, `Core` (rede e papel do servidor), `Services`, `AI`, `Events` e `Rules` (regras puras) |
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
| `Duct` | Boca de duto, com a frente para dentro da sala |
| `LightFixture` | Luminária: `Mode` (`Steady`, `Flicker`, `Off`), `Powered` e `Alert` (aviso de um acontecimento) |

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

O EX-027 e os acontecimentos:

```powershell
.\tools\studio-test.ps1 crawler -TimeoutSeconds 400
```

```powershell
.\tools\studio-test.ps1 events -TimeoutSeconds 400
```

Para rodar várias seguidas, ou todas, com um resumo (sem nada, são 12, em cerca de meia hora):

```powershell
.\tools\studio-suite.ps1 mission,creature,sound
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

Para conferir o visual, `tour` para 12 segundos em cada sala do laboratório, e `preview` para em três pontos, 45 segundos em cada, na base. `creaturetour` mostra a criatura; `agenttour`, o uniforme, as posturas e as mãos; `performance`, com `-Focus`, mede os quadros por segundo com duas delas à vista; `combattour`, cada arma e equipamento na mão; e `lifetour`, com dois jogadores, o derrubado e o espectador:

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
