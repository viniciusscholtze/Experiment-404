--!strict
--[[
	Opções do jogador. Todas são números inteiros, para serem conferidas e guardadas do mesmo jeito: as de
	ligar e desligar valem 0 ou 1. Só mudam o que acontece no cliente de quem escolheu.
]]
export type Setting = {
	read Id: string,
	-- Uma chave de Texts.Settings.Sections.
	read Section: string,
	read Kind: "Slider" | "Toggle",
	read Min: number,
	read Max: number,
	read Step: number,
	read Default: number,
	-- Escrito depois do número.
	read Unit: string?,
	-- Sons: o grupo de SoundConfig.Groups que regula.
	read SoundGroup: string?,
}

local function volume(id: string, group: string?): Setting
	return { Id = id, Section = "Audio", Kind = "Slider", Min = 0, Max = 100, Step = 10, Default = 100, Unit = "%", SoundGroup = group }
end
local function toggle(id: string, section: string, default: number): Setting
	return { Id = id, Section = section, Kind = "Toggle", Min = 0, Max = 1, Step = 1, Default = default }
end

local List: { Setting } = {
	volume("MasterVolume"),
	volume("CreaturesVolume", "Creatures"),
	volume("AgentsVolume", "Agents"),
	volume("WorldVolume", "World"),
	volume("AmbienceVolume", "Ambience"),
	volume("InterfaceVolume", "Interface"),

	-- 50 é a luz pensada para o jogo.
	{ Id = "Brightness", Section = "Image", Kind = "Slider", Min = 0, Max = 100, Step = 10, Default = 50, Unit = "%" },
	{ Id = "FieldOfView", Section = "Image", Kind = "Slider", Min = 60, Max = 90, Step = 5, Default = 70, Unit = "°" },
	{ Id = "InterfaceSize", Section = "Image", Kind = "Slider", Min = 80, Max = 130, Step = 10, Default = 100, Unit = "%" },
	toggle("HeadBob", "Image", 1),

	{ Id = "MouseSensitivity", Section = "Controls", Kind = "Slider", Min = 20, Max = 200, Step = 10, Default = 100, Unit = "%" },
	toggle("SprintToggle", "Controls", 0),
}

local ById: { [string]: Setting } = {}
local Ids: { string } = {}
local largest = 0
for _, setting in List do
	ById[setting.Id] = setting
	table.insert(Ids, setting.Id)
	largest = math.max(largest, setting.Max)
end

return table.freeze({
	List = List,
	ById = ById,
	Ids = Ids,
	Sections = table.freeze({ "Audio", "Image", "Controls" }) :: { string },
	-- O maior valor de qualquer opção, para conferir o que chega do cliente.
	LargestValue = largest,
	-- Quanto a claridade nos extremos soma ou tira da exposição da imagem. Pouco: o escuro é parte do jogo.
	ExposureReach = 0.6,
})
