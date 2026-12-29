--!strict
-- Tags do CollectionService que ligam objetos do mapa ao código.
return table.freeze({
	-- Peça que altera a contaminação de quem está dentro dela. Atributo ContaminationPerSecond:
	-- positivo contamina, negativo trata.
	ContaminationZone = "ContaminationZone",
	-- Objeto que recebe um aviso de interação. Atributo InteractionType: Door, Button ou Item.
	-- O aviso fica na peça filha "PromptAnchor".
	Interactable = "Interactable",
	-- Porta de correr. Atributos: Label, Open, Locked e Channel (opcional).
	Door = "Door",
	-- Peça sobre a qual nasce um item. Atributo ItemId.
	ItemSpawn = "ItemSpawn",
	-- Luminária. Atributos Mode e Powered (ver LightController).
	LightFixture = "LightFixture",

	-- Pontos dos módulos, usados na geração do mapa.
	-- Onde pode haver um item.
	ResourcePoint = "ResourcePoint",
	-- Onde pode haver um objetivo. Atributo Kind: Sample, Document, Generator, Console,
	-- Containment, ExtractionPanel ou SampleContainer.
	ObjectivePoint = "ObjectivePoint",
	-- Onde um experimento pode surgir.
	ExperimentPoint = "ExperimentPoint",
	-- Pontos escolhidos para esta partida, entre os ExperimentPoint.
	ExperimentSpawn = "ExperimentSpawn",
	-- Boca de duto, no chão junto à parede, com a frente para dentro da sala.
	Duct = "Duct",
	-- O corpo de um experimento.
	Experiment = "Experiment",
})
