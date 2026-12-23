-- Remotes acrescentados a RemoteDefinitions nas variantes de teste.
RemoteDefinitions.TestEcho = {
	Kind = "Request",
	Args = { Validate.string(10), Validate.integer(1, 5) },
	Rate = { Max = 5, Seconds = 1 },
}
RemoteDefinitions.TestCrash = { Kind = "Request", Args = {}, Rate = { Max = 5, Seconds = 1 } }
RemoteDefinitions.TestPing = {
	Kind = "ToServer",
	Args = { Validate.string(10) },
	Rate = { Max = 5, Seconds = 1 },
}
RemoteDefinitions.TestPong = { Kind = "ToClient" }
RemoteDefinitions.TestFinish = {
	Kind = "ToServer",
	Args = { Validate.string(200) },
	Rate = { Max = 1, Seconds = 1 },
}
-- Teste com vários jogadores: o servidor dá uma ordem a cada cliente e espera a resposta.
RemoteDefinitions.TestOrder = { Kind = "ToClient" }
RemoteDefinitions.TestReply = {
	Kind = "ToServer",
	Args = { Validate.integer(0, 10000), Validate.boolean(), Validate.string(500) },
	Rate = { Max = 20, Seconds = 1 },
}
-- Aciona os serviços do servidor, como farão criaturas, itens e salas.
RemoteDefinitions.TestCommand = {
	Kind = "Request",
	Args = {
		Validate.string(20),
		-- Um número ou um texto curto.
		function(value)
			return value == nil or Validate.number(-1e6, 1e6)(value) or Validate.string(40)(value)
		end,
		Validate.optional(Validate.number(-1000, 1000)),
	},
	Rate = { Max = 20, Seconds = 1 },
}
