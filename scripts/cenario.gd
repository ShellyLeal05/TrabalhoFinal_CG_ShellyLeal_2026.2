
extends Node2D

## AVENTURA DOS CRISTAIS - CENARIO
## Fase 3: caverna escura com lanternas e chamas.
## Fase 4: ao ATRAVESSAR o portao final, o santuario escurece.
## C: compara dois recortes da Camera2D na fase 4.
## F3/F4: atalhos temporarios de teste.

const T: int = 32
const RADIAL = preload("res://assets/objetos/luz_radial.png")
const CHAO = [
	preload("res://assets/tiles/chao_0.png"),
	preload("res://assets/tiles/chao_1.png"),
	preload("res://assets/tiles/chao_2.png")
]
const PAREDE = [
	preload("res://assets/tiles/parede_0.png"),
	preload("res://assets/tiles/parede_1.png"),
	preload("res://assets/tiles/parede_2.png")
]
const FOLHA = [
	preload("res://assets/tiles/folha_0.png"),
	preload("res://assets/tiles/folha_1.png"),
	preload("res://assets/tiles/folha_2.png")
]

var fase
var jogo
var ambiente: CanvasModulate
var luzes: Array[PointLight2D] = []
var locais: Array[Vector2i] = []
var tempo: float = 0.0
var vista_ampliada: bool = false
var altar_desperto: bool = false
var aviso_altar: bool = false


func _ready() -> void:
	jogo = get_parent().get_parent()
	ambiente = CanvasModulate.new()
	ambiente.name = "IluminacaoAmbiente"
	add_child(ambiente)
	ambiente.color = Color.WHITE


func configurar(dados) -> void:
	fase = dados
	tempo = 0.0
	vista_ampliada = false
	altar_desperto = false
	aviso_altar = false

	for luz in luzes:
		if is_instance_valid(luz):
			luz.queue_free()
	luzes.clear()
	locais.clear()

	jogo.camera.zoom = Vector2(1.8, 1.8)
	jogo.jogadora.lanterna.texture = RADIAL
	jogo.jogadora.lanterna.enabled = true

	if fase.numero_fase == 3:
		ambiente.color = Color(0.19, 0.22, 0.28)
		jogo.jogadora.lanterna.energy = 1.50
		jogo.jogadora.lanterna.texture_scale = 1.15
		jogo.jogadora.lanterna.color = Color(1.0, 0.90, 0.72)
	else:
		ambiente.color = Color.WHITE
		jogo.jogadora.lanterna.energy = 0.50
		jogo.jogadora.lanterna.texture_scale = 1.7
		jogo.jogadora.lanterna.color = Color(1.0, 0.85, 0.65)

	if fase.numero_fase == 3 or fase.numero_fase == 4:
		for fogo in fase.dados_fogos:
			var p: Vector2i = fase.pos(fogo["pos"])
			var luz := PointLight2D.new()
			luz.name = "BrilhoDaChama"
			luz.texture = RADIAL
			luz.texture_scale = 1.05
			luz.energy = 1.13
			luz.color = Color(1.0, 0.47, 0.18)
			luz.position = Vector2(p) * T + Vector2(16, 16)
			add_child(luz)
			luzes.append(luz)
			locais.append(p)

	queue_redraw()


func depois_do_portao_final() -> bool:
	if fase == null or fase.numero_fase != 4:
		return false
	if jogo == null or jogo.fase == null:
		return false

	# No fase04.json o ultimo portao esta em (44,16).
	# A escuridao comeca ao pisar na regiao a direita do portao.
	var portao_final := Vector2i(44, 16)

	return (
		jogo.jogadora.celula.x > portao_final.x
		and not jogo.fase.portao_fechado(portao_final)
	)


func _process(delta: float) -> void:
	if fase == null or jogo == null:
		return

	tempo += delta

	if fase.numero_fase == 4:
		if depois_do_portao_final():
			altar_desperto = true

			if not aviso_altar and not jogo.encerrado:
				aviso_altar = true
				jogo.interface.mostrar_popup(
					"O ALTAR FINAL DESPERTOU! A luz atrai guardias!",
					"aviso",
					3.0
				)
		else:
			altar_desperto = false

		# Escurecimento gradual, nao instantaneo.
		var alvo: Color = Color.WHITE
		if altar_desperto:
			alvo = Color(0.20, 0.23, 0.31)

		ambiente.color = ambiente.color.lerp(
			alvo,
			minf(1.0, delta * 1.8)
		)

		# A personagem precisa da lanterna no setor escuro.
		# Nao alteramos 'enabled', preservando a tecla L.
		if altar_desperto:
			jogo.jogadora.lanterna.energy = 1.45
			jogo.jogadora.lanterna.texture_scale = 1.25
		else:
			jogo.jogadora.lanterna.energy = 0.5
			jogo.jogadora.lanterna.texture_scale = 1.7

	if fase.numero_fase != 3 and fase.numero_fase != 4:
		return

	var armadilhas = get_parent().get_node_or_null("Armadilhas")
	if armadilhas == null:
		return

	for i in range(luzes.size()):
		var luz: PointLight2D = luzes[i]
		if not is_instance_valid(luz):
			continue

		var iluminacao_ativa: bool = (
			fase.numero_fase == 3 or altar_desperto
		)

		luz.visible = (
			iluminacao_ativa
			and armadilhas.aceso(locais[i])
		)

		luz.energy = (
			1.07 + sin(tempo * 8.0 + float(i)) * 0.16
		)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return

	var tecla: InputEventKey = event as InputEventKey
	if not tecla.pressed or tecla.echo:
		return

	# Atalhos temporarios de teste.
	# Eles substituem o checkpoint salvo.
	if tecla.keycode == KEY_F3 or tecla.keycode == KEY_F4:
		if jogo.trocando_fase:
			return

		var numero: int = (
			3 if tecla.keycode == KEY_F3 else 4
		)

		jogo.encerrado = false
		jogo.vitoria = false
		jogo.vidas = maxi(3, jogo.vidas)

		if jogo.preparar_fase(numero):
			jogo.registrar_checkpoint(jogo.fase.inicio)
			jogo.mostrar_abertura_fase()
			jogo.tocar_som("Inicio")

		get_viewport().set_input_as_handled()
		return

	if (
		tecla.keycode == KEY_C
		and fase != null
		and fase.numero_fase == 4
	):
		vista_ampliada = not vista_ampliada

		jogo.camera.zoom = (
			Vector2(1.0, 1.0)
			if vista_ampliada
			else Vector2(1.8, 1.8)
		)

		var mensagem: String = (
			"CAMERA: regiao visivel ampliada (recorte 2D)"
			if vista_ampliada
			else "CAMERA: visao aproximada da aventureira"
		)

		jogo.interface.mostrar_popup(
			mensagem,
			"aviso",
			2.0
		)

		get_viewport().set_input_as_handled()


func _draw() -> void:
	if fase == null:
		return

	var cor_chao := Color.WHITE
	var cor_parede := Color.WHITE
	var cor_folha := Color.WHITE

	match fase.numero_fase:
		2:
			cor_chao = Color(0.73, 0.89, 0.98)
			cor_parede = Color(0.55, 0.77, 0.96)
			cor_folha = Color(0.72, 0.96, 0.88)

		3:
			cor_chao = Color(0.87, 0.77, 0.72)
			cor_parede = Color(0.91, 0.69, 0.61)
			cor_folha = Color(0.81, 0.83, 0.66)

		4:
			cor_chao = Color(1.0, 0.92, 0.77)
			cor_parede = Color(1.0, 0.85, 0.63)
			cor_folha = Color(0.83, 0.92, 0.71)

	for y in range(fase.altura):
		for x in range(fase.largura):
			var p := Vector2(x * T, y * T)
			var variacao: int = posmod(
				x * 7 + y * 13,
				3
			)

			draw_texture(
				CHAO[variacao],
				p,
				cor_chao
			)

			var celula: String = fase.tipo(Vector2i(x, y))

			if celula == "#":
				draw_texture(
					PAREDE[variacao],
					p,
					cor_parede
				)

			elif celula == "V":
				draw_texture(
					FOLHA[variacao],
					p,
					cor_folha
				)
