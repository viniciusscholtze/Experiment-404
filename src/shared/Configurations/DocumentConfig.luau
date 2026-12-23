--!strict
--[[
	Documentos da história. Os comuns são sorteados entre os pontos do mapa; os de IsSecret só
	aparecem na sala oculta. Chapter segue as cinco partes da narrativa (seção 13 da especificação).
]]
export type Document = {
	read Title: string,
	read Source: string,
	read Body: string,
	read Chapter: number,
	read IsSecret: boolean?,
}

local Documents: { [string]: Document } = {
	Foundation = {
		Title = "Ata de fundação",
		Source = "Conselho da A.R.C. · arquivo geral",
		Chapter = 1,
		Body = "O Complexo Biológico é aprovado com verba para quarenta pesquisadores.\n\nO conselho pergunta por que a planta prevê um setor sem nome. A direção responde que ele já existia quando o terreno foi comprado.",
	},
	SupplyOrder = {
		Title = "Pedido de material nº 112",
		Source = "Almoxarifado",
		Chapter = 1,
		Body = "Solicitamos doze câmaras de vidro reforçado.\n\nObservação do setor de compras: o laboratório tem onze espécimes registrados. Favor confirmar a quantidade.\n\nResposta: doze.",
	},
	FirstTrial = {
		Title = "Relatório de ensaio 01",
		Source = "Laboratório 02",
		Chapter = 2,
		Body = "O espécime cresce na direção de quem o observa. Quando a sala fica vazia, ele para.\n\nPedimos turnos de no máximo vinte minutos. Dois técnicos disseram ter ouvido o próprio nome.",
	},
	NightShift = {
		Title = "Anotação do turno da noite",
		Source = "Enfermaria",
		Chapter = 2,
		Body = "Quatro leitos ocupados, todos com a mesma queixa: cansaço e gosto de metal.\n\nUm deles insiste que a passagem no corredor não estava lá ontem.",
	},
	DoorLog = {
		Title = "Registro de portas",
		Source = "Sala de segurança",
		Chapter = 3,
		Body = "02:14 Contenção abriu por dentro.\n02:14 Contenção fechou.\n02:15 Contenção abriu por dentro.\n\nNão há ninguém escalado para esse setor. A câmera mostra o corredor vazio e a luz acesa.",
	},
	MissingCount = {
		Title = "Contagem semanal",
		Source = "Laboratório 02",
		Chapter = 3,
		Body = "Onze espécimes na lista. Doze nas câmaras. Onze fotografias.\n\nRefizemos a contagem três vezes. Parei de contar quando percebi que eu mesmo estava na fotografia.",
	},
	LastMessage = {
		Title = "Última mensagem interna",
		Source = "Gerência de energia",
		Chapter = 4,
		Body = "Se o gerador parar, não religuem sem falar comigo.\n\nAs luzes não servem para enxergarmos melhor. Servem para ele saber que ainda estamos olhando.",
	},
	Evacuation = {
		Title = "Ordem de evacuação",
		Source = "Direção",
		Chapter = 4,
		Body = "Todos para a saída norte. Não esperem ninguém que chamar vocês pelo rádio.\n\nConfiram quem está ao lado antes de entrar no elevador. Confiram de novo lá dentro.",
	},
	Unnamed = {
		Title = "Ficha sem número",
		Source = "Sala 404",
		Chapter = 5,
		IsSecret = true,
		Body = "Classificação: não encontrada.\nOrigem: não encontrada.\nData de entrada: anterior ao prédio.\n\nO laboratório não foi construído para estudá-lo. Foi construído em volta.",
	},
	Visitor = {
		Title = "Lista de visitantes",
		Source = "Sala 404",
		Chapter = 5,
		IsSecret = true,
		Body = "A lista traz os nomes de todas as equipes enviadas pela A.R.C.\n\nA última linha é a sua equipe. A data é a de hoje. A coluna de saída já está preenchida, com a letra de outra pessoa.",
	},
}

return Documents
