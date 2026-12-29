# Guia de testes – Etapas 10 a 12

O que mudou, como jogar e o que conferir. Versão 0.12.0, de 29/12/2026. **Jogue com fones de ouvido:** o som agora diz de onde vem o perigo.

## 1. O que mudou

### Loja e equipamento (novo, Etapa 12)

- **Balcão de equipamentos**, na base: a tela **verde**, do outro lado do painel de missões. Também abre pelo menu e pela tela do grupo.
- **Armas, escudo e detector** se compram uma vez e são seus para sempre.
- **Kits, cargas e dispositivos** se compram por unidade. Os que você leva e não usa **voltam ao estoque** se você embarcar com eles. Se cair ou ficar para trás, perde.
- A faixa de baixo mostra **o que você leva** para a próxima missão. Escudo e detector ocupam o lugar da lanterna: é uma escolha.
- **Melhorias** são pequenas vantagens permanentes. **Aparência** são uniformes, que só mudam a cor.

### Menu, opções e arquivo (novo, Etapa 12)

- **Tela inicial** ao entrar no jogo.
- **Menu na tecla M**, também durante a missão. O jogo não para enquanto ele está aberto.
- **Opções:** seis volumes, claridade, campo de visão, tamanho da interface, balanço da câmera, sensibilidade do mouse e correr sem segurar a tecla. Ficam guardadas com o progresso.
- **Arquivo:** a ficha completa de cada criatura que você já viu, com o ponto fraco, e os documentos que já leu.
- **Sinalizar, na tecla T:** marca para a equipe o que está na sua mira, com o nome do item, do equipamento, ou **Perigo** se for uma criatura.

### Classes, níveis e recompensas

- **Terminal do agente**, na base: a tela amarela, ao lado do painel de missões. Mostra nível, créditos, criaturas registradas e as cinco classes.
- Você começa com **500 créditos**, que pagam **uma classe**. As outras se compram com o que você ganhar.
- Cada classe tem vantagens que valem o tempo todo e uma **habilidade na tecla Q**:

| Classe | O tempo todo | Habilidade (Q) |
|---|---|---|
| Segurança | Bate mais forte, recarrega antes, sofre menos | Segura todos os golpes por alguns segundos |
| Cientista | Vê o nome das criaturas; ganha mais dados | Mostra criaturas e amostras através das paredes |
| Engenheiro | Liga o gerador e os painéis mais rápido | Recarrega a lanterna e aciona quase na hora |
| Médico | Kits curam mais; socorre mais rápido | Cura você e quem estiver perto |
| Explorador | Passos mais silenciosos; vê o nome dos itens | Mostra itens e objetivos através das paredes |

- **No fim da missão**, a tela mostra o que você ganhou, linha por linha. Quem foi retirado recebe tudo; quem caiu ou ficou para trás, metade do que é da equipe.
- Ver uma criatura pela primeira vez a registra e rende experiência.
- **No Studio o progresso some ao fechar.** Ele só fica guardado de verdade no jogo publicado.

### Som e iluminação

- **Os monstros fazem barulho.** O Observador pisa pesado, rosna quando desconfia e ruge quando resolve caçar. O Rastejante estala as patas e grita; quando está nos dutos, o metal geme por cima de você.
- **O som tem lugar.** Atrás de uma parede ou porta fechada, ele sai abafado.
- **Seu coração** acelera quando o perigo está perto.
- **Está bem mais escuro.** Antes de ligar o gerador, os corredores ficam quase no breu. Alguns têm as lâmpadas queimadas. A lanterna (**F**) virou essencial.
- **As portas funcionam de verdade.** Antes elas sumiam depois da primeira abertura.

### Um monstro novo: EX-027, o Rastejante

Baixo, pálido, seis pernas, sem olhos. É o contrário do Observador:

| | Observador | Rastejante |
|---|---|---|
| Percebe | Quem se mexe à vista, de longe | O som: correr chama ele de longe |
| Ficar parado | Funciona | Só funciona se ele não estiver perto |
| Correr | Você escapa | No escuro ele quase alcança você, e o barulho o atrai |
| Anda por | Corredores e portas | Também pelos **dutos** |
| Melhor defesa | Parar a tempo | **Lanterna** apontada para ele |

As fendas do corpo dele mudam de cor: **verde** vagando, **amarelo** ouviu algo, **vermelho** caçando, **azul** atordoado.

Quando ele vai sair de um duto, a **grade treme e solta pó** por cerca de um segundo e meio. É a hora de se afastar.

### Cinco acontecimentos aleatórios

O primeiro vem entre 60 e 90 segundos do início da missão. Depois, um a cada 45 a 75 segundos. Um aviso no alto da tela diz o nome, o lugar e o que fazer.

| Acontecimento | O que acontece | Como resolver |
|---|---|---|
| **Apagão** | Um setor fica no escuro, e os consoles dele param | Religar o gerador, ou esperar 75 s |
| **Contenção violada** | O Rastejante fica solto | Reativar a contenção, ou resistir 150 s |
| **Alarme falso** | Uma sala vazia toca a sirene e atrai os monstros | Console da segurança, ou aproveitar a distração |
| **Vazamento químico** | Uma sala ou corredor contamina | Evitar o lugar por 60 s |
| **Bloqueio de segurança** | Até quatro portas trancam (luz vermelha) | Console da segurança, ou esperar 50 s |

### Outras mudanças

- A missão **Falha de contenção** já começa com o Rastejante solto. Reativar a contenção o recolhe.
- Reativar a contenção em qualquer missão impede novas fugas dele.
- O **chat** do jogo foi ativado. O arquivo usava o chat antigo, que o Roblox desligou.
- O gerador pode ser religado outra vez, durante um apagão.

## 2. Como jogar

1. Abra `build/Laboratorio.rbxl` com dois cliques e aperte **F5**. Você já começa na missão.
2. **Para as classes e o ciclo completo**, com a base e a escolha da missão, abra `build/Experiment404.rbxl`.

| Tecla | O que faz |
|---|---|
| WASD, Shift, Espaço | Andar, correr, pular |
| E | Interagir (segurar quando pedido) |
| F | Lanterna |
| Q | Habilidade da classe |
| T | Sinalizar para a equipe |
| M | Menu |
| 1 a 5, clique | Escolher e usar o item |
| R, G | Recarregar, largar |
| / | Escrever no chat |

### Atalho para testar sem esperar

Só no Studio, durante a missão: aperte **/** (ou abra o chat pelo ícone de balão, no alto da tela), escreva o comando e aperte **Enter**.

| Comando | O que faz |
|---|---|
| `/evento fuga` | Solta o Rastejante |
| `/evento apagao` | Apagão (o gerador precisa estar ligado) |
| `/evento vazamento` | Vazamento químico |
| `/evento alarme` | Alarme falso |
| `/evento bloqueio` | Bloqueio de segurança (o gerador precisa estar ligado) |
| `/evento pular` | Pula do aviso para o efeito, ou do efeito para o fim |
| `/evento fim` | Encerra tudo |
| `/classe medico 5` | Troca a classe na hora. Também `seguranca`, `cientista`, `engenheiro` e `explorador`, com o nível de 1 a 5 |
| `/creditos 5000` | Dá créditos. Também `/xp 1000` e `/dados 50` |

Se um comando não fizer nada, a combinação é proibida pelas regras (por exemplo, apagão com o Rastejante solto). Use `/evento fim` e tente de novo. O motivo aparece na janela **Output** do Studio.

## 3. O que testar

Marque o que funcionou e me diga o que estranhou.

### Loja, menu e opções

- [ ] Dá para entender, sem ajuda, a diferença entre comprar e levar?
- [ ] Os preços parecem justos? Use `/creditos 5000`, `/dados 50` e `/xp 2500` para experimentar tudo.
- [ ] Começar com o rifle ou com o escudo deixa a missão **fácil demais**?
- [ ] A claridade no máximo tira o medo? No mínimo, dá para jogar?
- [ ] A sensibilidade do mouse nas opções muda a câmera como você espera?
- [ ] Com o volume das criaturas mais baixo, o resto continua igual?
- [ ] A tecla T é boa para sinalizar? A marca ajuda ou polui a tela?
- [ ] O clique dos botões e o som dos avisos incomodam?

### Classes e recompensas

- [ ] A tela do agente é clara? Dá para entender o que cada classe faz antes de comprar?
- [ ] Alguma classe parece **forte demais** ou **inútil**? Use `/classe` para experimentar todas na mesma missão.
- [ ] A espera da habilidade está longa ou curta demais?
- [ ] As marcas através das paredes ajudam, ou tiram o medo?
- [ ] O que se ganha por missão parece justo? No Terminal do agente, dá vontade de juntar para o próximo nível?

### O que você relatou e foi corrigido

- [ ] As portas fecham, e continuam no lugar depois de abrir e fechar várias vezes?
- [ ] Com o monstro atrás de você, fechar a porta o segura por uns 2 segundos? A porta treme?
- [ ] O Observador percebe você de longe no corredor quando você se mexe? **Ficou difícil demais?**

### Som e iluminação

- [ ] Dá para saber de que lado vem o monstro, só ouvindo?
- [ ] O som abafado atrás da parede é perceptível?
- [ ] O escuro está bom, ou **escuro demais** para jogar?
- [ ] Algum som está alto demais, baixo demais, repetitivo ou estranho? Diga qual.
- [ ] O batimento e a música de perseguição ajudam na tensão ou cansam?

### Rastejante (comece com `/evento fuga`)

- [ ] **Ele assusta?** O corpo e o jeito de andar parecem de um monstro?
- [ ] A grade tremendo dá tempo de perceber de onde ele vai sair?
- [ ] Correr chama a atenção dele, e andar devagar longe dele não?
- [ ] A lanterna sobre ele o faz se encolher e fugir? **Está fácil demais, ou difícil demais?**
- [ ] A bateria que isso gasta incomoda na medida certa?
- [ ] No escuro ele parece bem mais perigoso do que no claro?
- [ ] A pistola o atordoa? Dá para acertar a boca enquanto ele está atordoado?
- [ ] Reativar a contenção o faz ir embora?

### Acontecimentos

- [ ] Os avisos no alto da tela são claros e não atrapalham a visão?
- [ ] **Apagão:** dá para achar o gerador no escuro e religá-lo?
- [ ] **Vazamento:** dá para ver até onde vai a névoa?
- [ ] **Bloqueio:** dá para notar quais portas vão trancar?
- [ ] **Alarme falso:** o Observador vai até a sirene?
- [ ] Jogando uma missão inteira sem comandos: **acontece coisa demais, de menos, ou está bom?**

### Uma missão inteira

- [ ] **Falha de contenção**, em `Experiment404.rbxl`: dá para vencer sozinho?
- [ ] O chat aparece em um lugar que não atrapalha?

### O que só você consegue testar

Estes não foram testados por aqui:

- [ ] Com amigos, de 3 a 6 jogadores.
- [ ] **O progresso salvo de verdade**, no jogo publicado: compre uma classe e um equipamento, mude uma opção, saia, entre de novo e veja se tudo continua lá.
- [ ] O jogo publicado: a viagem da base para a missão, e se o Observador aparece. O passo a passo está em [PUBLICACAO.md](PUBLICACAO.md).
- [ ] Controle e celular.

## 4. O que ainda não tem

- Três das cinco armas da especificação: tranquilizante, eletromagnética e de pulso.
- Rádio com voz e gravações de áudio da história.
- Compras com Robux: a especificação só as prevê para aparência, e nada disso foi feito.

## 5. O que já foi testado aqui

Todos os testes automáticos passaram, sobre a versão que está em `build`. Cinco deles precisaram de mais de uma tentativa, com o PC travando na hora:

| Teste | Resultado |
|---|---|
| Fora do Studio: 9 grupos de testes | 183 testes, sem falhas |
| No Studio, loja, menu e opções | 13 de 13 |
| No Studio, classes: sozinho e a dois | 15 de 15 e 7 de 7 |
| No Studio, missão e ciclo completo | 30 de 30 e 8 de 8 |
| No Studio, Observador e Rastejante | 17 de 17 e 10 de 10 |
| No Studio, acontecimentos, sons e combate | 10 de 10, 12 de 12 e 14 de 14 |
| No Studio, base e mapas sorteados | 59 de 59 e 14 de 14 |
| No Studio, derrubado: sozinho e a dois | 5 de 5 e 8 de 8 |
| No Studio, grupo com dois jogadores | 7 de 7 |

**Desempenho:** cada Rastejante à vista custa cerca de 2 quadros por segundo neste PC.

Os testes automáticos conferem que as regras funcionam. **Se o jogo assusta e está no ponto certo de dificuldade, só jogando dá para saber.**
