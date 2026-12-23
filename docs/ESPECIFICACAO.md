PROMPT MESTRE — EXPERIMENT 404
Desenvolvimento completo de um jogo Roblox de terror, sobrevivência e investigação cooperativa
1. INSTRUÇÕES GERAIS PARA O DESENVOLVIMENTO
Quero desenvolver um jogo completo no Roblox chamado EXPERIMENT 404 – LABORATÓRIO 404.
Você deverá atuar como desenvolvedor sênior especializado em Roblox Studio, Luau, arquitetura de sistemas, inteligência artificial, multiplayer, geração procedural, otimização e desenvolvimento de jogos.
Seu objetivo é planejar, arquitetar, implementar, testar e documentar o jogo, seguindo todas as especificações deste documento.
Não quero apenas exemplos de código ou demonstrações isoladas. Quero desenvolver um projeto real, organizado, funcional, escalável e preparado para receber atualizações.
Regras obrigatórias de desenvolvimento

1. Antes de implementar qualquer sistema, analise sua função e suas dependências.
2. Não crie scripts gigantes contendo diversas funcionalidades sem organização.
3. Utilize arquitetura modular e responsabilidades bem definidas.
4. Priorize soluções nativas do Roblox Studio.
5. Utilize Luau como linguagem principal.
6. Não invente APIs ou propriedades inexistentes no Roblox.
7. Considere segurança do servidor em todas as funcionalidades multiplayer.
8. Não confie em informações sensíveis enviadas pelo cliente.
9. Evite duplicação de código.
10. Desenvolva sistemas reutilizáveis.
11. Teste cada funcionalidade antes de avançar.
12. Documente sistemas importantes e suas dependências.
13. Não implemente funcionalidades fictícias apenas para apresentar uma interface visual.
14. Não deixe botões sem funcionamento.
15. Não utilize dados temporários como substitutos de sistemas persistentes quando a funcionalidade exigir salvamento.
16. Considere desempenho desde o início.
17. Não avance para uma etapa seguinte enquanto a etapa atual apresentar erros críticos.

Se estiver trabalhando diretamente no projeto por meio de ferramentas de desenvolvimento, primeiro inspecione sua estrutura atual. Não sobrescreva arquivos ou sistemas existentes sem compreender suas responsabilidades.
Quando houver alguma decisão técnica não especificada, escolha a alternativa mais simples, segura, eficiente e fácil de manter, explicando a decisão.
2. IDENTIDADE DO JOGO
Nome: Experiment 404
Subtítulo: Laboratório 404
Gênero: Survival Horror, Cooperative Horror, Investigation e Extraction.
Plataforma: Roblox.
Engine: Roblox Studio.
Linguagem: Luau.
Perspectiva: Primeira pessoa.
Quantidade de jogadores: Até 6 por missão.
Estilo visual: Realista estilizado.
Estrutura: Missões independentes.
Multiplayer: Cooperativo.
Dificuldade: Progressiva e equilibrada.
2.1. Conceito
Os jogadores são funcionários de uma organização científica secreta chamada:
A.R.C. – Agência de Resposta e Contenção.
Essa organização é responsável por investigar instalações científicas comprometidas, recuperar informações confidenciais, coletar amostras e controlar experimentos perigosos.
Diversos laboratórios perderam o controle de seus experimentos.
As instalações estão abandonadas, sistemas de segurança apresentam falhas e criaturas perigosas continuam habitando os ambientes.
Os jogadores formam equipes de investigação e são enviados para cumprir missões.
Durante as partidas, precisarão:

* Explorar instalações.
* Encontrar equipamentos.
* Resolver enigmas.
* Recuperar documentos.
* Coletar amostras.
* Investigar experimentos.
* Fugir de criaturas.
* Utilizar armas e equipamentos defensivos.
* Completar objetivos.
* Sobreviver.
* Realizar a extração.

O jogo deverá combinar terror psicológico, suspense, perseguições, combate limitado e cooperação.
2.2. Diferencial
O principal diferencial será a combinação de:

* Mapas procedurais.
* Objetivos aleatórios.
* Acontecimentos imprevisíveis.
* Criaturas com comportamentos diferentes.
* Cooperação entre jogadores.
* Classes e habilidades.
* Equipamentos variados.
* Progressão persistente.
* Narrativa descoberta durante a exploração.

Cada missão deverá oferecer uma experiência diferente.
O jogo poderá utilizar referências de DOORS, Pressure, Lethal Company e SCP: Secret Laboratory, mas deverá possuir identidade visual, narrativa e mecânicas próprias.
3. ESTRUTURA GERAL DO JOGO
O jogo será dividido em duas experiências principais:

1. Base principal da A.R.C.
2. Instalações utilizadas durante as missões.

3.1. Base principal – A.R.C.
Será o ambiente permanente dos jogadores.
Deverá possuir:

* Área de recepção.
* Sala de preparação.
* Painel de missões.
* Sistema de formação de grupos.
* Loja de equipamentos.
* Inventário.
* Seleção de classes.
* Personalização.
* Painel de progressão.
* Estatísticas.
* Arquivo de experimentos.
* Histórico de missões.
* Área de treinamento.

O jogador poderá visualizar seu nível, experiência, dinheiro, equipamentos e descobertas.
3.2. Sistema de grupos
Os jogadores poderão:

* Criar um grupo.
* Convidar amigos.
* Entrar em grupos disponíveis.
* Visualizar integrantes.
* Escolher equipamentos.
* Selecionar classes.
* Iniciar uma missão.

O limite será de seis jogadores por missão.
O líder poderá selecionar a instalação e iniciar a partida quando os integrantes estiverem preparados.
3.3. Fluxo de uma partida

1. Jogadores entram na base.
2. Criam ou entram em um grupo.
3. Selecionam uma missão.
4. Escolhem classes.
5. Selecionam equipamentos.
6. O servidor prepara a missão.
7. O mapa é gerado.
8. Os objetivos são definidos.
9. Os jogadores entram na instalação.
10. A equipe investiga o local.
11. Acontecimentos aleatórios podem ocorrer.
12. Os jogadores concluem os objetivos.
13. A equipe realiza a extração.
14. O servidor calcula as recompensas.
15. Os dados são salvos.
16. Os jogadores retornam à base.

As missões deverão funcionar independentemente umas das outras.
4. SISTEMA DE INSTALAÇÕES E MAPAS PROCEDURAIS
O jogo utilizará geração procedural modular.
Não deverá construir ambientes inteiros aleatoriamente sem controle de qualidade.
A abordagem será criar módulos de salas e corredores previamente desenvolvidos no Roblox Studio, permitindo que o sistema combine esses módulos de maneiras diferentes.
4.1. Primeiras instalações
Instalação 01 – Complexo Biológico
Será a primeira instalação desenvolvida.
Características:

* Laboratórios biológicos.
* Câmaras de contenção.
* Enfermarias.
* Escritórios.
* Salas de pesquisa.
* Corredores contaminados.
* Áreas de armazenamento.
* Salas de segurança.

Instalação 02 – Complexo Industrial
Características:

* Máquinas experimentais.
* Geradores.
* Túneis de manutenção.
* Sistemas automatizados.
* Áreas industriais.
* Robôs comprometidos.

Instalação 03 – Estação Ômega
Características:

* Experimentos avançados.
* Áreas de alta segurança.
* Laboratórios secretos.
* Criaturas desconhecidas.
* Informações sobre o Experimento 404.

As instalações 02 e 03 deverão ser desenvolvidas depois que a primeira estiver funcional.
4.2. Módulos de salas
Criar módulos reutilizáveis, como:

* Corredores retos.
* Corredores com curvas.
* Interseções.
* Escritórios.
* Laboratórios.
* Enfermarias.
* Salas de armazenamento.
* Salas de geradores.
* Câmaras de contenção.
* Salas de segurança.
* Arquivos.
* Salas secretas.
* Áreas de extração.

Cada módulo deverá possuir:

* Estrutura física.
* Portas.
* Pontos de conexão.
* Iluminação.
* Elementos decorativos.
* Pontos de interação.
* Possíveis pontos de recursos.
* Possíveis pontos de surgimento de experimentos.

4.3. Funcionamento da geração
O sistema deverá:

1. Selecionar a instalação.
2. Definir uma semente aleatória.
3. Determinar o tamanho do mapa.
4. Selecionar os módulos.
5. Conectar as salas.
6. Validar conexões.
7. Posicionar objetivos.
8. Posicionar recursos.
9. Definir áreas de experimentos.
10. Verificar caminhos navegáveis.
11. Verificar a acessibilidade dos objetivos.
12. Garantir acesso à extração.
13. Liberar o início da missão.

O sistema deverá impedir:

* Salas desconectadas indevidamente.
* Objetivos inacessíveis.
* Saídas bloqueadas sem alternativa.
* Sobreposição de módulos.
* Criaturas surgindo em locais inválidos.
* Recursos dentro de paredes.
* Mapas sem caminhos válidos.

A geração deverá ser reproduzível por meio de sementes, facilitando testes e identificação de problemas.
5. SISTEMA DE ACONTECIMENTOS ALEATÓRIOS
A imprevisibilidade é um dos pilares do jogo.
Não quero apenas monstros aparecendo aleatoriamente.
O sistema deverá combinar acontecimentos ambientais, falhas tecnológicas, alterações de segurança e comportamentos de criaturas.
5.1. Eventos possíveis
Apagão
Parte da instalação perde energia.
Contenção violada
Uma criatura escapa de sua câmara.
Alarme falso
O sistema de segurança identifica uma ameaça inexistente.
Vazamento químico
Determinada região apresenta contaminação.
Bloqueio de segurança
Algumas portas são bloqueadas temporariamente.
Interferência de rádio
A comunicação sofre interferências.
Energia instável
As luzes começam a piscar e equipamentos podem falhar.
Movimento detectado
Sensores identificam movimentação próxima.
Experimento desconhecido
Um acontecimento especial aparece na instalação.
5.2. Regras de funcionamento
Cada evento deverá possuir:

* Condições necessárias.
* Probabilidade de ativação.
* Duração.
* Efeitos.
* Avisos perceptíveis.
* Formas de resposta.
* Possíveis incompatibilidades com outros eventos.

Os eventos não poderão produzir situações impossíveis.
Exemplo de situação proibida:

* Todas as saídas bloqueadas.
* Gerador destruído.
* Criatura invencível perseguindo todos.
* Nenhuma forma alternativa de escapar.

O sistema deverá possuir limites de dificuldade e regras de compatibilidade.
A aleatoriedade deverá gerar surpresa, não injustiça.
6. EXPERIMENTOS E INTELIGÊNCIA ARTIFICIAL
As criaturas serão identificadas como experimentos.
Cada experimento deverá possuir:

* Identificação.
* Nome.
* Aparência.
* História.
* Comportamento.
* Estados de inteligência artificial.
* Velocidade.
* Vida ou resistência, quando aplicável.
* Ataques.
* Fraquezas.
* Resistências.
* Sons.
* Condições de surgimento.
* Formas de identificação.
* Estratégias de sobrevivência.

6.1. Estados da inteligência artificial
Os experimentos poderão utilizar os seguintes estados:

1. Dormindo.
2. Patrulhando.
3. Investigando.
4. Suspeitando.
5. Perseguindo.
6. Atacando.
7. Procurando.
8. Retornando.
9. Atordoado.

O sistema deverá utilizar uma máquina de estados organizada.
A IA deverá considerar:

* Visão.
* Distância.
* Obstáculos.
* Ruídos.
* Movimentação.
* Luz.
* Comportamento dos jogadores.
* Estado atual do experimento.

6.2. Experimentos iniciais
EX-001 – O Observador

* Movimenta-se lentamente.
* Observa jogadores à distância.
* Ataca quando identifica movimentação próxima.
* Pode permanecer imóvel.
* Deve ser evitado observando seu comportamento e mantendo distância.

EX-014 – O Imitador

* Imita sons de jogadores.
* Reproduz gravações de rádio.
* Atrai jogadores.
* Pode criar sinais sonoros falsos.
* Apresenta inconsistências que permitem identificar sua presença.

EX-027 – O Rastejante

* Movimenta-se rapidamente.
* Prefere áreas escuras.
* Utiliza passagens estreitas.
* Reage a ruídos.
* É vulnerável a determinados equipamentos.

EX-039 – O Zelador

* Controla determinados sistemas de segurança.
* Pode desligar iluminação.
* Patrulha áreas industriais.
* É resistente a ataques convencionais.
* Pode ser desativado por procedimentos específicos.

EX-404 – O Desconhecido
Será o experimento especial e um dos elementos centrais da narrativa.
Características:

* Aparição extremamente rara.
* Comportamento parcialmente imprevisível.
* Pode interferir nos sistemas da instalação.
* Não possui comportamento totalmente documentado.
* Pode alterar os objetivos da missão.
* Está diretamente relacionado à história central.

O EX-404 não deverá aparecer em todas as partidas.
6.3. Implementação da IA
Utilizar, quando apropriado:

* PathfindingService.
* CollectionService.
* Raycasting.
* Attributes.
* Heartbeat.
* Sistemas de percepção.
* Máquina de estados.

A inteligência artificial deverá ser controlada pelo servidor.
Evitar cálculos de navegação desnecessários e atualizações excessivas.
O sistema deverá suportar múltiplos experimentos e seis jogadores sem comprometer o desempenho.
7. SISTEMA DE PERSONAGEM E SOBREVIVÊNCIA
Cada jogador possuirá atributos individuais.
7.1. Atributos

* Vida.
* Energia.
* Resistência.
* Contaminação.
* Velocidade.
* Inventário.

Valores iniciais de referência:

* Vida: 100.
* Energia: 100.
* Contaminação: 0.
* Velocidade normal: 16 studs por segundo.

Esses valores deverão ser ajustáveis por configurações centralizadas.
7.2. Sistema de energia
A energia será consumida durante corridas e determinadas ações.
Deverá existir:

* Regeneração.
* Consumo progressivo.
* Limite mínimo.
* Indicador visual.
* Possibilidade de alterações por efeitos e equipamentos.

7.3. Sistema de contaminação
A contaminação poderá ser causada por:

* Regiões contaminadas.
* Experimentos.
* Vazamentos.
* Materiais biológicos.
* Eventos especiais.

Os efeitos poderão incluir:

* Redução temporária de energia.
* Alterações visuais.
* Interferências sonoras.
* Redução de eficiência.
* Necessidade de tratamento.

O sistema deverá permitir recuperação por meio de equipamentos e estações apropriadas.
8. SISTEMA DE MORTE, REVIVIFICAÇÃO E ESPECTADOR
O sistema possuirá três estados:
Vivo
O jogador movimenta-se normalmente e pode participar da missão.
Derrubado

* Não pode utilizar armas.
* Pode rastejar.
* Pode solicitar ajuda.
* Possui tempo limitado para receber assistência.
* Pode ser revivido por um colega utilizando equipamento apropriado.

Eliminado

* Entra em modo espectador.
* Pode acompanhar os jogadores sobreviventes.
* Não interfere diretamente na missão.
* Recebe recompensas proporcionais à participação, conforme regras da partida.

Não permitir revivificações infinitas.
O número de revives deverá depender dos recursos disponíveis.
A implementação deverá considerar segurança, sincronização e prevenção de duplicação de recompensas.
9. SISTEMA DE COMBATE
O combate será limitado.
Os jogadores poderão utilizar armas, mas não deverão conseguir eliminar qualquer criatura facilmente.
A fuga, o planejamento e a cooperação continuarão sendo fundamentais.
9.1. Armas
Pistola de contenção
Atordoa criaturas leves.
Rifle experimental
Causa dano limitado.
Arma tranquilizante
Reduz temporariamente a movimentação.
Dispositivo eletromagnético
Interfere em criaturas mecânicas.
Arma de pulso
Cria uma pequena oportunidade de fuga.
As armas deverão possuir:

* Munição.
* Recarga.
* Alcance.
* Precisão.
* Tempo de utilização.
* Limitações.
* Efeitos próprios.

9.2. Equipamentos defensivos

* Lanterna.
* Detector de movimento.
* Scanner biológico.
* Kit médico.
* Kit de revivificação.
* Dispositivo de distração.
* Bloqueador eletrônico.
* Escudo portátil.

9.3. Inventário
Cada jogador terá:

* 1 espaço para arma principal.
* 1 espaço para equipamento defensivo.
* 2 espaços para consumíveis.
* 1 espaço para item de missão.

Alguns itens poderão ocupar mais de um espaço.
9.4. Balanceamento

* Munição limitada.
* Recargas controladas.
* Criaturas resistentes.
* Fraquezas identificáveis.
* Equipamentos defensivos com cargas ou recargas.
* Combate com custo de recursos.
* Possibilidade de fuga.

O servidor deverá validar todas as operações de combate.
10. SISTEMA DE CLASSES
O jogo possuirá cinco classes iniciais.
O jogador poderá desbloquear todas, mas escolherá uma para utilizar em cada missão.
As classes não deverão ser obrigatórias para completar missões.
10.1. Segurança
Especialista em proteção e combate.
Passivas:

* Maior eficiência com armas.
* Melhor resistência a ataques.

Habilidade:

* Bloqueio defensivo temporário.

10.2. Cientista
Especialista em investigação.
Passivas:

* Identificação de experimentos.
* Melhor aproveitamento de pesquisas.

Habilidade:

* Scanner biológico avançado.

10.3. Engenheiro
Especialista em sistemas.
Passivas:

* Maior eficiência em mecanismos.
* Reparos mais eficientes.

Habilidade:

* Reparo acelerado.

10.4. Médico
Especialista em recuperação.
Passivas:

* Maior eficiência de kits médicos.
* Revivificação mais rápida.

Habilidade:

* Recuperação emergencial.

10.5. Explorador
Especialista em reconhecimento.
Passivas:

* Menor geração de ruído.
* Identificação de recursos.

Habilidade:

* Pulso de rastreamento.

10.6. Progressão das classes
Cada classe possuirá cinco níveis iniciais de especialização.
O jogador poderá desbloquear:

* Melhorias passivas.
* Habilidades aprimoradas.
* Especializações.
* Novas possibilidades de utilização.

O balanceamento deverá impedir que uma classe seja indispensável ou excessivamente poderosa.
11. SISTEMA DE ECONOMIA E PROGRESSÃO
A progressão será persistente.
O jogador deverá manter seu nível, dinheiro, classes, equipamentos e descobertas entre partidas.
11.1. Moedas
Créditos A.R.C.
Utilizados para comprar equipamentos e melhorias.
Dados experimentais
Utilizados para desbloqueios especiais e pesquisas.
11.2. Experiência
O jogador ganhará XP por:

* Concluir missões.
* Sobreviver.
* Encontrar documentos.
* Recuperar amostras.
* Ajudar colegas.
* Reviver jogadores.
* Descobrir criaturas.
* Completar objetivos secundários.

Progressão de referência:

* Nível 1: 0 XP.
* Nível 2: 100 XP.
* Nível 3: 250 XP.
* Nível 4: 450 XP.
* Nível 5: 700 XP.
* Nível 10: 2.500 XP.
* Nível 20: 8.000 XP.

Os valores deverão ser ajustáveis.
11.3. Recompensas
Valores iniciais de referência:

* Objetivo principal: 250 créditos.
* Objetivo secundário: 100 créditos.
* Amostra recuperada: 75 créditos.
* Documento encontrado: 25 créditos.
* Extração da equipe: 150 créditos.
* Aliado revivido: 30 créditos.

As recompensas deverão considerar participação e contribuição.
11.4. Loja
Categorias:

* Armas.
* Equipamentos defensivos.
* Equipamentos médicos.
* Ferramentas.
* Melhorias.
* Personalização.

Não criar vantagens extremamente poderosas comercializadas exclusivamente com Robux.
A monetização deverá priorizar cosméticos e personalização.
12. SISTEMA DE OBJETIVOS
Cada missão terá um objetivo principal e poderá possuir objetivos secundários.
12.1. Objetivos principais

* Recuperar materiais.
* Investigar acontecimentos.
* Reativar sistemas de contenção.
* Restaurar energia.
* Coletar amostras.
* Neutralizar experimentos específicos.
* Realizar extração.

12.2. Objetivos secundários

* Encontrar arquivos secretos.
* Recuperar equipamentos raros.
* Identificar experimentos.
* Descobrir salas ocultas.
* Restaurar câmeras.
* Encontrar registros.
* Recuperar dados científicos.

12.3. Combinação de objetivos
O sistema deverá combinar objetivos de maneira coerente.
Exemplo:
Missão: Recuperação Biológica.

1. Entrar no complexo.
2. Restaurar energia.
3. Localizar laboratório.
4. Recuperar três amostras.
5. Encontrar documento confidencial.
6. Ativar extração.
7. Sobreviver até a retirada.

A sequência poderá variar entre partidas.
Todos os objetivos deverão ser alcançáveis.
13. NARRATIVA E LORE
A história deverá ser descoberta gradualmente.
Não apresentar toda a narrativa de uma vez.
Utilizar:

* Documentos.
* Relatórios científicos.
* Gravações de áudio.
* Mensagens.
* Câmeras de segurança.
* Registros de experimentos.
* Salas secretas.

13.1. Organização narrativa
A história será dividida em cinco partes:

1. O início: criação do laboratório.
2. A pesquisa: primeiros experimentos.
3. A falha: comportamentos anormais.
4. O colapso: perda de controle.
5. O segredo: verdadeira finalidade do Experimento 404.

O EX-404 estará diretamente relacionado à origem do laboratório e à narrativa principal.
14. INTERFACE E EXPERIÊNCIA DO USUÁRIO
A interface deverá seguir uma identidade visual tecnológica, sombria e científica.
14.1. HUD
Durante as missões, apresentar:

* Vida.
* Energia.
* Contaminação.
* Munição.
* Equipamento selecionado.
* Objetivo atual.
* Indicadores de interação.
* Informações da equipe.

Evitar poluição visual.
14.2. Menus
Criar:

1. Tela inicial.
2. Seleção de missão.
3. Formação de grupo.
4. Loja.
5. Inventário.
6. Classes.
7. Progressão.
8. Arquivo de experimentos.
9. Estatísticas.
10. Configurações.

14.3. Comunicação
Implementar:

* Chat de equipe.
* Indicadores visuais.
* Sistema de ping.
* Rádio temático.
* Alertas sonoros.
* Notificações.

Respeitar os recursos de comunicação e as políticas de segurança do Roblox.
15. ARQUITETURA TÉCNICA
O projeto deverá possuir arquitetura modular.
Organização inicial recomendada:
ReplicatedStorage

* Shared
* Modules
* Configurations
* Remotes
* Assets

ServerScriptService

* Core
* MissionService
* MapGenerationService
* ExperimentService
* AIService
* CombatService
* PlayerDataService
* EconomyService
* ObjectiveService
* InventoryService
* ClassService
* EventService
* ExtractionService

ServerStorage

* MapModules
* Experiments
* Weapons
* Equipment
* MissionAssets

StarterPlayer
StarterPlayerScripts:

* ClientController
* CameraController
* InputController
* HUDController
* AudioController

StarterGui

* MainMenu
* LobbyUI
* MissionHUD
* InventoryUI
* ShopUI
* ClassUI

Workspace

* Lobby
* ActiveMission
* DynamicObjects

Essa organização poderá ser ajustada conforme as necessidades técnicas, mas as responsabilidades deverão continuar separadas.
15.1. Serviços
MissionService
Gerenciar partidas.
MapGenerationService
Gerar instalações.
ExperimentService
Criar e controlar experimentos.
AIService
Controlar inteligência artificial.
CombatService
Validar ataques e danos.
PlayerDataService
Carregar e salvar dados.
EconomyService
Gerenciar recompensas.
ObjectiveService
Gerenciar objetivos.
InventoryService
Gerenciar equipamentos.
ClassService
Gerenciar classes.
EventService
Controlar acontecimentos aleatórios.
ExtractionService
Controlar extração.
16. SEGURANÇA E COMUNICAÇÃO CLIENTE-SERVIDOR
O servidor será responsável por todas as operações importantes.
O cliente poderá solicitar:

* Equipar armas.
* Utilizar equipamentos.
* Interagir com objetos.
* Ativar habilidades.
* Solicitar revivificação.
* Utilizar mecanismos.

O servidor deverá validar cada solicitação.
Exemplo de validação de ataque:

1. Verificar se a arma está equipada.
2. Verificar munição.
3. Verificar estado do jogador.
4. Verificar se o alvo existe.
5. Verificar alcance.
6. Verificar obstáculos.
7. Validar dano.
8. Aplicar resultado.

Não permitir que o cliente defina diretamente:

* Dinheiro.
* XP.
* Recompensas.
* Dano.
* Munição.
* Inventário.
* Resultados de missão.
* Desbloqueios.

Utilizar RemoteEvents e RemoteFunctions de maneira segura, com validação de parâmetros, limites de frequência e tratamento de erros.
17. PERSISTÊNCIA E BANCO DE DADOS
Utilizar:

* DataStoreService.
* UpdateAsync.
* MemoryStoreService, quando necessário.
* MessagingService, quando necessário.

Dados persistentes:

* Nível.
* XP.
* Créditos.
* Dados experimentais.
* Classes desbloqueadas.
* Níveis das classes.
* Equipamentos desbloqueados.
* Inventário.
* Experimentos descobertos.
* Estatísticas.

Estrutura conceitual:
{
"Version": 1,
"Level": 1,
"XP": 0,
"Credits": 500,
"ResearchData": 0,
"Classes": {
"Security": 1,
"Scientist": 1,
"Engineer": 1,
"Medic": 1,
"Explorer": 1
},
"UnlockedEquipment": [],
"Inventory": [],
"DiscoveredExperiments": [],
"Statistics": {
"MissionsCompleted": 0,
"ExperimentsEncountered": 0,
"PlayersRevived": 0,
"SuccessfulExtractions": 0
}
}
Implementar:

* Salvamento automático.
* Salvamento ao sair.
* Tratamento de falhas.
* Controle de versão.
* Proteção contra duplicação de recompensas.
* Validação de dados.
* Recuperação de erros.
* Limitação de solicitações.

Não utilizar valores enviados pelo cliente como fonte de verdade.
18. MULTIPLAYER E SERVIDORES
A experiência deverá possuir servidores separados para a base e para as missões.
Fluxo:
Jogadores → Servidor da Base → Formação do Grupo → Seleção da Missão → TeleportService → Servidor Reservado → Geração do Mapa → Missão → Extração → Salvamento → Retorno à Base.
Utilizar:

* TeleportService.
* ReserveServer ou fluxo equivalente suportado.
* DataStoreService.
* MemoryStoreService, quando necessário.
* MessagingService, quando necessário.

Cada missão deverá ter seu próprio estado e não interferir nas outras equipes.
Considerar falhas de teletransporte, desconexões, jogadores que abandonam a equipe e encerramento inesperado de servidores.
19. DESEMPENHO E OTIMIZAÇÃO
O jogo deverá funcionar de maneira estável.
Considerar:

* Mapas modulares.
* Limite de IA ativa.
* Otimização de Pathfinding.
* Iluminação controlada.
* Sons posicionais.
* Redução de peças físicas desnecessárias.
* StreamingEnabled.
* Atualizações de interface eficientes.
* Controle de RemoteEvents.
* Otimização de partículas.
* Controle de objetos temporários.
* Limpeza de conexões e eventos.

O foco inicial poderá ser PC, mas a arquitetura deverá considerar compatibilidade futura com dispositivos móveis.
Testar com diferentes configurações de desempenho.
20. ÁUDIO E ATMOSFERA
O áudio será fundamental para o terror.
Criar sistemas para:

* Sons ambientes.
* Ventilação.
* Máquinas.
* Portas metálicas.
* Alarmes.
* Passos.
* Sons de criaturas.
* Perseguições.
* Rádio.
* Equipamentos.
* Áudio espacial.

Utilizar música com moderação.
O silêncio, os ruídos distantes e a percepção de ameaças deverão fazer parte da experiência.
Os sons falsos poderão ser utilizados como mecânica, principalmente pelo EX-014.
21. MONETIZAÇÃO
A monetização deverá priorizar conteúdos cosméticos.
Possibilidades:

* Skins.
* Uniformes.
* Animações.
* Emblemas.
* Efeitos visuais.
* Personalização.
* Pacotes cosméticos.

Estudar Game Passes e Developer Products.
Não criar vantagens excessivas que prejudiquem o equilíbrio do jogo.
22. MVP – PRIMEIRA VERSÃO JOGÁVEL
A primeira versão deverá conter:

* Uma base A.R.C.
* Uma instalação.
* 12 a 15 módulos de salas.
* Até seis jogadores.
* Dois experimentos.
* Duas armas.
* Quatro equipamentos defensivos.
* Cinco classes.
* Três objetivos principais.
* Cinco eventos aleatórios.
* Cinco tipos de recursos.
* Geração procedural.
* Sistema de missões.
* Combate.
* Vida.
* Revivificação.
* Espectador.
* Extração.
* Recompensas.
* Salvamento persistente.

O objetivo é criar uma experiência completa, ainda que pequena.
Não desenvolver todas as instalações e todos os experimentos antes de validar o MVP.
23. ROADMAP DE DESENVOLVIMENTO
Desenvolver o jogo seguindo estas etapas:
ETAPA 01 – Estrutura inicial
Criar projeto, configurações e organização das pastas.
ETAPA 02 – Personagem
Implementar primeira pessoa, movimentação, vida e energia.
ETAPA 03 – Interações
Implementar portas, botões, objetos e coleta.
ETAPA 04 – Primeiro laboratório
Construir salas, corredores, iluminação e módulos.
ETAPA 05 – Geração procedural
Implementar conexões, validações e sementes aleatórias.
ETAPA 06 – Missões
Criar lobby, grupos, objetivos e extração.
ETAPA 07 – Primeiro experimento
Implementar EX-001 com IA funcional.
ETAPA 08 – Combate
Implementar armas, munição, equipamentos e dano.
ETAPA 09 – Multiplayer
Implementar sincronização, morte, revivificação e espectador.
ETAPA 10 – Eventos
Implementar apagões, alarmes e falhas de contenção.
ETAPA 11 – Progressão
Implementar classes, habilidades, XP, dinheiro e desbloqueios.
ETAPA 12 – Interface e áudio
Implementar HUD, loja, menus e atmosfera.
ETAPA 13 – Testes
Realizar testes de desempenho, multiplayer e balanceamento.
ETAPA 14 – Publicação
Preparar e publicar a primeira versão jogável.
24. TESTES OBRIGATÓRIOS
Antes de considerar o MVP concluído, validar:

* Jogar sozinho.
* Jogar com seis pessoas.
* Gerar vários mapas.
* Verificar caminhos válidos.
* Verificar acessibilidade dos objetivos.
* Testar múltiplos experimentos.
* Testar eventos simultâneos.
* Testar combate.
* Testar morte.
* Testar revivificação.
* Testar espectador.
* Testar extração.
* Testar salvamento.
* Testar desconexões.
* Testar duplicação de recompensas.
* Testar segurança de RemoteEvents.
* Testar desempenho.

Nenhum sistema deverá ser considerado concluído apenas porque funciona em uma situação isolada.
25. DIRETRIZES DE QUALIDADE
O resultado deverá apresentar:

* Identidade visual consistente.
* Atmosfera de terror.
* Mecânicas funcionais.
* Boa experiência cooperativa.
* Mapas exploráveis.
* Aleatoriedade equilibrada.
* Criaturas com comportamentos distintos.
* Progressão satisfatória.
* Interface organizada.
* Código modular.
* Segurança multiplayer.
* Desempenho adequado.
* Facilidade de manutenção.

Evitar soluções improvisadas que criem dependências desnecessárias.
Não sacrificar qualidade técnica para adicionar rapidamente novas funcionalidades.
26. COMO VOCÊ DEVERÁ COMEÇAR O TRABALHO
Antes de começar a programar, faça o seguinte:

1. Analise todo este documento.
2. Identifique os sistemas e suas dependências.
3. Separe o projeto em módulos de desenvolvimento.
4. Defina a arquitetura inicial.
5. Identifique possíveis riscos técnicos.
6. Determine quais recursos do Roblox Studio serão utilizados.
7. Apresente a estrutura de arquivos.
8. Defina os critérios de conclusão de cada etapa.

Depois disso, inicie exclusivamente a ETAPA 01.
Não tente implementar o jogo inteiro de uma vez.
Para cada etapa:

1. Explique o que será desenvolvido.
2. Informe quais arquivos serão criados ou modificados.
3. Implemente o sistema.
4. Explique como testar.
5. Execute ou oriente os testes necessários.
6. Corrija os problemas encontrados.
7. Documente o resultado.
8. Informe o que está concluído e o que ainda falta.
9. Só então avance para a próxima etapa.

Quando uma etapa depender de recursos que precisam ser criados manualmente no Roblox Studio, forneça instruções precisas, incluindo nomes, tipos de objetos, propriedades e localização na hierarquia.
Se houver acesso direto aos arquivos do projeto, implemente as alterações diretamente, respeitando a estrutura existente.
Se não houver acesso ao Roblox Studio, forneça os scripts completos e instruções detalhadas para sua instalação.
Não declare uma funcionalidade concluída sem que ela tenha sido implementada e validada.
27. OBJETIVO FINAL
Desenvolver um jogo Roblox cooperativo de terror e sobrevivência chamado EXPERIMENT 404 – LABORATÓRIO 404.
O resultado deverá permitir que até seis jogadores participem de missões independentes em instalações científicas geradas proceduralmente.
Cada partida deverá apresentar diferentes objetivos, acontecimentos e ameaças.
Os jogadores deverão investigar, explorar, utilizar equipamentos, enfrentar ou evitar experimentos, trabalhar em equipe e realizar a extração.
O jogo deverá possuir progressão persistente, classes, habilidades, economia, equipamentos, narrativa e atualizações futuras.
Prioridade máxima: desenvolver uma base técnica sólida e uma primeira experiência completamente funcional antes de expandir o conteúdo.
Comece pela análise técnica e pelo planejamento de implementação da ETAPA 01 – ESTRUTURA INICIAL.
