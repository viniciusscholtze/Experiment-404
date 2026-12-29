# Publicação privada

Para testar o teletransporte entre a base e as missões, que só funciona fora do Studio, o jogo precisa estar publicado. Publicado em modo privado, só você e quem você convidar conseguem entrar.

## Antes da primeira vez

1. Monte o jogo: `bash tools/check.sh`.
2. Abra `build/Experiment404.rbxl`.
3. Em **Arquivo > Salvar na Roblox como**, escolha a experiência `Experiment 404` já existente na sua conta.

## Publicar

1. **Arquivo > Publicar na Roblox**.
2. Em **Arquivo > Configurações da experiência**:
   - **Permissões:** deixe como **Privado**.
   - **Lugares > Experiment 404 > Número máximo de jogadores:** defina **12**. A base comporta vários grupos; o limite de 6 por missão é aplicado pelo código.
   - **Avatar > Tipo de avatar:** deixe em **R15**. O uniforme, o rastejar e o socorro dependem das juntas dele.
3. Salve.

A descrição do jogo precisa citar o autor do corpo do Observador, como a licença exige. A linha pronta está em [CREDITOS.md](../CREDITOS.md).

## O que conferir no jogo publicado

| Situação | O que deve acontecer |
|---|---|
| Grupo inicia uma missão | Todos viajam juntos para um servidor só do grupo, com a missão escolhida |
| Fim da missão | Todos voltam para um servidor público da base |
| Alguém não consegue viajar | O grupo continua na base e pode tentar de novo |
| Convidar amigos | A janela de convite do Roblox abre |
| Desbloquear uma classe, sair do jogo e entrar de novo | A classe e os créditos continuam lá |
| Comprar um kit, levá-lo e voltar sem usar | Ele volta ao estoque; usado, não volta |
| Mudar uma opção, sair e entrar de novo | A opção continua como você deixou |
| Voltar de uma missão | A tela inicial não aparece de novo |
| Terminar uma missão e voltar à base | O Terminal do agente mostra o que foi ganho, uma vez só |

O progresso é salvo pelo próprio Roblox, sem nada a configurar. Se aparecer o aviso `Não foi possível ler seu progresso`, o que for ganho naquela sessão não é gravado, e o progresso antigo continua intacto.

Na primeira missão publicada, abra o **Console do desenvolvedor** (F9), aba do servidor. Se aparecer `a missão escolhida pelo grupo não foi encontrada`, a missão começou com valores sorteados em vez dos escolhidos: me mande o texto.

## Antes de abrir para o público

Ainda não. Faltam os testes com equipe completa, da Etapa 13, e o questionário de maturidade, da Etapa 14.
