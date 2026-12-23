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
3. Salve.

## O que conferir no jogo publicado

| Situação | O que deve acontecer |
|---|---|
| Grupo inicia uma missão | Todos viajam juntos para um servidor só do grupo, com a missão escolhida |
| Fim da missão | Todos voltam para um servidor público da base |
| Alguém não consegue viajar | O grupo continua na base e pode tentar de novo |
| Convidar amigos | A janela de convite do Roblox abre |

Na primeira missão publicada, abra o **Console do desenvolvedor** (F9), aba do servidor. Se aparecer `a missão escolhida pelo grupo não foi encontrada`, a missão começou com valores sorteados em vez dos escolhidos: me mande o texto.

## Antes de abrir para o público

Ainda não. Faltam criaturas, salvamento e o questionário de maturidade, previstos nas etapas seguintes.
