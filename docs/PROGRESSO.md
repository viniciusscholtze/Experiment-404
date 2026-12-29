# Progresso

Os critérios de conclusão estão na [análise técnica](ANALISE_TECNICA.md#6-critérios-de-conclusão-por-etapa).

| Etapa | Estado |
|---|---|
| 01 – Estrutura inicial | **Concluída** em 19/12/2026 |
| 02 – Personagem | **Concluída** em 19/12/2026 |
| 03 – Interações | **Concluída** em 19/12/2026 |
| 04 – Primeiro laboratório | **Concluída** em 20/12/2026 |
| 05 – Geração procedural | **Concluída** em 20/12/2026 |
| 06 – Missões | **Concluída** em 20/12/2026 |
| 07 – Primeiro experimento | **Concluída** em 21/12/2026 |
| 08 – Combate | **Concluída** em 22/12/2026 |
| 09 – Multiplayer | **Concluída** em 23/12/2026 |
| 09B – Visual dos monstros e personagens | **Concluída** em 24/12/2026 |
| 10 – Eventos e EX-027 | **Concluída** em 24/12/2026 |
| 10B – Som e iluminação | **Concluída** em 29/12/2026 |
| 11 – Progressão | **Concluída** em 29/12/2026 |
| 12 – Interface e áudio | **Concluída** em 29/12/2026 |
| 13 e 14 | Não iniciadas |

## Etapa 12 – Interface e áudio

O som e a luz já tinham sido feitos na Etapa 10B. Aqui entraram a loja, os menus, as opções e a sinalização.

### Entregue

- **Loja**, no Balcão de equipamentos da base: 21 produtos em seis categorias, pagos com créditos e dados ganhos em missão.
- **O que levar:** cada agente escolhe na base uma arma, uma defesa e dois consumíveis. O que não for usado volta ao estoque de quem embarcar.
- **Melhorias:** cinco, permanentes e pequenas, sempre abaixo do que uma classe faz.
- **Uniformes:** cinco, só na aparência. A cor de cada agente continua por cima.
- **Os dez menus da especificação:**

| Menu | Onde |
|---|---|
| Tela inicial | Ao entrar no jogo |
| Seleção de missão e formação de grupo | Painel de missões |
| Loja e inventário | Balcão de equipamentos |
| Classes, progressão e estatísticas | Terminal do agente |
| Arquivo de experimentos | Menu (tecla M) e Terminal do agente |
| Configurações | Menu e tela inicial |

- **Opções:** seis volumes, claridade, campo de visão, tamanho da interface, balanço da câmera, sensibilidade do mouse e corrida sem segurar a tecla. Guardadas com o progresso.
- **Arquivo:** fichas das criaturas vistas e documentos lidos.
- **Sinalizar (tecla T):** a equipe vê a marca, com o nome do que foi apontado.
- **Como jogar** e **Créditos**, com a atribuição que a licença do modelo do Observador exige.
- **Sons da interface:** botões, avisos, compras e sinais.

### Decisões

- **Equipamento é desbloqueio, consumível é estoque.** Perder uma arma cara a cada morte faria todos deixarem a deles na base.
- **Escudo e detector ocupam o lugar da lanterna.** Levar um deles é abrir mão de luz, e não uma vantagem de graça.
- **Quem parte sozinho continua recebendo o kit de revivificação**, que fica com um dos dois espaços de consumível. O que não couber por causa disso não sai do estoque.
- **Nada custa Robux.** A especificação só prevê isso para aparência, e a decisão fica para a publicação.
- **A claridade tem limite:** o máximo ajuda em um monitor escuro, mas não acende o laboratório.

### Testado

Em 29/12/2026, tudo sobre a versão final.

| Teste | Resultado |
|---|---|
| Fora do Studio: unidade, posturas, eventos, som e luz | 79, 14, 16 e 7, sem falhas |
| Fora do Studio: progressão e loja | 17 e 13, sem falhas |
| Fora do Studio: arquivo, módulos e geração de mapas | 13, 18 e 6, sem falhas |
| No Studio, loja, menu e opções | 13 de 13 |
| No Studio, classes: sozinho e a dois | 15 de 15 e 7 de 7 |
| No Studio, missão e ciclo completo | 30 de 30 e 8 de 8 |
| No Studio, Observador e Rastejante | 17 de 17 e 10 de 10 |
| No Studio, acontecimentos, sons e combate | 10 de 10, 12 de 12 e 14 de 14 |
| No Studio, base e mapas sorteados | 59 de 59 e 14 de 14 |
| No Studio, derrubado: sozinho e a dois | 5 de 5 e 8 de 8 |
| No Studio, grupo com dois jogadores | 7 de 7 |
| Visual | 14 telas conferidas por captura de tela |

Cinco testes precisaram de mais de uma tentativa, todos com travadas do PC na hora: um da base, um do ciclo completo, dois da missão e um do Observador. Os conjuntos da base e do ciclo completo, em que a falha se repetiu, rodaram de novo e passaram inteiros de primeira.

A miniatura giratória dos itens da loja entrou depois das capturas de tela e só passou pelo teste automático.

### Problemas encontrados e corrigidos

- Os avisos de recusa ficavam escondidos atrás das telas abertas, desde a Etapa 06.
- Sinalizar uma criatura exigia mirar no centro exato do corpo. Agora vale o corpo inteiro.

### Ainda não validado

- **As opções e as compras salvas no jogo publicado.**
- **Controle e celular:** os botões existem, mas ninguém os usou.
- **Preços**, que são uma primeira estimativa: só jogando dá para saber.

### Fora desta etapa

- Rádio com voz, gravações de áudio da história e as três armas que faltam.

## Etapa 11 – Progressão

Como experimentar cada classe está no [guia de testes](GUIA_DE_TESTE.md).

### Entregue

- **Cinco classes**, com cinco níveis cada: vantagens permanentes, uma habilidade (tecla Q) e um efeito a mais no último nível.
- **Nível de agente**, de 1 a 20, com os marcos da especificação.
- **Recompensas** em créditos, XP e dados experimentais, mostradas linha por linha no fim da missão.
- **Terminal do agente** na base: nível, saldo, criaturas registradas, histórico e classes.
- **Progresso salvo** ao fim de cada missão, a cada dois minutos e ao sair, com cadeado entre servidores e novas tentativas quando o Roblox falha.
- **Registro de criaturas:** ver uma pela primeira vez rende XP e dados.

### Decisões

- **As classes começam bloqueadas**, e os 500 créditos iniciais pagam uma. O exemplo de dados da especificação traz as cinco no nível 1, mas o texto fala em desbloquear. Para liberar todas, basta pôr `0` no primeiro custo de `ClassConfig.Levels`.
- **O nível não é guardado**, porque sai do XP: assim os dois nunca se contradizem.
- **Equipamentos comprados** ficaram para a loja, na Etapa 12.
- **Quem é da equipe e quem fez:** objetivos e retirada pagam conforme o jogador terminou (retirado, tudo; eliminado ou deixado para trás, metade) e quanto tempo esteve presente. Amostras, documentos e socorros são de quem os fez, por inteiro.
- **Quem sai antes do fim não recebe** a missão.
- **Se o progresso não puder ser lido**, o jogador é avisado e joga com um provisório, que nunca é gravado por cima do verdadeiro.

### Testado

Em 29/12/2026, com tudo junto. Só a correção da porta acionada por dois jogadores entrou depois de os conjuntos de classes, de ciclo completo e de derrubado a dois terem rodado; o de grupo, que a cobre, rodou depois dela.

| Teste | Resultado |
|---|---|
| Fora do Studio: unidade, posturas, eventos, som e luz | 79, 14, 16 e 7, sem falhas |
| Fora do Studio: níveis, recompensas e progresso salvo | 17 de 17 |
| Fora do Studio: arquivo, módulos e geração de mapas | 13, 18 e 6, sem falhas |
| No Studio, classes, habilidades e recompensas | 15 de 15 |
| No Studio, classes com dois jogadores | 7 de 7 |
| No Studio, missão e ciclo completo | 30 de 30 e 8 de 8 |
| No Studio, Observador e Rastejante | 17 de 17 e 10 de 10 |
| No Studio, acontecimentos, sons e combate | 10 de 10, 12 de 12 e 14 de 14 |
| No Studio, base e mapas sorteados | 59 de 59 e 14 de 14 |
| No Studio, derrubado: sozinho e a dois | 5 de 5 e 8 de 8 |
| No Studio, grupo com dois jogadores | 7 de 7 |
| Visual | Telas e marcas conferidas por captura de tela |

O progresso salvo é testado com um armazenamento que falha, fica preso a outro servidor e devolve dados estragados de propósito.

### Problemas encontrados e corrigidos

- As marcas do scanner e do pulso sumiam de vez depois que o personagem renascia.
- Em janelas menores, o mostrador da habilidade cobria o inventário, e as telas grandes ficavam por baixo dos botões do Roblox. Agora toda tela encolhe até caber.
- A sala de extração estava quase preta desde a Etapa 10B, mesmo com energia. A lâmpada dela ficou mais forte: é onde a equipe espera a retirada.
- Dois jogadores que acionavam a mesma porta quase juntos a abriam e fechavam de volta. O defeito veio do conserto das portas, em 24/12.
- O serviço de portas passou a ignorar o molde guardado fora do mapa. Marcado como aberto por um teste, ele fazia as portas seguintes nascerem abertas só no nome.

### Limites conhecidos

- No Studio, o progresso fica só na memória. A gravação de verdade só pode ser conferida no jogo publicado.

### Ainda não validado

- **O DataStore de verdade**, no jogo publicado.
- **Três a seis jogadores, controle e celular.**
- **Equilíbrio:** se alguma classe é forte ou fraca demais, só jogando dá para saber.

## Etapa 10B – Som e iluminação

Acrescentada depois de jogar: o jogo não parecia de terror. Adianta parte da Etapa 12.

### Som

São 51 sons, feitos de 65 gravações, todas da biblioteca que o Roblox oferece a qualquer jogo: nada foi enviado à conta.

| O quê | Como soa |
|---|---|
| Observador | Passos graves que se ouvem a 95 studs; rosna quando desconfia e ruge quando decide caçar |
| Rastejante | Patas que estalam, chiado e um grito agudo; dentro dos dutos, o metal geme por onde ele passa |
| Portas | Deslizam, trancam e levam pancadas quando algo as força |
| Agentes | Passos, mais altos ao correr; lanterna, recarga, disparos, dor e queda, também os dos colegas |
| Lugar | Gerador, lâmpadas que zumbem, sirenes, vazamento e queda de energia |
| Clima | Fundo grave constante, estalos distantes, e um batimento que acelera com o perigo até virar perseguição |

- **Paredes e portas fechadas abafam:** dá para saber se o passo vem do seu corredor ou da sala ao lado.
- **Cada gravação foi medida no jogo**, e o volume é calculado a partir disso: nenhuma estoura nem some.

### Iluminação

- Corredores na reserva até o gerador ser ligado; com ele, a luz mais que dobra.
- Um em cada quatro corredores tem as lâmpadas queimadas, e outros falham. Nunca os vizinhos da entrada.
- Lâmpadas de alcance mais curto, com sombra entre uma e outra, neblina mais densa e tom mais frio.

**Defeito antigo corrigido, da Etapa 04:** quem se afastava de uma sala apagada e voltava a encontrava acesa no brilho máximo. O Roblox descarrega o que está longe e o traz de volta como peças novas, e o controle das luzes continuava mandando nas antigas.

### Testado

Os 12 conjuntos de testes no Studio passaram em 29/12/2026, com exceção dos dois que usam dois jogadores, que o PC não aguentou por falta de memória. Eles foram repetidos depois, já com a Etapa 11: os números estão na tabela dela. A iluminação foi conferida por captura de tela.

## Etapa 10 – Eventos e EX-027

O que testar jogando está no [guia de testes](GUIA_DE_TESTE.md).

### EX-027, o Rastejante

| | O Observador | O Rastejante |
|---|---|---|
| Como percebe | Vê de longe quem se mexe | Ouve de longe; percebe de perto, em qualquer direção |
| Velocidade na perseguição | 19 | 22 no escuro, 17 no claro |
| Por onde anda | Corredores e portas | Também pelos dutos, para distâncias longas |
| Dano e vida | 35 e 320 | 22 e 170 |
| Ponto fraco | O olho | A boca, que fica à mostra quando ele caça, encara ou está atordoado |
| O que o detém | Ficar parado, correr | A luz da lanterna; a pistola, por mais tempo |

- **Lanterna:** firme sobre ele, faz que se encolha e, depois de 0,9 s, fuja por 12 s. Cada espantada gasta 14 da bateria e o deixa mais teimoso, até 2,4 s. Duas lanternas juntas agem em dobro.
- **Dutos:** há bocas de duto em 11 dos 15 módulos. Antes de ele sair, a grade treme e solta pó por 1,6 s, e ele prefere uma saída com ninguém a menos de 12 studs.
- **Quando aparece:** desde o começo na missão Falha de contenção; nas outras, pelo acontecimento Contenção violada. Reativar a contenção o recolhe e impede novas fugas.
- **Corpo:** 58 peças do próprio Roblox, movidas por cálculo, com seis pernas que pisam no chão sem escorregar. Nada foi enviado à conta.

### Acontecimentos

| Acontecimento | Aviso | Duração | Resposta |
|---|---|---|---|
| Apagão | Luzes falham por 5 s | 75 s | Gerador |
| Contenção violada | Luz vermelha na contenção por 8 s | 150 s | Contenção, lanterna |
| Alarme falso | Luzes falham por 4 s | 45 s | Console da segurança |
| Vazamento químico | Vapor por 6 s | 60 s | Evitar; descontaminante |
| Bloqueio de segurança | Luzes amarelas nas portas por 6 s | 50 s | Console da segurança |

Cada um também aparece no alto da tela, com o lugar e o que fazer.

**Nunca acontecem juntos:** apagão ou bloqueio com o EX-027 solto, apagão com bloqueio, e bloqueio com vazamento. No máximo dois ao mesmo tempo; quem joga sozinho, ou tem um colega derrubado, enfrenta menos. Nada começa depois de chamada a retirada, e ela libera as portas trancadas.

### Testado

| Teste | Resultado |
|---|---|
| Fora do Studio: unidade, posturas, eventos | 79, 14 e 16, sem falhas |
| Fora do Studio: arquivo, módulos e geração de mapas | 13, 18 e 6, sem falhas |
| No Studio, Rastejante | 10 de 10 |
| No Studio, acontecimentos | 10 de 10 |
| No Studio, Observador e combate | 14 de 14 e 14 de 14 |
| No Studio, missão e ciclo completo | 29 de 29 e 8 de 8 |
| No Studio, mapas sorteados e base | 14 de 14 e 57 de 57 |
| No Studio, derrubado sozinho | 5 de 5 |
| No Studio, dois jogadores: socorro e grupo | 8 de 8 e 7 de 7 |
| Combinações proibidas | Nenhuma em 4 mil partidas simuladas |
| Portas trancadas | Em 60 mapas sorteados, nenhum lugar essencial perdeu o caminho |
| Desempenho da IA | Rastejante: 0,16 ms por decisão em média, pior caso 1,0 ms |
| Quadros por segundo | Um Rastejante a mais, com duas criaturas e dois agentes à vista: de 51,4 para 49,3 em média |
| Visual | Posturas, dutos e avisos conferidos por captura de tela |

### Problemas encontrados e corrigidos

- O arquivo do jogo usava o chat antigo do Roblox, que não funciona mais: ninguém conseguiria conversar.
- Recolhido, o Rastejante às vezes parava em frente ao duto sem entrar.
- Atordoado, ele escondia a boca, que é o ponto fraco. Agora joga a cabeça para trás.
- A névoa do vazamento não aparecia com a qualidade gráfica baixa.
- O bloqueio só teria o que trancar em 17 de 60 mapas. Agora também tranca salas comuns vazias, e há porta para isso em todos.
- O aviso dizia só "Corredor". Agora diz de que sala o corredor fica perto.

### Ajustes depois de jogar, em 24/12/2026

Relatado: as portas não fechavam, e o monstro não enxergava de longe.

**Portas: o defeito.** Na primeira vez que uma porta do laboratório era aberta, as folhas dela iam para o centro do mapa e não voltavam. A porta "fechava" só no registro do jogo: o vão continuava aberto, e o monstro passava por ele. O servidor anotava a posição fechada também no molde das portas, e toda cópia herdava a do molde. Os testes não viam isso porque mediam as folhas em relação a essa anotação; agora medem em relação à porta.

| | Antes | Agora |
|---|---|---|
| Folhas da porta | Sumiam na primeira abertura | Abrem e fecham no lugar |
| Criatura diante de uma porta fechada | Atravessava | Força a porta, que treme, por 2,2 s |
| Clicar com a porta em movimento | O pedido se perdia | A porta obedece assim que termina de se mover |
| Algo na passagem | A porta recusava | Fecha sozinha quando a passagem fica livre, por até 4 s |
| Criatura na passagem | O aviso para fechar sumia | O aviso continua, e ela conta como algo na passagem |
| Um clique | Podia chegar duas vezes ao servidor | Vale por um |

**Visão: o defeito.** Parado para vigiar, o Observador ficava virado para onde tinha chegado, muitas vezes uma parede.

| | Antes | Agora |
|---|---|---|
| Parado, vigiando | Encarava a direção de chegada | Vira-se para os corredores mais longos, um de cada vez |
| Campo de visão | 140 graus | 190; perseguindo ou procurando, 280 em vez de 260 |
| Desconfiança no limite da visão | Metade da de perto | 65% da de perto |

**Teste incompleto**, interrompido a pedido em 24/12/2026. No código final passaram as verificações de fora do Studio e, no Studio, a missão (30 de 30, com o teste novo das portas) e o Observador (17 de 17). Falta rodar no código final: `crawler`, `events`, `combat`, `flow`, `solo`, `life`, `multi`, `lobby` e `generation`.

### Limites conhecidos

- A lanterna age pela direção do corpo do jogador, sem contar se ele olha para cima ou para baixo.
- Quantidade, duração e dificuldade são uma primeira estimativa, sem partidas reais para ajustar (Etapa 13).
- Dos acontecimentos da especificação, faltam interferência de rádio, energia instável, movimento detectado e experimento desconhecido. A primeira versão pede cinco.
- Com mais de dois jogadores, os acontecimentos não foram testados.

## Etapa 09B – Visual dos monstros e personagens

### Observador mais difícil

Mudança pedida depois de jogar em 23/12/2026: ele não assustava, demorava a notar o jogador, era lento e não via quem estava longe no mesmo corredor.

| | Antes | Agora |
|---|---|---|
| Perseguição | 13 studs/s, menos que quem anda (16) | 19: alcança quem anda, mas não quem corre (24) |
| Patrulha | 7 | 9; investigando, 14 |
| Visão com energia | 70 studs | 120 |
| Visão sem energia | 38 | 80 |
| Tempo para travar em quem se mexe, a 50 studs | 2,5 s | 1,2 s, com perto de 1 s de olho amarelo para reagir |
| Desconfiado | Parava onde estava | Chega perto devagar, até 10 studs, e encara |
| Quem dobra uma esquina | Era esquecido logo | É seguido até onde foi visto pela última vez |
| Golpe | Parava para preparar, e quem andava saía do alcance | Prepara avançando; depois do golpe fica lento por 1,1 s |
| Sono no começo da missão | 40 s | 20 s |

Continua valendo a regra dele: quem fica parado a tempo é deixado em paz.

Também foi corrigido um defeito antigo: ao perder alguém de vista, ele às vezes ficava encarando o nada em vez de sair procurando.

Testado em 23/12/2026: 74 testes de unidade; no Studio, criatura 11 de 11, combate 13 de 13, socorro com dois jogadores 8 de 8 e derrubado sozinho 5 de 5. No escuro, com o jogador a 68 studs, o primeiro golpe levou 5,8 s. Desempenho da IA: 0,24 ms por decisão em média, pior caso 1,2 ms.

### Corpo do Observador

Escolhido em 23/12/2026: o [Lesser Cyclops Variant Rig](https://sketchfab.com/3d-models/lesser-cyclops-variant-rig-40d31731af1b46b59addd81ed5750db0), de SuperKapoo913, grátis e com licença CC BY 4.0. O crédito está em [CREDITOS.md](../CREDITOS.md).

| Parte | Situação |
|---|---|
| Modelo preparado: 18.164 triângulos, 52 ossos, escala do jogo | Pronto, em `assets/models/Observer.glb` |
| Posturas: agachado, vigiando, andando, investigando, desconfiado, procurando, perseguindo, atacando, atordoado, caindo, caído e levantando | Prontas e conferidas no Blender sobre o modelo |
| Olho, facho de luz e área de acerto acompanhando o corpo | Prontos |
| Reação a ser atingido | Pronta |
| Malha dentro do jogo | Pronta. Enviada à conta em 23/12/2026; o jogo usa `assets/models/Observer.rbxm` |

A malha já traz o globo ocular; por cima dele há só uma pupila acesa, que muda de cor com o estado.

Testado em 23/12/2026 com a malha: 81 testes de unidade; no Studio, criatura 13 de 13, combate 14 de 14, derrubado sozinho 5 de 5, socorro com dois jogadores 8 de 8, missão 29 de 29, ciclo completo 8 de 8, base 56 de 56, geração 14 de 14 e grupo 7 de 7. Desempenho da IA: 0,48 ms por decisão em média, pior caso 1,5 ms. As posturas foram conferidas por captura de tela.

O primeiro desenho da malha travava o jogo por 0,5 s; agora acontece atrás da tela de carregamento.

Corrigido junto: o disparo saía da cabeça do avatar, 0,6 stud abaixo da câmera, e acertava abaixo da mira. Agora sai de onde o jogador enxerga.

### Agentes

| Parte | O que há |
|---|---|
| Uniforme | Colete, ombreiras, mochila, cinto e proteções sobre o avatar de cada um, com uma cor para cada um dos seis agentes e o número nas costas. Rosto, cabelo e chapéu continuam os do jogador |
| Identificação | O mesmo número, na mesma cor, na lista da equipe. Uma tira acesa na mochila aparece no escuro |
| Derrubado | Rasteja apoiado nos cotovelos, arrastando uma perna; senta-se enquanto é socorrido; levanta-se passando por um joelho no chão |
| Quem socorre | Ajoelha-se, com as mãos no colega |
| Primeira pessoa | Mãos com luvas seguram cada item, com a cor do agente no punho. Na recarga, a mão esquerda traz a carga até a arma |
| Efeitos da criatura | Respiração visível, mais rápida na perseguição; poeira ao correr; pó ao ser atingida |

Corrigido durante a conferência visual: quem caía via na própria tela o número das costas, ao contrário.

Testado em 24/12/2026: 85 testes de unidade; no Studio, base 57 de 57, missão 29 de 29, criatura 14 de 14, combate 14 de 14, geração 14 de 14, ciclo completo 8 de 8, socorro com dois jogadores 8 de 8, grupo 7 de 7 e derrubado sozinho 5 de 5. Uniforme, posturas, mãos e recarga foram conferidos por captura de tela, no avatar padrão do Roblox e no de quem desenvolve, em três tamanhos.

### Desempenho

Quadros por segundo no mesmo corredor e no mesmo PC, contra a versão de antes desta etapa. São duas sessões de três medidas para cada uma, com a janela na frente; o Studio limita a 60.

| | Antes da etapa | Agora |
|---|---|---|
| Corredor vazio | 59,9 | 60,2 |
| Duas criaturas e dois agentes, média | 57,4 | 54,2 |
| Pior das medidas | 50,9 | 49,8 |

A queda média é de 5%, dentro do limite de 10%. Na última medida de cada sessão, com o PC mais quente, ela chega a 14%. Os dois agentes da medição são cópias paradas, não jogadores conectados.

Na primeira medição a queda passava do limite. O que pesava, e foi corrigido:

- **Mãos em primeira pessoa:** 41 peças movidas duas vezes por quadro custavam 4 ms. Têm 30, movidas de uma vez, e o custo ficou perto de zero.
- **Sombras da criatura:** só a mais próxima da câmera as tem, e só a menos de 45 studs.

### Limites conhecidos

- Em avatares de corpo muito fora do comum, como robôs, algumas proteções dos braços e das pernas ficam afastadas do corpo.
- O uniforme e as posturas são feitos para avatares R15, o tipo que a [publicação](PUBLICACAO.md) deve usar. Não foram testados em R6.

## Etapa 09 – Multiplayer

### Entregue

- **Derrubado:** na missão, um golpe fatal derruba em vez de matar. O jogador rasteja, não usa armas nem aciona nada, e as criaturas perdem o interesse nele. Pode pedir ajuda com H.
- **Socorro:** um colega segura E por 5 segundos e gasta um kit de revivificação, item novo; há de 1 a 2 em cada mapa. Vale o kit de quem socorre ou o do derrubado.
- **Sem revivificação infinita:** cada socorro gasta um kit, e o tempo de espera cai de 60 para 45 e 30 segundos. Na quarta queda, o jogador é eliminado na hora.
- **Sozinho:** quem parte sem equipe leva um kit e pode usá-lo em si mesmo. Antes, morrer sozinho só levava ao renascimento.
- **Eliminado e espectador:** larga tudo o que carregava e acompanha os colegas em terceira pessoa, trocando com um clique. Quem já embarcou também pode acompanhar.
- **Equipe na tela:** lista com a vida e o estado de cada colega, e um marcador sobre quem caiu, visível através das paredes.
- **Missão fracassada:** se ninguém mais puder se levantar, a missão acaba. Os resultados mostram o que houve com cada um e quantos socorros fez.
- **Saídas no meio:** a retirada não espera por eliminados, e quem sai e volta não recupera quedas nem recebe outro equipamento inicial.
- **Reiniciar o personagem** pelo menu do Roblox fica desligado na missão, para ninguém ser eliminado sem querer.

### Testado

| Teste | Resultado |
|---|---|
| Unidade (inclui 4 desta etapa) | 69 de 69 |
| Arquivo, módulos e geração | 11, 18 e 6, sem falhas |
| No Studio, derrubado sozinho | 5 de 5 |
| No Studio, dois jogadores: socorro, eliminação, espectador e saída no meio | 8 de 8 |
| No Studio, disputa de itens, grupo e viagem com dois jogadores | 7 de 7 |
| No Studio, combate e equipamentos | 13 de 13 |
| No Studio, criatura | 10 de 10 |
| No Studio, laboratório e ciclo completo | 29 de 29 e 8 de 8 |
| No Studio, base e mapas sorteados | 56 de 56 e 14 de 14 |
| Desempenho da IA | 0,22 ms por decisão em média; pior caso 0,8 ms |
| Visual | Derrubado visto por ele e pelo colega, marcador, lista da equipe e espectador conferidos por captura de tela |

### Problemas encontrados e corrigidos

- No Studio, ao recomeçar uma missão, o tamanho escolhido em `StudioMapSize` era ignorado e vinha sempre um mapa médio.
- O colega via de pé quem tinha sido derrubado: o Roblox trocou o tipo das juntas dos personagens. A pose agora é feita em cada cliente, como ele recomenda, e o teste com dois jogadores confere isso.
- O nome do jogador aparecia duas vezes sobre quem caiu.

### Limites conhecidos

- O derrubado aparece deitado, mas com a animação comum de andar. As animações próprias são da Etapa 09B.
- O marcador e os avisos ainda não têm som (Etapa 12).
- Os socorros já são contados, mas só valerão recompensa na Etapa 11.
- Quem perde a conexão não tem como voltar à missão pela base; só entraria de novo por um amigo que esteja nela.
- Testado com até dois jogadores ao mesmo tempo, o que a memória deste PC permite. Com seis, fica para a Etapa 13.

## Etapa 08 – Combate

### Entregue

- **Pistola de contenção:** atordoa. Atordoamentos seguidos duram cada vez menos, e o efeito volta ao normal depois de 25 segundos sem usar.
- **Rifle experimental:** causa dano. No olho do Observador, de frente, o dano dobra.
- **O Observador cai, mas não morre:** com a vida zerada, fica caído por 60 segundos e se levanta com a vida cheia.
- **Munição:** cada arma tem a sua, gasta um espaço de consumível e precisa ser recarregada. O disparo faz barulho e atrai as criaturas.
- **Lanterna:** todos começam a missão com uma. A bateria gasta acesa e recarrega apagada.
- **Detector de movimento:** na mão, mostra num radar quem se mexe a até 60 studs.
- **Escudo portátil:** na mão, segura três golpes de frente e atordoa por instantes quem ataca. Pelas costas não protege.
- **Dispositivo de distração:** lançado, chama as criaturas por 10 segundos.
- **Item na mão:** visível em primeira pessoa e no personagem, para os outros jogadores.
- **Segurança:** o cliente envia só a direção da mira. Arma, munição, ritmo, alcance, paredes e dano são decididos no servidor.

### Testado

| Teste | Resultado |
|---|---|
| Unidade | 65 de 65 |
| Arquivo, módulos e geração | 11, 18 e 6, sem falhas |
| No Studio, combate e equipamentos | 13 de 13; o da lanterna só passou na terceira tentativa, com travadas de quadro nas duas primeiras |
| No Studio, criatura | 10 de 10 |
| No Studio, laboratório | 29 de 29; o da passagem secreta só passou na repetição, depois de 12 travadas de quadro |
| No Studio, ciclo completo | 8 de 8 |
| No Studio, base e mapas sorteados | 56 de 56 e 14 de 14 |
| No Studio, dois jogadores | 7 de 7 |
| Desempenho da IA | 0,26 ms por decisão em média; pior caso 1,1 ms |
| Visual | Conferido por captura de tela |

### Problemas encontrados e corrigidos

- Em primeira pessoa, o item na mão tapava boa parte da tela: agora é desenhado com metade do tamanho.
- O radar do detector ficava em cima do próprio aparelho: subiu para o meio da lateral.
- Um erro de escrita num teste deixava o Studio parado até o tempo limite. Os testes do jogo agora são compilados antes, e a sessão termina na hora se um deles não carregar.

### Limites conhecidos

- Ainda não há sons: tiro, recarga e detector são mudos (Etapa 12).
- São duas das cinco armas da especificação. Faltam a arma tranquilizante, o dispositivo eletromagnético e a arma de pulso.
- Dos equipamentos, faltam o scanner biológico, o kit de revivificação (Etapa 09) e o bloqueador eletrônico.
- Em primeira pessoa aparece só o item, sem mãos nem braços.
- As armas só existem na missão: ainda não dá para experimentá-las na sala de treinamento da base.
- Dano, munição e quantidades são uma primeira estimativa, sem partidas reais para ajustar (Etapa 13).

## Etapa 07 – EX-001, o Observador

### Entregue

- **O Observador:** criatura alta e magra que só enxerga o que se mexe. Quem fica parado à vista faz a desconfiança cair; de muito perto, nada adianta.
- **Olho que comunica o estado:** branco quando procura, amarelo quando desconfia, vermelho quando persegue, azul quando atordoado. O olho também é um facho de luz que mostra para onde ele olha.
- **Os nove estados da especificação:** dormindo, patrulhando, investigando, desconfiado, perseguindo, atacando, procurando, retornando e atordoado. Ao chegar a um ponto de patrulha, fica parado vigiando de 4 a 10 segundos.
- **Percepção:** cone de visão, distância, paredes, movimento, escuridão (enxerga menos sem energia) e ruídos.
- **Ruídos:** passos (correr faz muito mais barulho), portas, item largado, gerador religado e o alarme da retirada, que chama a criatura de qualquer ponto do mapa.
- **Navegação:** caminhos do Roblox, porta aberta só quando está no caminho, e nova rota quando trava.
- **Na missão:** 1 Observador nos mapas pequenos e médios, 2 nos grandes. Ele dorme nos primeiros 40 segundos.

### Testado

| Teste | Resultado |
|---|---|
| Unidade (inclui 11 da criatura) | 54 de 54 |
| Arquivo, módulos e geração | 11, 18 e 6, sem falhas |
| No Studio, a criatura na planta fixa | 10 de 10 |
| No Studio, ciclo completo e laboratório | 8 e 29, sem falhas |
| Desempenho da IA | 0,18 ms por decisão em média; pior caso 0,6 ms |
| Visual | Conferido por captura de tela |

### Problemas encontrados e corrigidos

- O corpo carregava com todas as peças juntas no centro: o olho ficava dentro da cabeça. As soldas agora guardam o encaixe, e o teste do arquivo confere isso.
- A criatura abria toda porta próxima, mesmo sem passar por ela.
- A criatura investigava o barulho da própria porta, em vez do ruído que a chamou.

### Limites conhecidos

- Ainda não há sons: nem passos da criatura, nem o grito do ataque (Etapa 12; o documento de ideias sugere adiantar).
- O corpo é feito de blocos e não tem animação.
- Ao morrer, o jogador renasce na entrada (Etapa 09).
- Sem armas, a única defesa é parar, fugir ou fechar portas (Etapa 08).

## Etapa 06 – Missões

### Entregue

- **Base da A.R.C.:** recepção, sala de comando, preparação e treinamento, com painéis de missão.
- **Grupos de até 6:** criar, entrar, confirmar, sair e convidar amigos. Só o líder escolhe a missão e o tamanho e inicia, e só com todos prontos.
- **Três missões:** recuperação biológica, falha de contenção e investigação. Cada uma tem objetivos principais e dois secundários sorteados.
- **Objetivos:** religar o gerador (a missão começa com as salas no escuro, só com luz de emergência), entregar amostras, reativar a contenção, ler documentos e achar a sala oculta.
- **Console da segurança:** abre e fecha portas à distância, sem mostrar a passagem secreta.
- **Extração barulhenta:** 60 segundos de alarme, embarque de quem estiver na sala e espera pelos atrasados. Se ninguém embarcar, pode ser chamada de novo.
- **Telas:** carregamento, objetivos, documentos, console e resultados.
- **História:** dez documentos em cinco partes; dois deles só na sala oculta.
- **Viagem no jogo publicado:** cada grupo ganha um servidor reservado, e a missão escolhida vai por um registro no servidor, nunca pelo cliente. Falha na viagem devolve o grupo à base.
- **No Studio:** a missão roda no mesmo servidor, para o ciclo inteiro ser jogável com F5.

### Testado

| Teste | Resultado |
|---|---|
| Unidade | 43 de 43 |
| Arquivo montado, módulos e geração | 10, 18 e 6, sem falhas |
| No Studio, ciclo completo (base, grupo, três missões, volta) | 8 de 8; duas missões só passaram na repetição, depois de 19 a 38 travadas de quadro |
| No Studio, como base (Etapas 01 a 03) | 56 de 56 |
| No Studio, missão com planta fixa e mapas sorteados | 29 e 14, sem falhas |
| No Studio, com 2 jogadores (grupo, missão juntos, embarque e volta) | 7 de 7 |
| Visual | Painel de missões, carregamento, sala sem energia, documento, alarme e resultados conferidos por captura de tela |

### Problemas encontrados e corrigidos

- A forma de reservar servidores que eu planejava está obsoleta. A atual foi conferida na documentação oficial do Roblox.
- Com pouca memória, o Studio pede um clique antes de abrir, e os testes ficavam parados. O executor de testes agora responde a esse aviso, só nas janelas que ele mesmo abre.
- Uma retirada interrompida continuava contando e atrapalhava a partida seguinte.
- A lista de objetivos ficava atrás da lista de jogadores do Roblox; foi para o lado esquerdo.

### Ainda não validado

- **Teletransporte de verdade:** só funciona com o jogo publicado (ver [Publicação privada](PUBLICACAO.md)).
- **Convite de amigos:** também só no jogo publicado.
- **Três a seis jogadores juntos.**

### Limites conhecidos

- Ao morrer, o jogador renasce na entrada da missão. Derrubado, eliminado e espectador são da Etapa 09.
- A missão não tem como falhar: sem criaturas, só termina com a extração.
- O alarme ainda não tem som (Etapa 12).
- As recompensas aparecem só como resultado na tela; salvar créditos e XP é da Etapa 11.

## Etapa 05 – Geração procedural

### Entregue

- Mapas sorteados em três tamanhos, reproduzíveis por semente, dentro e fora do Roblox.
- Regras de qualidade: extração distante, ao menos uma volta por mapa, salas obrigatórias, sala secreta que nunca é passagem necessária e nenhum corredor sem saída.
- Itens, três amostras, pontos de criaturas e corredores contaminados distribuídos pela semente.
- Conferência de caminhos no mapa construído, com nova tentativa e planta fixa de reserva.
- Os jogadores só entram quando o mapa está aprovado.
- Desenho do mapa no terminal.

### Testado

| Teste | Resultado |
|---|---|
| Unidade | 36 de 36 |
| Arquivo montado | 9 de 9 |
| Módulos | 18 de 18 |
| Geração | 1.500 mapas (1.000 médios, 250 pequenos e 250 grandes), todos válidos e diferentes |
| No Studio, mapas sorteados | 14 de 14, com 9 sementes |
| No Studio, planta fixa | 29 de 29 |
| No Studio, como base | 56 de 56 |
| Visual | Corredores de um mapa sorteado conferidos por captura de tela |

Os mapas são conferidos por um verificador independente do gerador, que também reprova mapas estragados de propósito. No jogo, o navegador do Roblox achou caminho até todos os módulos, com as portas fechadas e abertas, e o personagem andou da entrada até a extração de um mapa sorteado.

### Médias por tamanho

| Tamanho | Módulos | Voltas | Distância até a extração |
|---|---|---|---|
| Pequeno | 17,9 | 1,2 | 5,8 módulos |
| Médio | 24,7 | 1,6 | 7,3 módulos |
| Grande | 33,4 | 2,6 | 8,6 módulos |

### Problemas encontrados e corrigidos

- Com a porta aberta, uma criatura larga passava ou não conforme a posição da porta no mapa. Todo cálculo de caminho usa agora o mesmo corpo, com folga.

### Limites conhecidos

- A conferência dos caminhos leva de 2 a 13 segundos neste PC, e nesse tempo o jogador espera sem ver nada. A tela de carregamento é da Etapa 06.
- Toda partida usa o tamanho médio, até a escolha de missão (Etapa 06).
- Os mapas grandes não foram construídos dentro do jogo, só validados fora dele.
- O interior de cada sala é sempre igual.

## Etapa 04 – Primeiro laboratório

### Entregue

- 15 módulos do Complexo Biológico: entrada, extração, quatro corredores, administração, almoxarifado, arquivo, segurança, energia, enfermaria, laboratório, contenção e sala secreta.
- Pontos de recurso, de objetivo e de surgimento de experimentos em cada módulo.
- Luminárias firmes, com falha e queimadas, que o servidor pode desligar.
- Iluminação de terror na missão e clara na base.
- Regras de encaixe e montagem no servidor, com portas nomeadas, passagem secreta e vãos selados.
- Uma planta fixa com todos os módulos, para percorrer.
- Os personagens só surgem depois que o mapa existe.

### Testado

| Teste | Resultado |
|---|---|
| Unidade | 36 de 36 |
| Arquivo montado | 9 de 9 |
| Módulos, um a um | 18 de 18 |
| No Studio, como missão (Etapas 01 e 04) | 29 de 29 |
| No Studio, como base (Etapas 01 a 03) | 56 de 56 |
| No Studio, com 2 jogadores (Etapa 03) | 5 de 5 |
| Visual | 12 dos 15 módulos conferidos por captura de tela nesta etapa |

O verificador de módulos também foi testado ao contrário: reprova nove tipos de defeito criados de propósito. Dentro do jogo, o personagem andou da entrada até a extração, e o navegador do Roblox encontrou caminho até todos os pontos de surgimento.

### Desempenho medido

No PC de desenvolvimento (8 GB de memória, com outro Studio aberto), com a janela na frente: 44 FPS no cruzamento, 39 na contenção e 38 na enfermaria, com travadas ocasionais de até 0,16 s. O mapa inteiro é montado em 0,2 s. Falta medir em outros computadores e em celular.

### Problemas encontrados e corrigidos

- Itens nasciam 0,4 stud acima dos móveis.
- As portas abertas deixavam 5,5 studs livres, pouco para uma criatura larga. Agora deixam os 6 inteiros.

### Ainda não validado

- **Aparência de um corredor:** o cruzamento e a contaminação foram vistos na Etapa 05; falta o corredor de canto.
- **Vários jogadores no laboratório:** o teste com dois jogadores roda na base.

### Limites conhecidos

- Ao entrar, a tela fica escura por alguns segundos, enquanto o Roblox calcula as luzes. A tela de carregamento da missão (Etapa 06) vai cobrir isso.
- Os corredores contaminados da especificação são um acréscimo que pode ser posto em qualquer corredor, e não um módulo à parte.
- A posição do gerador, do console e do painel de extração já está marcada, mas eles ainda não funcionam (Etapa 06).
- A lanterna é um equipamento da Etapa 08; até lá, a luz mínima permite achar o caminho.

## Etapa 03 – Interações

### Entregue

- Avisos de interação com tecla, ação e nome do objeto, escondidos atrás de paredes.
- Portas de correr, comuns e trancadas. Não fecham sobre alguém.
- Painéis que acionam mecanismos por canal, com tempo de segurar opcional.
- Coleta de itens e inventário de cinco espaços, com miniaturas, escolha, uso e largada.
- Três itens: kit médico, descontaminante e amostra biológica.
- Quem morre ou sai larga o que carregava onde estava.
- Área de treino na base provisória e gerador de cenário com peças reutilizáveis.

### Testado

| Teste | Resultado |
|---|---|
| Unidade | 33 de 33 |
| Arquivo montado | 9 de 9 |
| No Studio, como base (Etapas 01 a 03) | 56 de 56 |
| No Studio, como missão (Etapa 01) | 19 de 19 |
| No Studio, com 2 jogadores | 5 de 5 |
| Visual | Conferido por captura de tela no PC |

Com dois jogadores, ambos pegaram o mesmo item no mesmo instante cinco vezes, e só um o recebeu em cada uma. O servidor também recusou acionar um painel através da parede e uma porta de longe.

### Decisões

- **Correção na Etapa 02:** um salto de posição às vezes rendia até 30 studs antes de ser desfeito. Agora o jogador volta para antes do salto inteiro.
- O inventário foi adiantado da Etapa 08, porque a coleta precisa de um destino. Armas e equipamentos de defesa continuam nela; seus dois espaços já aparecem, vazios.
- Os modelos dos itens ficam em `ReplicatedStorage.Assets`, e não em `ServerStorage`, porque o HUD os usa nas miniaturas.

### Ainda não validado

- **Teclas reais.** Os testes acionam os avisos e os itens pelo código; E, clique, G, números e roda do mouse precisam ser conferidos à mão.
- **Controle e toque.** Implementados, sem teste.
- **Três a seis jogadores.** Este PC mal sustenta duas janelas.

### Limites conhecidos

- O item escolhido não aparece na mão do personagem. Isso entra com as armas, na Etapa 08.
- Portas e itens ainda não têm som (Etapa 12).

## Etapa 02 – Personagem

### Entregue

- Primeira pessoa, com balanço leve ao andar e campo de visão mais aberto na corrida. O balanço e a abertura respeitam a opção de reduzir movimento.
- Corrida com gasto de energia, pausa, recuperação e exaustão: quem zera só volta a correr a partir de 25.
- Vida sem regeneração automática.
- Contaminação, que reduz a energia máxima e a recuperação e tira a cor da tela.
- Efeitos temporários de velocidade e energia, para equipamentos e criaturas.
- Conferência de deslocamento no servidor: velocidade e posição adulteradas são desfeitas.
- HUD com vida, energia e contaminação.
- Na base provisória, uma área que contamina e outra que trata.

### Testado

| Teste | Resultado |
|---|---|
| Unidade | 25 de 25 |
| Arquivo montado | 6 de 6 |
| No Studio, como base (Etapas 01 e 02) | 39 de 39 |
| No Studio, como missão (Etapa 01) | 19 de 19 |
| Visual do HUD | Conferido por captura de tela no PC |
| Teclado e mouse | Conferidos à mão pelo responsável do projeto |

### Problemas encontrados e corrigidos

- O Studio ignorava a posição das peças do cenário, inclusive o piso da Etapa 01. Agora usam `CFrame`, e o teste do arquivo confere isso.
- A borda vermelha de dano ficava acesa o tempo todo em qualidade gráfica baixa.

### Ainda não validado

- **Controle, toque e HUD no celular.** Estão implementados, mas só o PC foi testado.
- **Conexão ruim de verdade.** A tolerância a atraso foi testada só por cálculo. Se jogadores honestos forem puxados para trás, aumente `BurstSeconds` em `CharacterConfig`.

### Limites conhecidos

- A conferência de deslocamento não detecta voo nem saltos únicos de até 30 studs (a folga dada ao atraso da conexão), inclusive através de paredes. As ações importantes terão conferência própria de distância e obstáculos a partir da Etapa 03.
- A vida só diminui por teste, até existirem criaturas (Etapa 07). As interferências sonoras da contaminação são da Etapa 12.
- Ao morrer, o jogador renasce na base. Derrubado, eliminado e espectador são da Etapa 09.

## Etapa 01 – Estrutura inicial

### Entregue

- Projeto Rojo com a hierarquia da seção 15 da especificação.
- Inicialização ordenada do servidor e do cliente. O cliente só começa depois que o servidor está pronto.
- Papel do servidor: base ou missão.
- Rede validada: remotes declarados em um só lugar, com conferência de parâmetros e limite de frequência por jogador.
- Configurações com os valores de referência da especificação: personagem, inventário, progressão, economia e tamanho da equipe.
- Verificação automática fora e dentro do Studio.

### Testado

| Teste | Resultado |
|---|---|
| Tipos e lint | Sem avisos |
| Unidade | 15 de 15 |
| Arquivo montado | 4 de 4 |
| No Studio, como base | 19 de 19 |
| No Studio, como missão | 19 de 19 |

Dentro do jogo, o teste chama os remotes direto, como faria um cliente adulterado: tipos trocados, NaN, infinito, texto longo, argumentos a mais ou a menos e 50 pedidos de uma vez. O servidor recusou todos os inválidos e atendeu só os pedidos dentro do limite.

### Ainda não validado

- **Papel de missão em um servidor reservado real.** No Studio, o papel é escolhido por atributo. A regra usada no jogo publicado foi testada só como cálculo. Será validada na Etapa 06, que exige publicar uma experiência privada.

### Provisório

- A base é um piso com uma área de treino. A base real é da Etapa 06.
- As configurações de progressão e economia ainda não são lidas por nenhum sistema. Cada uma passa a valer na etapa correspondente.

### Pendências para quando o jogo for publicado

- Definir o tamanho do servidor nas configurações da experiência. Ele vale para a base; o limite de 6 por missão será aplicado pelo código dos grupos.
