# Análise técnica

Planejamento pedido na seção 26 da [especificação](ESPECIFICACAO.md). O andamento de cada etapa fica em [PROGRESSO.md](PROGRESSO.md).

## 1. Sistemas e dependências

Cada sistema só depende dos que estão acima dele. Essa é a ordem em que podem ser construídos.

| Camada | Sistema | Depende de | Etapa |
|---|---|---|---|
| Base | Inicialização, configurações, rede validada, papel do servidor | – | 01 |
| Base | Personagem: vida, energia, contaminação, velocidade | Base | 02 |
| Base | Interações: portas, botões, coleta | Personagem | 03 |
| Mundo | Módulos de salas | Interações (pontos marcados nas salas) | 04 |
| Mundo | Geração procedural | Módulos de salas | 05 |
| Partida | Grupos, teletransporte, missão, objetivos, extração | Geração, interações | 06 |
| Ameaça | Experimentos e IA (EX-001) | Geração (caminhos), personagem (dano, ruído) | 07 |
| Base | Inventário e itens consumíveis | Interações, personagem | 03 |
| Ameaça | Armas e equipamentos | Inventário, IA (alvos) | 08 |
| Partida | Derrubado, revivificação, espectador, desconexão | Combate, missão | 09 |
| Ameaça | Eventos aleatórios e segundo experimento (EX-027) | Geração, IA, missão | 10 |
| Persistência | Perfil salvo, economia, XP, classes | Missão (resultado), inventário | 11 |
| Apresentação | Menus, HUD completo, loja, áudio | Todos os anteriores | 12 |
| Entrega | Testes amplos e publicação | Tudo | 13 e 14 |

Dois itens do MVP (seção 22) não aparecem no roadmap (seção 23), então foram encaixados: o **segundo experimento** na Etapa 10, junto da contenção violada, e a **persistência** na Etapa 11, junto da progressão.

## 2. Decisões de arquitetura

### Código em arquivos, montado pelo Rojo
O código mora em `src` e o Rojo monta o arquivo do jogo. Permite testes automáticos, histórico no Git e revisão. O Studio fica para construir salas, testar e publicar.

### Um único *place* para base e missões
A base roda nos servidores públicos. Cada missão roda em um **servidor reservado do mesmo place**, e o servidor descobre seu papel ao iniciar (`ServerRole`).

- **Por quê:** uma só publicação, sem risco de a base e a missão ficarem em versões diferentes, e sem IDs de places para configurar.
- **Custo:** o arquivo da missão carrega também a base. O servidor de missão a descarta ao iniciar (Etapa 06).
- **Reversível:** o resto do código só pergunta o papel do servidor, então separar em dois places depois afeta apenas `ServerRole` e o teletransporte.

Servidores VIP são privados, mas não reservados, e contam como base. A diferença está em `PrivateServerOwnerId`.

### Remotes declarados em um só lugar
`RemoteDefinitions` lista todos os remotes com tipo, validação dos parâmetros e limite de frequência. O servidor os cria a partir dela. Um remote que aceita dados do cliente sem limite definido impede o servidor de iniciar, e um serviço nunca recebe um pedido que não passou pela validação.

As regras do jogo (distância, munição, estado do jogador) continuam em cada serviço, porque só ele as conhece.

### Estado por atributos, ações por remotes
O que a interface precisa mostrar é escrito pelo servidor em atributos de `ReplicatedStorage.SessionState` e do `Player`. Replicam sozinhos, inclusive para quem entra depois. O cliente não consegue alterá-los no servidor.

### Regras puras separadas dos serviços
Sorteio do mapa, percepção da IA, cálculo de recompensas e afins ficam em módulos sem acesso ao `game`, testáveis em segundos fora do Studio.

### Acontecimentos decididos por regras puras
O que pode acontecer, junto com o quê e onde sai de `EventRules`, que recebe um resumo da partida e não toca no mundo. Assim, milhares de partidas são simuladas em segundos para provar que uma combinação proibida nunca surge e que nenhuma porta trancada prende alguém.

### Corpo do Rastejante só no cliente
O servidor tem apenas a raiz; as peças visíveis são montadas e movidas por cada cliente, de uma vez por quadro. Nada além da posição e da postura passa pela rede, e o servidor calcula os acertos com a mesma postura.

### Som inteiro no cliente
Nenhum som passa pela rede. Cada cliente reage ao que o servidor já publica (estado das criaturas, portas, energia, acontecimentos) e decide o que se ouve. Assim o áudio não custa nada ao servidor, e um cliente adulterado só engana a si mesmo.

### Progresso com cadeado por servidor
O perfil é guardado junto com o nome do servidor que está com ele. Ao viajar da base para a missão, o servidor novo espera o antigo soltar; se ele tiver caído, assume depois de alguns segundos, e o antigo não consegue mais gravar por cima. Cada missão tem um identificador, guardado no próprio perfil quando é paga: a recompensa e a marca de que foi paga entram na mesma gravação, então nunca há uma sem a outra.

Quando o perfil não pode ser lido, o jogador usa um provisório que nunca é gravado. Perder uma partida é melhor que apagar o progresso inteiro com um perfil vazio.

`ProfileStore` não conhece o `DataStoreService`: recebe quem guarda. O mesmo código roda no jogo publicado, na memória do Studio e nos testes, com um armazenamento que falha de propósito.

### Classe lida por atributos
O que a classe muda é consultado por `ClassStats`, que lê os atributos do `Player`, no servidor e no cliente. Combate, interações, vida e ruído perguntam a ele e não dependem do serviço de classes. O cliente usa o mesmo cálculo só para mostrar; quem decide é o servidor, com os atributos dele.

### Consumível só sai do estoque dentro da missão
Escolher um kit na base não o tira do estoque: ele só sai quando entra no inventário, dentro da missão. Se a viagem falhar, nada se perde. Ao embarcar, o servidor compara o que foi levado com o que o jogador ainda carrega e devolve a diferença, sem nunca devolver mais do que saiu.

### Opções no perfil, aplicadas no cliente
As opções são números com faixa e passo conhecidos, conferidos pelas mesmas regras nos dois lados. O servidor só as guarda; não influem em nada que ele decide. Só o que difere do padrão é gravado.

### Pastas criadas junto com o conteúdo
Os serviços da seção 15 não existem como arquivos vazios: cada um nasce na etapa que o implementa. Também não há ScreenGuis vazias em `StarterGui`.

## 3. Riscos técnicos

| Risco | Consequência | Como tratar | Etapa |
|---|---|---|---|
| O teletransporte não funciona no teste simples do Studio | Fluxo base → missão só pode ser validado publicado | No Studio, a missão roda no mesmo servidor; o fluxo real exige uma experiência privada publicada | 06 |
| `TeleportData` passa pelo cliente | Jogador poderia forjar missão ou grupo | Dados da missão em `MemoryStoreService`, com a chave do servidor reservado | 06 |
| Dois servidores com o mesmo perfil durante o teletransporte | Perda ou duplicação de dados | Trava de sessão no `UpdateAsync` e recompensa com identificador único por missão | 11 |
| Geração cria mapa sem caminho | Missão impossível | Validar a conectividade no grafo antes de construir; repetir com semente derivada; confirmar com `PathfindingService` | 05 |
| `StreamingEnabled` | Peças ausentes no cliente; scripts locais quebram | Regras só no servidor; cliente reage a tags e nunca supõe que uma peça existe | 02 em diante |
| Custo de navegação com várias criaturas e seis jogadores | Queda de desempenho | Orçamento central de cálculos por segundo e limite de IAs ativas | 07 |
| Movimento é controlado pelo cliente no Roblox | Trapaça de velocidade e posição | Servidor confere deslocamento e distância antes de aceitar ações | 02, 03, 08 |
| EX-014 imitar jogadores | O Roblox não permite gravar a voz de alguém | Imitar passos, frases de rádio e pings com sons próprios | pós-MVP |
| Sons e modelos de terceiros | Áudio bloqueado por permissão | Usar somente a biblioteca do Roblox ou arquivos próprios | 12 |
| Conteúdo de terror | Classificação indicativa restringe o público | Evitar sangue realista e preencher o questionário de maturidade | 14 |
| Seis jogadores reais | Um PC não abre seis clientes com folga | Teste automatizado com 2 ou 3 e sessão real com convidados | 09, 13 |

## 4. Recursos do Roblox utilizados

| Necessidade | Recurso |
|---|---|
| Interação | `ProximityPrompt`, `CollectionService`, atributos |
| Personagem | `Humanoid`, `StarterPlayer`, `ContextActionService` |
| IA | `PathfindingService`, `workspace:Raycast`, `RunService.Heartbeat` |
| Missões | `TeleportService` com servidor reservado, `MemoryStoreService` |
| Persistência | `DataStoreService` com `UpdateAsync`, `game:BindToClose` |
| Comunicação | `TextChatService` (canais de equipe, com o filtro do Roblox) |
| Áudio | `SoundService`, `Sound` posicionado em peças |
| Testes | `StudioTestService` |

## 5. Estrutura de arquivos

Marcado com a etapa quando ainda não existe.

```text
default.project.json          Hierarquia do jogo
src/shared/Configurations     Valores ajustáveis
src/shared/Shared             Contratos entre cliente e servidor
src/shared/Modules            Módulos reutilizáveis
src/server/Main.server.luau   Ordem de inicialização do servidor
src/server/Core               Rede, papel do servidor e gravação do progresso
tools/map                     Gerador dos modelos: peças, móveis e módulos
src/server/Rules              Regras puras, testáveis fora do Studio
src/server/Services           Um módulo por serviço da seção 15.1
src/server/AI                 Criaturas: percepção, movimento e dutos
src/server/Events             Um módulo por acontecimento aleatório
src/server/Abilities          Um módulo por habilidade de classe
src/client/init.client.luau   Ordem de inicialização do cliente
src/client/Core               Rede, sessão, áudio, opções e progresso recebido
src/client/Controllers        Um módulo por controlador
src/client/UI                 Componentes do HUD e das telas
assets                        Modelos .rbxm gerados por tools/map
tests                         Testes de unidade, do arquivo e dentro do jogo
tools                         Verificação e execução dos testes
```

## 6. Critérios de conclusão por etapa

Vale para todas: `tools/check.sh` sem erros, teste no Studio sem falhas, documentação atualizada e nenhum erro crítico aberto.

| Etapa | Concluída quando |
|---|---|
| 01 Estrutura | Servidor e cliente iniciam nos dois papéis; pedidos inválidos ou em excesso são recusados pelo servidor |
| 02 Personagem | Primeira pessoa; correr gasta energia e parar regenera; vida e contaminação são do servidor e aparecem na tela; velocidade adulterada é detectada |
| 03 Interações | Porta, botão e coleta funcionam e replicam; o servidor recusa interação distante ou repetida; dois jogadores não pegam o mesmo item |
| 04 Laboratório | 12 a 15 módulos com portas, conexões, luz e pontos de recurso e de surgimento; um verificador automático aprova cada um |
| 05 Geração | Mil sementes sem sobreposição, sala isolada ou objetivo inacessível; a mesma semente gera o mesmo mapa |
| 06 Missões | Grupo formado na base completa três tipos de missão e volta; falha de teletransporte devolve o grupo à base |
| 07 EX-001 | Percorre os estados previstos, percebe por visão, distância e ruído, e não trava; custo medido |
| 08 Combate | Duas armas e quatro equipamentos; o servidor recusa tiro sem munição, sem alcance ou através de parede |
| 09 Multiplayer | Derrubado, revivido, eliminado e espectador sincronizados; sair no meio não quebra a missão |
| 09B Visual | Monstros e personagens com forma própria, animações por estado e mãos em primeira pessoa, sem perder quadros (ver abaixo) |
| 10 Eventos | Cinco eventos com aviso, duração e resposta; combinações proibidas nunca ocorrem; EX-027 funcional |
| 10B Atmosfera | Toda ação relevante tem som com lugar e distância; paredes abafam; cada criatura se reconhece de ouvido; o escuro exige a lanterna, sem perda de quadros |
| 11 Progressão | Perfil sobrevive a sair e voltar; recompensa nunca paga duas vezes; cinco classes com habilidade |
| 12 Interface e áudio | Todo botão funciona; dez menus, HUD e áudio espacial |
| 13 Testes | Lista da seção 24 inteira executada e registrada |
| 14 Publicação | Versão publicada e jogada do início ao fim por um grupo |

### Etapa 09B – Visual dos monstros e personagens

Etapa acrescentada a pedido em 23/12/2026; não está na especificação original. Fica entre a 09 e a 10 para que o EX-027, criado na 10, já nasça no padrão visual definido aqui. As etapas seguintes mantêm os números.

**O que entra**

| Parte | Hoje | Depois |
|---|---|---|
| Observador | Blocos soldados, corpo rígido | Corpo articulado de silhueta própria, com textura de pele e detalhes que se leem no escuro |
| Movimento do Observador | Desliza sem mexer braços e pernas | Animações de vigiar, andar, perseguir, atacar, atordoado, cair e levantar |
| Agentes | Avatar comum do jogador | Uniforme da A.R.C. sobre o avatar, com cor ou número que diferencia os colegas |
| Agente derrubado | Avatar deitado, com a animação de andar | Animações próprias de rastejar, ser socorrido e se levantar |
| Primeira pessoa | Só o item flutua diante da câmera | Mãos com luvas segurando o item, sacando e recarregando |
| Efeitos | Clarão e traço do disparo | Reação do corpo ao ser atingido e respiração ou poeira ao redor da criatura |

**Concluída quando**

- O Observador é reconhecido só pela silhueta, no escuro, a 40 studs, e cada estado se distingue pelo movimento, não apenas pela cor do olho.
- A área de acerto e o ponto fraco coincidem com o corpo visível em todas as animações.
- O uniforme funciona em avatares de tamanhos diferentes, e dois colegas nunca se confundem.
- Com duas criaturas e dois jogadores à vista, os quadros por segundo não caem mais de 10% em relação à versão anterior, medidos no mesmo PC.
- Tudo é conferido por captura de tela, e as baterias de criatura, combate e multijogador continuam passando.

### Etapa 10B – Som e iluminação

Acrescentada em 27/12/2026, a pedido, depois de jogar: o jogo não parecia de terror. Adianta o áudio e a atmosfera que a especificação previa na Etapa 12; os menus e as opções de volume ficaram lá.

### Corpo do Observador

**Decidido em 23/12/2026:** o Observador usará um modelo 3D pronto, com esqueleto, animado por código. Escolhido o [Lesser Cyclops Variant Rig](../CREDITOS.md). O texto abaixo é o que se avaliou antes.

**Como ele se mexe.** Não há animações gravadas: `ObserverPose` calcula as juntas a cada quadro. Vantagens: nada a publicar na conta além da malha, pés que acompanham o chão em qualquer velocidade, e servidor e clientes chegando à mesma postura sem enviar os ossos pela rede. O corpo que os disparos acertam deixou de ser um cilindro único e passou a ser um conjunto de cápsulas, uma por parte do corpo.

**Origem das malhas (avaliação anterior).** Há dois caminhos: montar o corpo com peças do próprio Roblox, sem nada a enviar, ou modelar malhas no Blender e enviá-las para a conta, com resultado melhor. Animações feitas por código dispensam o envio; as do editor do Roblox precisam ser publicadas na conta.
