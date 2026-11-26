
extends Node2D

## AVENTURA DOS CRISTAIS - O TEMPLO PERDIDO
## Sistema de fases, checkpoints e testes da Fase 2.
## Godot 4 - GDScript

const DadosFase = preload("res://scripts/dados_fase.gd")

const TOTAL_FASES: int = 4
const VIDAS_MAXIMAS: int = 10
const TEMPO_PROTECAO: float = 2.5

const ARQUIVO_SAVE: String = (
	"user://aventura_cristais_checkpoint.dat"
)

var fase
var fase_atual: int = 1

var vidas: int = 3
var cristais_pegos: int = 0
var cristais_aventura: int = 0
var pontos: int = 0

var tem_chave: bool = false
var chaves: Dictionary = {}
var chaves_encontradas: int = 0

var encerrado: bool = false
var vitoria: bool = false
var trocando_fase: bool = false

var aviso: String = ""
var aviso_tempo: float = 0.0
var tempo_movimento: float = 0.0

# Checkpoints.
var checkpoint: Dictionary = {}
var cristal_checkpoint: Node2D = null
var tempo_cristal: float = 0.0

@onready var cenario = $Mundo/Cenario
@onready var itens = $Mundo/Itens
@onready var pedras = $Mundo/Pedras
@onready var cobras = $Mundo/Cobras
@onready var armadilhas = $Mundo/Armadilhas
@onready var jogadora = $Mundo/Jogadora
@onready var camera: Camera2D = $Mundo/Jogadora/Camera2D
@onready var interface = $Interface/HUD


# ==========================================
# INICIO DA AVENTURA
# ==========================================

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	if not preparar_fase(1):
		push_error("Nao foi possivel carregar a Fase 1.")
		set_process(false)
		return

	interface.configurar(self)

	# Recupera o ultimo checkpoint, quando existir.
	if ler_salvamento():
		if restaurar_checkpoint():
			return

	# Nova partida sem salvamento anterior.
	checkpoint.clear()
	registrar_checkpoint(fase.inicio)
	mostrar_abertura_fase()


func mostrar_abertura_fase() -> void:
	var mensagem: String = (
		"FASE %d - %s" % [
			fase_atual,
			fase.titulo
		]
	)

	if fase.minimo_cristais > 0:
		mensagem = (
			"FASE %d - OBJETIVO: %d CRISTAIS!" % [
				fase_atual,
				fase.minimo_cristais
			]
		)

	interface.mostrar_popup(
		mensagem,
		"aviso",
		3.0
	)


# ==========================================
# CARREGAMENTO DAS FASES
# ==========================================

func preparar_fase(numero: int) -> bool:
	var novos_dados = DadosFase.new()

	if not novos_dados.carregar(numero):
		return false

	fase = novos_dados
	fase_atual = numero

	# Dados exclusivos de cada fase.
	cristais_pegos = 0

	chaves.clear()
	chaves_encontradas = 0
	tem_chave = false

	tempo_movimento = 0.0
	aviso_tempo = 0.0

	# Vidas e XP permanecem acumulados.
	cenario.configurar(fase)
	itens.configurar(fase)

	jogadora.configurar(fase.inicio)
	jogadora.orientacao = "frente"
	jogadora.andando = false
	jogadora.imunidade = 0.0
	jogadora.modulate.a = 1.0

	pedras.configurar(fase, self)
	cobras.configurar(fase, self)

	armadilhas.configurar(fase)
	armadilhas.tempo = 0.0

	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = fase.largura * 32
	camera.limit_bottom = fase.altura * 32

	return true


# ==========================================
# ATUALIZACAO DO JOGO
# ==========================================

func _process(delta: float) -> void:
	# Faz o cristal do checkpoint pulsar.
	if is_instance_valid(cristal_checkpoint):
		tempo_cristal += delta

		var pulso: float = (
			1.0 + sin(tempo_cristal * 3.0) * 0.09
		)

		cristal_checkpoint.scale = Vector2(
			pulso,
			pulso
		)

	if aviso_tempo > 0.0:
		aviso_tempo = maxf(
			0.0,
			aviso_tempo - delta
		)

	if encerrado or trocando_fase or fase == null:
		return

	tempo_movimento = maxf(
		0.0,
		tempo_movimento - delta
	)

	if tempo_movimento <= 0.0:
		var direcao: Vector2i = ler_direcao()

		if direcao != Vector2i.ZERO:
			tempo_movimento = 0.16
			tentar_andar(direcao)

	# Verifica fogo.
	if armadilhas.aceso(jogadora.celula):
		receber_dano(
			"Voce tocou nas chamas! Espere o fogo apagar."
		)

	# Verifica cobras.
	if cobras.em(jogadora.celula):
		receber_dano(
			"Cuidado com as serpentes!"
		)


func ler_direcao() -> Vector2i:
	if (
		Input.is_key_pressed(KEY_LEFT)
		or Input.is_key_pressed(KEY_A)
	):
		return Vector2i.LEFT

	if (
		Input.is_key_pressed(KEY_RIGHT)
		or Input.is_key_pressed(KEY_D)
	):
		return Vector2i.RIGHT

	if (
		Input.is_key_pressed(KEY_UP)
		or Input.is_key_pressed(KEY_W)
	):
		return Vector2i.UP

	if (
		Input.is_key_pressed(KEY_DOWN)
		or Input.is_key_pressed(KEY_S)
	):
		return Vector2i.DOWN

	return Vector2i.ZERO


# ==========================================
# MOVIMENTACAO
# ==========================================

func tentar_andar(direcao: Vector2i) -> void:
	var destino: Vector2i = (
		jogadora.celula + direcao
	)

	# Parede.
	if fase.tipo(destino) == "#":
		return

	# Portao fechado.
	if fase.portao_fechado(destino):
		avisar(
			"Portao trancado! Encontre a chave desta area."
		)
		return

	# Bau fechado.
	if tem_bau_fechado(destino):
		if fase.bau_visivel(destino):
			avisar("Pressione E para abrir o bau.")
		return

	# Pedra empurrada horizontalmente.
	if pedras.existe(destino):
		if direcao.y != 0:
			return

		if not pedras.empurrar(
			destino,
			direcao
		):
			return

	# Move a personagem.
	jogadora.deslocar(
		destino,
		direcao
	)

	# Remove vegetacao.
	if fase.remover_folha(destino):
		cenario.queue_redraw()

	# Coleta cristal.
	if fase.cristais.has(destino):
		if bool(fase.cristais[destino]):
			fase.cristais[destino] = false

			cristais_pegos += 1
			pontos += fase.xp_cristal

			tocar_som("Cristal")

	# Cobra.
	if cobras.em(destino):
		receber_dano(
			"A serpente esta no seu caminho!"
		)

	# Fogo.
	if armadilhas.aceso(destino):
		receber_dano(
			"Cuidado! O fogo estava aceso!"
		)

	# Passagem EXIT.
	if destino == fase.saida:
		tentar_saida()


# ==========================================
# SISTEMA DE CHECKPOINTS
# ==========================================

func registrar_checkpoint(ponto: Vector2i) -> void:
	# Salva os dados e objetos do momento atual.

	checkpoint = {
		"versao": 1,
		"fase": fase_atual,
		"ponto": ponto,

		"vidas": vidas,
		"pontos": pontos,
		"cristais_pegos": cristais_pegos,
		"cristais_aventura": cristais_aventura,

		"chaves": chaves.duplicate(true),
		"chaves_encontradas": chaves_encontradas,

		"grade": fase.grade.duplicate(true),
		"cristais": fase.cristais.duplicate(true),
		"baus": fase.baus.duplicate(true),
		"portoes": fase.portoes.duplicate(true),

		"pedras": pedras.pedras.duplicate(true),
		"cobras": cobras.cobras.duplicate(true)
	}

	atualizar_cristal_checkpoint(ponto)
	gravar_salvamento()


func gravar_salvamento() -> void:
	var arquivo: FileAccess = FileAccess.open(
		ARQUIVO_SAVE,
		FileAccess.WRITE
	)

	if arquivo == null:
		push_warning(
			"Nao foi possivel gravar o checkpoint."
		)
		return

	arquivo.store_var(checkpoint)
	arquivo.close()


func ler_salvamento() -> bool:
	if not FileAccess.file_exists(ARQUIVO_SAVE):
		return false

	var arquivo: FileAccess = FileAccess.open(
		ARQUIVO_SAVE,
		FileAccess.READ
	)

	if arquivo == null:
		return false

	var conteudo: Variant = arquivo.get_var()
	arquivo.close()

	if not (conteudo is Dictionary):
		return false

	var dados: Dictionary = conteudo

	if int(dados.get("versao", 0)) != 1:
		return false

	var campos: Array[String] = [
		"fase",
		"ponto",
		"vidas",
		"pontos",
		"cristais_pegos",
		"cristais_aventura",
		"chaves",
		"chaves_encontradas",
		"grade",
		"cristais",
		"baus",
		"portoes",
		"pedras",
		"cobras"
	]

	for campo in campos:
		if not dados.has(campo):
			return false

	checkpoint = dados.duplicate(true)

	return true


func restaurar_checkpoint() -> bool:
	if checkpoint.is_empty():
		if not ler_salvamento():
			return false

	var numero: int = int(
		checkpoint["fase"]
	)

	var ponto: Vector2i = checkpoint["ponto"]

	trocando_fase = true
	encerrado = false
	vitoria = false

	if not preparar_fase(numero):
		trocando_fase = false
		return false

	# Restaura o mapa e as recompensas.
	fase.grade = (
		checkpoint["grade"].duplicate(true)
	)

	fase.cristais = (
		checkpoint["cristais"].duplicate(true)
	)

	fase.baus = (
		checkpoint["baus"].duplicate(true)
	)

	fase.portoes = (
		checkpoint["portoes"].duplicate(true)
	)

	fase.portao_aberto = (
		not fase.portao_fechado(fase.portao)
	)

	# Recupera pelo menos tres vidas.
	vidas = mini(
		VIDAS_MAXIMAS,
		maxi(3, int(checkpoint["vidas"]))
	)

	pontos = int(checkpoint["pontos"])

	cristais_pegos = int(
		checkpoint["cristais_pegos"]
	)

	cristais_aventura = int(
		checkpoint["cristais_aventura"]
	)

	chaves = (
		checkpoint["chaves"].duplicate(true)
	)

	chaves_encontradas = int(
		checkpoint["chaves_encontradas"]
	)

	tem_chave = not chaves.is_empty()

	# Restaura as pedras.
	# Usa append para respeitar arrays tipados.
	pedras.pedras.clear()

	for dado in checkpoint["pedras"]:
		var pedra: Dictionary = dado.duplicate(true)

		pedra["visual"] = (
			Vector2(pedra["c"]) * 32.0
		)

		pedra["caindo"] = false
		pedra["espera"] = 0.4

		pedras.pedras.append(pedra)

	# Restaura as cobras.
	cobras.cobras.clear()

	for dado in checkpoint["cobras"]:
		var cobra: Dictionary = dado.duplicate(true)

		cobra["visual"] = (
			Vector2(cobra["c"]) * 32.0
		)

		cobra["tempo"] = 0.0

		cobras.cobras.append(cobra)

	# Reposiciona a personagem.
	jogadora.configurar(ponto)
	jogadora.orientacao = "frente"
	jogadora.andando = false

	jogadora.imunidade = TEMPO_PROTECAO
	jogadora.modulate.a = 1.0

	# Reinicia o ciclo do fogo.
	armadilhas.tempo = 0.0

	# Atualiza os desenhos.
	cenario.queue_redraw()
	itens.queue_redraw()
	pedras.queue_redraw()
	cobras.queue_redraw()

	atualizar_cristal_checkpoint(ponto)

	tempo_movimento = 0.0

	trocando_fase = false
	encerrado = false
	vitoria = false

	interface.mostrar_popup(
		"MEMORIA DO TEMPLO! Checkpoint restaurado.",
		"aviso",
		2.5
	)

	return true


# ==========================================
# CRISTAL AZUL DO CHECKPOINT
# ==========================================

func atualizar_cristal_checkpoint(
	ponto: Vector2i
) -> void:

	if not is_instance_valid(cristal_checkpoint):
		cristal_checkpoint = Node2D.new()

		cristal_checkpoint.name = (
			"MemoriaDoTemplo"
		)

		$Mundo.add_child(cristal_checkpoint)

		cristal_checkpoint.z_index = 4

		# Halo azul.
		var halo := Polygon2D.new()

		halo.polygon = PackedVector2Array([
			Vector2(0, -15),
			Vector2(15, 0),
			Vector2(0, 15),
			Vector2(-15, 0)
		])

		halo.color = Color(
			0.22, 0.69, 1.0, 0.20
		)

		cristal_checkpoint.add_child(halo)

		# Cristal central.
		var cristal := Polygon2D.new()

		cristal.polygon = PackedVector2Array([
			Vector2(0, -11),
			Vector2(7, 0),
			Vector2(0, 11),
			Vector2(-7, 0)
		])

		cristal.color = Color("#70d9ff")

		cristal_checkpoint.add_child(cristal)

		# Reflexo.
		var reflexo := Polygon2D.new()

		reflexo.polygon = PackedVector2Array([
			Vector2(0, -9),
			Vector2(0, 7),
			Vector2(-5, 0)
		])

		reflexo.color = Color(
			0.83, 0.97, 1.0, 0.9
		)

		cristal_checkpoint.add_child(reflexo)

		# Anel ao redor do checkpoint.
		var anel := Line2D.new()

		anel.points = PackedVector2Array([
			Vector2(0, -15),
			Vector2(11, -11),
			Vector2(15, 0),
			Vector2(11, 11),
			Vector2(0, 15),
			Vector2(-11, 11),
			Vector2(-15, 0),
			Vector2(-11, -11)
		])

		anel.closed = true
		anel.width = 1.7

		anel.default_color = Color(
			0.38, 0.82, 1.0, 0.75
		)

		cristal_checkpoint.add_child(anel)

	cristal_checkpoint.position = (
		Vector2(ponto) * 32.0
		+ Vector2(16, 16)
	)

	tempo_cristal = 0.0


# ==========================================
# SAIDA E MUDANCA DE FASE
# ==========================================

func tentar_saida() -> void:
	if trocando_fase or encerrado:
		return

	# Exige todos os portoes abertos.
	if not fase.todos_portoes_abertos():
		avisar(
			"PASSAGEM TRANCADA! Ainda existem portoes fechados."
		)
		return

	# Verifica a meta de cristais.
	var faltam: int = (
		fase.minimo_cristais - cristais_pegos
	)

	if faltam > 0:
		avisar(
			"PASSAGEM TRANCADA! Faltam %d cristais." % faltam
		)
		return

	# Vitoria final.
	if fase_atual >= TOTAL_FASES:
		ganhar()
		return

	var proxima: int = fase_atual + 1

	var caminho: String = (
		"res://dados/fase%02d.json" % proxima
	)

	# Enquanto nao criarmos a proxima fase.
	if not FileAccess.file_exists(caminho):
		ganhar()
		return

	trocando_fase = true

	call_deferred("avancar_de_fase")


func avancar_de_fase() -> void:
	await get_tree().create_timer(
		0.25
	).timeout

	var proxima: int = fase_atual + 1
	var cristais_anteriores: int = cristais_pegos

	if not preparar_fase(proxima):
		trocando_fase = false

		avisar(
			"Nao foi possivel carregar a proxima fase."
		)
		return

	cristais_aventura += cristais_anteriores

	# Checkpoint inicial da proxima fase.
	registrar_checkpoint(fase.inicio)

	trocando_fase = false

	mostrar_abertura_fase()
	tocar_som("Inicio")


# ==========================================
# OBJETOS E COLISOES DAS PEDRAS
# ==========================================

func tem_bau_fechado(c: Vector2i) -> bool:
	return (
		fase.baus.has(c)
		and not bool(fase.baus[c]["aberto"])
	)


func livre_para_pedra(c: Vector2i) -> bool:
	if fase.tipo(c) != ".":
		return false

	if fase.portoes.has(c):
		return false

	if tem_bau_fechado(c):
		return false

	if c == fase.saida:
		return false

	if c == jogadora.celula:
		return false

	if pedras.existe(c):
		return false

	return true


# ==========================================
# CONTROLES DO TECLADO
# ==========================================

func _unhandled_key_input(
	event: InputEvent
) -> void:
	if not (event is InputEventKey):
		return

	var tecla: InputEventKey = (
		event as InputEventKey
	)

	if not tecla.pressed or tecla.echo:
		return

	if trocando_fase:
		return

	# ======================================
	# F2 - TESTE DIRETO DA FASE 2
	# ======================================
	# Nao exige terminar a Fase 1.
	# Atualiza o checkpoint para o mapa novo.

	if tecla.keycode == KEY_F2:
		encerrado = false
		vitoria = false

		vidas = maxi(vidas, 3)

		if preparar_fase(2):
			registrar_checkpoint(fase.inicio)

			mostrar_abertura_fase()
			tocar_som("Inicio")

		return

	# ======================================
	# R - RETORNA AO CHECKPOINT
	# ======================================

	if tecla.keycode == KEY_R:
		restaurar_checkpoint()
		return

	# ======================================
	# SHIFT + N - NOVA AVENTURA
	# ======================================

	if (
		tecla.keycode == KEY_N
		and tecla.shift_pressed
	):
		comecar_nova_aventura()
		return

	if encerrado:
		return

	# E abre baus e portoes.
	if tecla.keycode == KEY_E:
		interagir()

	# L controla a lanterna.
	elif tecla.keycode == KEY_L:
		jogadora.lanterna.enabled = (
			not jogadora.lanterna.enabled
		)

		if jogadora.lanterna.enabled:
			avisar("Lanterna ligada!")
		else:
			avisar("Lanterna desligada!")


func comecar_nova_aventura() -> void:
	vidas = 3
	pontos = 0
	cristais_aventura = 0

	encerrado = false
	vitoria = false
	trocando_fase = false

	checkpoint.clear()

	if preparar_fase(1):
		registrar_checkpoint(fase.inicio)
		mostrar_abertura_fase()


# ==========================================
# BAUS, CHAVES E PORTOES
# ==========================================

func interagir() -> void:
	var posicoes: Array[Vector2i] = [
		jogadora.celula,
		jogadora.celula + Vector2i.UP,
		jogadora.celula + Vector2i.DOWN,
		jogadora.celula + Vector2i.LEFT,
		jogadora.celula + Vector2i.RIGHT
	]

	# Primeiro verifica os baus.
	for p in posicoes:
		if not tem_bau_fechado(p):
			continue

		if not fase.bau_visivel(p):
			continue

		fase.baus[p]["aberto"] = true

		tocar_som("Bau")

		var tipo: String = String(
			fase.baus[p]["tipo"]
		)

		match tipo:
			"chave":
				var id: String = String(
					fase.baus[p]["chave_id"]
				)

				chaves[id] = true
				chaves_encontradas += 1
				tem_chave = true

				pontos += fase.xp_segredo

				interface.mostrar_popup(
					"Chave %s encontrada!" % id,
					"chave",
					2.0
				)

				mostrar_recompensa_visual(
					"chave"
				)

			"vida":
				vidas = mini(
					VIDAS_MAXIMAS,
					vidas + 1
				)

				pontos += 75

				interface.mostrar_popup(
					"Vida extra encontrada!",
					"vida",
					2.0
				)

				mostrar_recompensa_visual(
					"vida"
				)

			"cristal":
				pontos += 200

				interface.mostrar_popup(
					"Tesouro encontrado: +200 XP!",
					"bau",
					2.0
				)

				mostrar_recompensa_visual(
					"cristal"
				)

		return

	# Depois verifica os portoes.
	for p in posicoes:
		if not fase.portao_fechado(p):
			continue

		var id: String = String(
			fase.portoes[p]["id"]
		)

		if chaves.has(id):
			chaves.erase(id)

			tem_chave = not chaves.is_empty()

			fase.abrir_portao(p)
			pontos += 150

			tocar_som("Portao")

			# Salva automaticamente.
			registrar_checkpoint(p)

			interface.mostrar_popup(
				"Portao %s aberto! Checkpoint salvo." % id,
				"portao",
				2.5
			)

		else:
			avisar(
				"Este portao exige a chave correspondente."
			)

		return


# ==========================================
# VIDAS E DERROTA
# ==========================================

func receber_dano(motivo: String) -> void:
	if encerrado or trocando_fase:
		return

	if jogadora.imunidade > 0.0:
		return

	vidas -= 1

	tocar_som("Dano")

	if vidas <= 0:
		encerrado = true
		vitoria = false
		return

	avisar(motivo)

	# Nao teleporta ao receber dano.
	jogadora.imunidade = TEMPO_PROTECAO


func ganhar() -> void:
	if encerrado:
		return

	encerrado = true
	vitoria = true

	cristais_aventura += cristais_pegos

	pontos += vidas * 100

	tocar_som("Vitoria")


# ==========================================
# MENSAGENS E SONS
# ==========================================

func avisar(msg: String) -> void:
	aviso = msg
	aviso_tempo = 1.4

	interface.mostrar_popup(
		msg,
		"aviso",
		1.4
	)


func tocar_som(nome: String) -> void:
	var reprodutor: AudioStreamPlayer = (
		get_node_or_null("Audio/" + nome)
		as AudioStreamPlayer
	)

	if reprodutor != null:
		if reprodutor.stream != null:
			reprodutor.play()


# ==========================================
# ANIMACAO DAS RECOMPENSAS
# ==========================================

func mostrar_recompensa_visual(
	tipo: String
) -> void:
	var caminho: String = ""

	match tipo:
		"chave":
			caminho = (
				"res://assets/objetos/chave.png"
			)

		"vida":
			caminho = (
				"res://assets/objetos/coracao.png"
			)

		"cristal":
			caminho = (
				"res://assets/objetos/cristal_0.png"
			)

	if caminho.is_empty():
		return

	var textura: Texture2D = (
		load(caminho) as Texture2D
	)

	if textura == null:
		return

	var simbolo := Sprite2D.new()

	simbolo.texture = textura
	simbolo.position = Vector2(0, -32)
	simbolo.scale = Vector2(1.3, 1.3)
	simbolo.z_index = 20

	simbolo.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	jogadora.add_child(simbolo)

	var animacao := create_tween()

	animacao.tween_property(
		simbolo,
		"position:y",
		-66.0,
		0.95
	)

	animacao.tween_property(
		simbolo,
		"modulate:a",
		0.0,
		0.40
	)

	animacao.tween_callback(
		simbolo.queue_free
	)
