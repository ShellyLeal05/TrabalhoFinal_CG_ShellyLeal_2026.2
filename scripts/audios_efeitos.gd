
extends Node

## AVENTURA DOS CRISTAIS - SISTEMA DE AUDIO
## Anexar ao no "Audio", filho de "Jogo".
##
## Preserva os sons originais de Inicio, Bau e Vitoria.
## Gera efeitos retro para os sons que ainda faltam.
## Funciona nas quatro fases.

const TAXA: int = 22050

const DURACOES = {
	"Cristal": 0.22,
	"Pedra": 0.36,
	"Empurrar": 0.18,
	"Portao": 0.48,
	"Dano": 0.32,
	"Chave": 0.47,
	"Vida": 0.40,
	"Alerta": 0.65,
	"Cobra": 0.42,
	"Fogo": 0.29,
	"Lanterna": 0.09,
	"Checkpoint": 0.42,
	"Trancado": 0.24
}

const VOLUMES = {
	"Cristal": -11.0,
	"Pedra": -8.0,
	"Empurrar": -16.0,
	"Portao": -10.0,
	"Dano": -10.0,
	"Chave": -11.0,
	"Vida": -12.0,
	"Alerta": -12.0,
	"Cobra": -19.0,
	"Fogo": -19.0,
	"Lanterna": -18.0,
	"Checkpoint": -13.0,
	"Trancado": -12.0
}

var jogo

var fase_anterior = null

var chaves_anteriores: int = 0
var vidas_anteriores: int = 0
var lanterna_anterior: bool = true

var estado_cobras: Dictionary = {}
var estado_fogos: Dictionary = {}
var estado_pedras: Dictionary = {}

var assinatura_checkpoint: String = ""

var espera_alerta: float = 0.0
var espera_cobra: float = 4.0
var espera_fogo: float = 0.0
var espera_pedra: float = 0.0
var espera_trancado: float = 0.0

var aviso_ativo_anterior: bool = false


# ==========================================
# INICIALIZACAO
# ==========================================

func _ready() -> void:
	jogo = get_parent()

	# Mantemos os audios originais existentes:
	# Audio/Inicio
	# Audio/Bau
	# Audio/Vitoria

	# Os demais sons sao criados apenas
	# quando ainda nao existe um audio definido.

	for nome in DURACOES.keys():
		preparar_reprodutor(String(nome))

	print(
		"Aventura dos Cristais: efeitos sonoros preparados!"
	)


func preparar_reprodutor(nome: String) -> void:
	var reprodutor: AudioStreamPlayer = (
		get_node_or_null(nome)
		as AudioStreamPlayer
	)

	if reprodutor == null:
		reprodutor = AudioStreamPlayer.new()
		reprodutor.name = nome
		add_child(reprodutor)

	# Se voce colocar um audio proprio nesse no,
	# o sistema respeita e nao substitui.
	if reprodutor.stream != null:
		return

	var duracao: float = float(
		DURACOES[nome]
	)

	reprodutor.stream = criar_som(
		nome,
		duracao
	)

	reprodutor.volume_db = float(
		VOLUMES[nome]
	)


func tocar(nome: String) -> void:
	var reprodutor: AudioStreamPlayer = (
		get_node_or_null(nome)
		as AudioStreamPlayer
	)

	if reprodutor == null:
		return

	if reprodutor.stream == null:
		return

	reprodutor.play()


# ==========================================
# GERADOR DE AUDIO RETRO
# ==========================================

func criar_som(
	nome: String,
	duracao: float
) -> AudioStreamWAV:
	var bytes := PackedByteArray()

	var total: int = int(
		duracao * float(TAXA)
	)

	for i in range(total):
		var tempo: float = (
			float(i) / float(TAXA)
		)

		var onda: float = amostra_sonora(
			nome,
			tempo,
			duracao
		)

		var valor: int = clampi(
			int(onda * 32767.0),
			-32767,
			32767
		)

		# PCM mono de 16 bits.
		bytes.append(valor & 255)
		bytes.append((valor >> 8) & 255)

	var audio := AudioStreamWAV.new()

	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = TAXA
	audio.stereo = false
	audio.data = bytes

	return audio


func amostra_sonora(
	nome: String,
	t: float,
	duracao: float
) -> float:
	var progresso: float = clampf(
		t / duracao,
		0.0,
		1.0
	)

	var entrada: float = minf(
		1.0,
		t * 100.0
	)

	var saida: float = pow(
		1.0 - progresso,
		1.6
	)

	var envelope: float = entrada * saida

	var frequencia: float = 440.0
	var onda: float = 0.0

	# Ruido sintetico para impactos,
	# fogo e serpentes.
	var ruido: float = (
		sin(t * 12769.0)
		* sin(t * 19013.0)
	)

	match nome:

		"Cristal":
			var nota: int = int(
				t / 0.055
			)

			frequencia = (
				850.0 + float(nota) * 160.0
			)

			onda = (
				0.34 * sin(TAU * frequencia * t)
				+ 0.12 * sin(
					TAU * frequencia * 2.0 * t
				)
			)

		"Pedra":
			frequencia = (
				115.0 - 72.0 * progresso
			)

			onda = (
				0.52 * sin(TAU * frequencia * t)
				+ 0.32 * ruido
			)

			envelope *= (
				1.0 - progresso * 0.4
			)

		"Empurrar":
			frequencia = 76.0

			onda = (
				0.23 * sin(TAU * frequencia * t)
				+ 0.32 * ruido
			)

		"Portao":
			frequencia = (
				315.0 - 110.0 * progresso
			)

			onda = (
				0.24 * sin(TAU * frequencia * t)
				+ 0.19 * sin(
					TAU * frequencia * 1.48 * t
				)
				+ 0.18 * ruido
			)

		"Dano":
			frequencia = (
				410.0 - 270.0 * progresso
			)

			var pulso: float = (
				1.0
				if sin(TAU * frequencia * t) > 0.0
				else -1.0
			)

			onda = (
				0.25 * pulso
				+ 0.12 * ruido
			)

		"Chave":
			var nota: int = int(
				t / 0.11
			)

			frequencia = (
				660.0 + float(nota % 4) * 165.0
			)

			onda = (
				0.37 * sin(TAU * frequencia * t)
				+ 0.13 * sin(
					TAU * frequencia * 2.0 * t
				)
			)

		"Vida":
			var nota: int = int(
				t / 0.10
			)

			frequencia = (
				520.0 + float(nota % 4) * 130.0
			)

			onda = (
				0.35 * sin(TAU * frequencia * t)
			)

		"Alerta":
			frequencia = (
				290.0
				+ sin(t * 19.0) * 85.0
			)

			onda = (
				0.24 * sin(TAU * frequencia * t)
				+ 0.30 * ruido
			)

			envelope *= (
				0.65 + 0.35 * absf(
					sin(t * 12.0)
				)
			)

		"Cobra":
			frequencia = 230.0

			onda = (
				0.11 * sin(
					TAU * frequencia * t
				)
				+ 0.39 * ruido
			)

		"Fogo":
			onda = (
				0.15 * sin(TAU * 84.0 * t)
				+ 0.35 * ruido
			)

		"Lanterna":
			frequencia = (
				1600.0 - 900.0 * progresso
			)

			onda = (
				0.19 * sin(
					TAU * frequencia * t
				)
				+ 0.16 * ruido
			)

		"Checkpoint":
			frequencia = (
				640.0 + 360.0 * progresso
			)

			onda = (
				0.30 * sin(
					TAU * frequencia * t
				)
				+ 0.12 * sin(
					TAU * frequencia * 1.5 * t
				)
			)

		"Trancado":
			frequencia = (
				280.0 - 120.0 * progresso
			)

			onda = (
				0.31 * sin(
					TAU * frequencia * t
				)
				+ 0.13 * ruido
			)

	return clampf(
		onda * envelope,
		-0.95,
		0.95
	)


# ==========================================
# SINCRONIZACAO COM A FASE
# ==========================================

func sincronizar_estado() -> void:
	fase_anterior = jogo.fase

	chaves_anteriores = jogo.chaves_encontradas
	vidas_anteriores = jogo.vidas

	lanterna_anterior = (
		jogo.jogadora.lanterna.enabled
	)

	estado_cobras.clear()
	estado_fogos.clear()
	estado_pedras.clear()

	for i in range(
		jogo.cobras.cobras.size()
	):
		var cobra: Dictionary = (
			jogo.cobras.cobras[i]
		)

		estado_cobras[i] = bool(
			cobra.get("alerta", false)
		)

	for fogo in jogo.armadilhas.fogos:
		var p: Vector2i = fogo["pos"]

		estado_fogos[p] = (
			jogo.armadilhas.aceso(p)
		)

	for i in range(
		jogo.pedras.pedras.size()
	):
		estado_pedras[i] = (
			jogo.pedras.pedras[i]["c"]
		)

	assinatura_checkpoint = (
		obter_assinatura_checkpoint()
	)

	espera_alerta = 0.0
	espera_cobra = 4.0
	espera_fogo = 0.0
	espera_pedra = 0.0
	espera_trancado = 0.0

	aviso_ativo_anterior = false


func obter_assinatura_checkpoint() -> String:
	if jogo.checkpoint.is_empty():
		return ""

	var dados: Dictionary = jogo.checkpoint
	var p: Vector2i = dados.get(
		"ponto",
		Vector2i.ZERO
	)

	return "%s:%s:%s:%s:%s" % [
		str(dados.get("fase", 0)),
		str(p),
		str(dados.get("pontos", 0)),
		str(dados.get("cristais_pegos", 0)),
		str(dados.get("chaves_encontradas", 0))
	]


# ==========================================
# OBSERVADOR DOS EVENTOS
# ==========================================

func _process(delta: float) -> void:
	if jogo == null or jogo.fase == null:
		return

	# Ao mudar de fase ou restaurar um save,
	# reinicia as referencias sem tocar sons
	# falsos de chave, vida ou cobra.
	if fase_anterior != jogo.fase:
		sincronizar_estado()
		return

	if jogo.encerrado or jogo.trocando_fase:
		return

	espera_alerta = maxf(
		0.0,
		espera_alerta - delta
	)

	espera_cobra = maxf(
		0.0,
		espera_cobra - delta
	)

	espera_fogo = maxf(
		0.0,
		espera_fogo - delta
	)

	espera_pedra = maxf(
		0.0,
		espera_pedra - delta
	)

	espera_trancado = maxf(
		0.0,
		espera_trancado - delta
	)

	verificar_recompensas()
	verificar_cobras()
	verificar_pedras()
	verificar_fogo()
	verificar_checkpoint()
	verificar_avisos()


# ==========================================
# CHAVES, VIDAS E LANTERNA
# ==========================================

func verificar_recompensas() -> void:
	if jogo.chaves_encontradas > chaves_anteriores:
		tocar("Chave")

	chaves_anteriores = jogo.chaves_encontradas

	if jogo.vidas > vidas_anteriores:
		tocar("Vida")

	vidas_anteriores = jogo.vidas

	var ligada: bool = (
		jogo.jogadora.lanterna.enabled
	)

	if ligada != lanterna_anterior:
		tocar("Lanterna")

	lanterna_anterior = ligada


# ==========================================
# ALERTA E PRESENCA DAS COBRAS
# ==========================================

func verificar_cobras() -> void:
	var novos_estados: Dictionary = {}
	var alguma_cobra_proxima: bool = false
	var novo_alerta: bool = false

	var jogador: Vector2i = (
		jogo.jogadora.celula
	)

	for i in range(
		jogo.cobras.cobras.size()
	):
		var cobra: Dictionary = (
			jogo.cobras.cobras[i]
		)

		var ativa: bool = bool(
			cobra.get("ativa", false)
		)

		var alerta: bool = (
			ativa
			and bool(
				cobra.get("alerta", false)
			)
		)

		var antes: bool = bool(
			estado_cobras.get(i, false)
		)

		if alerta and not antes:
			novo_alerta = true

		novos_estados[i] = alerta

		if not ativa:
			continue

		var p: Vector2i = cobra["c"]

		var distancia: int = (
			abs(p.x - jogador.x)
			+ abs(p.y - jogador.y)
		)

		if distancia <= 3:
			alguma_cobra_proxima = true

	estado_cobras = novos_estados

	# O alerta acontece apenas na transicao
	# de patrulha para perseguicao.
	if novo_alerta and espera_alerta <= 0.0:
		tocar("Alerta")
		espera_alerta = 0.9
		espera_cobra = 3.0
		return

	# Sibilo ocasional para dar tensao
	# sem deixar o som repetitivo.
	if (
		alguma_cobra_proxima
		and espera_cobra <= 0.0
	):
		tocar("Cobra")
		espera_cobra = 6.0


# ==========================================
# PEDRAS EMPURRADAS
# ==========================================

func verificar_pedras() -> void:
	var novas_posicoes: Dictionary = {}
	var houve_empurrao: bool = false

	for i in range(
		jogo.pedras.pedras.size()
	):
		var pedra: Dictionary = (
			jogo.pedras.pedras[i]
		)

		var agora: Vector2i = pedra["c"]

		var antes: Vector2i = (
			estado_pedras.get(i, agora)
		)

		novas_posicoes[i] = agora

		# A pedra so pode ser empurrada
		# horizontalmente neste jogo.
		if (
			agora.x != antes.x
			and agora.y == antes.y
		):
			houve_empurrao = true

	estado_pedras = novas_posicoes

	if houve_empurrao and espera_pedra <= 0.0:
		tocar("Empurrar")
		espera_pedra = 0.20


# ==========================================
# CHAMAS PROXIMAS
# ==========================================

func verificar_fogo() -> void:
	var novos_estados: Dictionary = {}

	var jogador: Vector2i = (
		jogo.jogadora.celula
	)

	var acendeu_perto: bool = false

	for fogo in jogo.armadilhas.fogos:
		var p: Vector2i = fogo["pos"]

		var aceso_agora: bool = (
			jogo.armadilhas.aceso(p)
		)

		var aceso_antes: bool = bool(
			estado_fogos.get(
				p,
				aceso_agora
			)
		)

		novos_estados[p] = aceso_agora

		var distancia: int = (
			abs(p.x - jogador.x)
			+ abs(p.y - jogador.y)
		)

		if (
			aceso_agora
			and not aceso_antes
			and distancia <= 4
		):
			acendeu_perto = true

	estado_fogos = novos_estados

	if acendeu_perto and espera_fogo <= 0.0:
		tocar("Fogo")
		espera_fogo = 1.0


# ==========================================
# SALVAMENTO DO CHECKPOINT
# ==========================================

func verificar_checkpoint() -> void:
	var nova_assinatura: String = (
		obter_assinatura_checkpoint()
	)

	if (
		nova_assinatura != ""
		and assinatura_checkpoint != ""
		and nova_assinatura != assinatura_checkpoint
	):
		tocar("Checkpoint")

	assinatura_checkpoint = nova_assinatura


# ==========================================
# PORTAO TRANCADO
# ==========================================

func verificar_avisos() -> void:
	var aviso_recente: bool = (
		jogo.aviso_tempo > 1.10
	)

	if (
		aviso_recente
		and not aviso_ativo_anterior
		and espera_trancado <= 0.0
	):
		var mensagem: String = (
			String(jogo.aviso).to_lower()
		)

		if (
			"trancad" in mensagem
			or "exige a chave" in mensagem
		):
			tocar("Trancado")
			espera_trancado = 1.0

	aviso_ativo_anterior = aviso_recente
