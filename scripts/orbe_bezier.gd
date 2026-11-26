
extends Node2D

const T: float = 32.0

const CORES = [
	Color("#cf69ff"),
	Color("#9e6dff"),
	Color("#f287d8"),
	Color("#b18dff")
]

var jogo
var guardioes: Array[Dictionary] = []
var rotulos: Array[Label] = []

var ativo: bool = false
var tentou_carregar: bool = false
var mostrar_curvas: bool = false
var avisou_sala: bool = false
var tempo: float = 0.0
var fase_observada = null

var sala_minima: Vector2i = Vector2i.ZERO
var sala_maxima: Vector2i = Vector2i.ZERO


func _ready() -> void:
	jogo = get_parent().get_parent()
	z_index = 8
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func carregar_guardioes() -> void:
	guardioes.clear()
	ativo = false
	tempo = 0.0
	avisou_sala = false

	var arquivo: String = (
		"res://dados/fase%02d.json" % jogo.fase_atual
	)

	if not FileAccess.file_exists(arquivo):
		push_error("Nao encontrei " + arquivo)
		return

	var conteudo: String = (
		FileAccess.get_file_as_string(arquivo)
	)

	var lido: Variant = JSON.parse_string(conteudo)

	if not (lido is Dictionary):
		push_error("JSON invalido: " + arquivo)
		return

	var dados: Dictionary = lido

	if not dados.has("orbe_bezier"):
		push_error("Falta a secao orbe_bezier no JSON.")
		return

	var configuracao: Dictionary = dados["orbe_bezier"]
	var sala: Dictionary = configuracao.get("sala", {})

	sala_minima = Vector2i(
		int(sala.get("x_min", 0)),
		int(sala.get("y_min", 0))
	)

	sala_maxima = Vector2i(
		int(sala.get("x_max", 0)),
		int(sala.get("y_max", 0))
	)

	var entradas: Array = configuracao.get(
		"guardioes",
		[]
	)

	for elemento in entradas:
		if not (elemento is Dictionary):
			continue

		var descricao: Dictionary = elemento

		var coordenadas: Array = descricao.get(
			"pontos",
			[]
		)

		if coordenadas.size() != 4:
			continue

		var pontos: Array = []

		for par in coordenadas:
			var celula := Vector2(
				float(par[0]),
				float(par[1])
			)

			pontos.append(
				celula * T + Vector2(16.0, 16.0)
			)

		guardioes.append({
			"pontos": pontos,
			"duracao": maxf(
				0.8,
				float(descricao.get("duracao", 4.0))
			),
			"defasagem": float(
				descricao.get("defasagem", 0.0)
			),
			"posicao": pontos[0],
			"parametro": 0.0,
			"sentido": 1.0
		})

	ativo = guardioes.size() == 4

	if not ativo:
		push_error(
			"A Camara das Curvas precisa de "
			+ "quatro guardias no JSON."
		)


func curva_bezier(p: Array, t: float) -> Vector2:
	t = clampf(t, 0.0, 1.0)

	var u: float = 1.0 - t

	var p0: Vector2 = p[0]
	var p1: Vector2 = p[1]
	var p2: Vector2 = p[2]
	var p3: Vector2 = p[3]

	return (
		p0 * (u * u * u)
		+ p1 * (3.0 * u * u * t)
		+ p2 * (3.0 * u * t * t)
		+ p3 * (t * t * t)
	)


func _process(delta: float) -> void:
	if jogo == null or jogo.fase == null:
		return

	# As orbes so existem nas fases 2 e 4.
	if jogo.fase_atual != 2 and jogo.fase_atual != 4:
		if ativo or tentou_carregar:
			ativo = false
			tentou_carregar = false
			fase_observada = null

			guardioes.clear()
			apagar_rotulos()
			queue_redraw()

		return

	# Recarrega as curvas ao trocar a fase
	# ou restaurar um checkpoint.
	if fase_observada != jogo.fase:
		fase_observada = jogo.fase
		tentou_carregar = true

		apagar_rotulos()
		carregar_guardioes()

		if mostrar_curvas:
			atualizar_rotulos()

	if not ativo:
		return

	if jogo.encerrado or jogo.trocando_fase:
		return

	tempo += delta

	var celula: Vector2i = jogo.jogadora.celula

	if (
		not avisou_sala
		and celula.x >= sala_minima.x
		and celula.x <= sala_maxima.x
		and celula.y >= sala_minima.y
		and celula.y <= sala_maxima.y
	):
		avisou_sala = true

		var mensagem: String = (
			"CAMARA DAS CURVAS: observe as guardias "
			+ "e alcance a chave!"
		)

		if jogo.fase_atual == 4:
			mensagem = (
				"CAMARA FINAL: atravesse as guardias "
				+ "e encontre a chave real!"
			)

		jogo.interface.mostrar_popup(
			mensagem,
			"aviso",
			3.0
		)

	var jogador_centro := Vector2(
		float(celula.x) * T + T * 0.5,
		float(celula.y) * T + T * 0.5
	)

	for i in range(guardioes.size()):
		var guardia: Dictionary = guardioes[i]

		var duracao: float = float(
			guardia["duracao"]
		)

		var defasagem: float = float(
			guardia["defasagem"]
		)

		var ciclo: float = fposmod(
			tempo / duracao + defasagem,
			2.0
		)

		var t: float = (
			ciclo if ciclo <= 1.0
			else 2.0 - ciclo
		)

		var sentido: float = (
			1.0 if ciclo <= 1.0
			else -1.0
		)

		var local: Vector2 = curva_bezier(
			guardia["pontos"],
			t
		)

		guardia["posicao"] = local
		guardia["parametro"] = t
		guardia["sentido"] = sentido

		if jogador_centro.distance_to(local) < 19.0:
			jogo.receber_dano(
				"Uma guardia magica atingiu voce!"
			)

	queue_redraw()


func apagar_rotulos() -> void:
	for rotulo in rotulos:
		if is_instance_valid(rotulo):
			rotulo.queue_free()

	rotulos.clear()


func atualizar_rotulos() -> void:
	apagar_rotulos()

	if not mostrar_curvas or guardioes.is_empty():
		return

	var pontos: Array = guardioes[0]["pontos"]

	for i in range(4):
		var p: Vector2 = pontos[i]

		var rotulo := Label.new()
		rotulo.text = "P%d" % i

		rotulo.position = (
			p + Vector2(-9.0, -25.0)
		)

		rotulo.add_theme_font_size_override(
			"font_size",
			12
		)

		rotulo.add_theme_color_override(
			"font_color",
			Color("#ffeab9")
		)

		rotulo.add_theme_color_override(
			"font_shadow_color",
			Color.BLACK
		)

		rotulo.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)

		add_child(rotulo)
		rotulos.append(rotulo)


func _unhandled_key_input(event: InputEvent) -> void:
	if jogo == null:
		return

	if (
		jogo.fase_atual != 2
		and jogo.fase_atual != 4
	):
		return

	if not (event is InputEventKey):
		return

	var tecla: InputEventKey = event as InputEventKey

	if not tecla.pressed or tecla.echo:
		return

	if tecla.keycode != KEY_B:
		return

	mostrar_curvas = not mostrar_curvas

	atualizar_rotulos()
	queue_redraw()

	if mostrar_curvas:
		jogo.interface.mostrar_popup(
			"BEZIER: quatro trajetorias e "
			+ "pontos de controle P0, P1, P2, P3.",
			"aviso",
			2.8
		)
	else:
		jogo.interface.mostrar_popup(
			"Curvas ocultadas. Boa sorte na travessia!",
			"aviso",
			1.5
		)


func _draw() -> void:
	if not ativo:
		return

	# Tecla B: mostra as curvas e
	# os quatro pontos de controle.
	if mostrar_curvas:
		for i in range(guardioes.size()):
			var guardia: Dictionary = guardioes[i]
			var pontos: Array = guardia["pontos"]

			var cor: Color = CORES[
				i % CORES.size()
			]

			for j in range(3):
				var a: Vector2 = pontos[j]
				var b: Vector2 = pontos[j + 1]

				draw_line(
					a,
					b,
					Color(
						cor.r,
						cor.g,
						cor.b,
						0.45
					),
					1.4
				)

			var linha := PackedVector2Array()

			for k in range(49):
				linha.append(
					curva_bezier(
						pontos,
						float(k) / 48.0
					)
				)

			draw_polyline(
				linha,
				cor,
				2.3,
				true
			)

			for ponto in pontos:
				var p: Vector2 = ponto

				draw_circle(
					p,
					3.5,
					cor
				)

	# Quatro guardias roxas animadas.
	for i in range(guardioes.size()):
		var guardia: Dictionary = guardioes[i]

		var posicao: Vector2 = (
			guardia["posicao"]
		)

		var cor: Color = CORES[
			i % CORES.size()
		]

		var t: float = float(
			guardia["parametro"]
		)

		var sentido: float = float(
			guardia["sentido"]
		)

		var pontos: Array = guardia["pontos"]

		# Rastro luminoso.
		for r in range(3, 0, -1):
			var t_rastro: float = clampf(
				t - sentido * float(r) * 0.065,
				0.0,
				1.0
			)

			var anterior: Vector2 = curva_bezier(
				pontos,
				t_rastro
			)

			draw_circle(
				anterior,
				float(5 - r),
				Color(
					cor.r,
					cor.g,
					cor.b,
					float(4 - r) * 0.08
				)
			)

		var pulsar: float = (
			1.0
			+ sin(
				tempo * 7.0 + float(i)
			) * 0.12
		)

		draw_circle(
			posicao,
			16.0 * pulsar,
			Color(cor.r, cor.g, cor.b, 0.13)
		)

		draw_circle(
			posicao,
			11.0 * pulsar,
			Color(cor.r, cor.g, cor.b, 0.32)
		)

		# Nucleo pixel art.
		draw_rect(
			Rect2(
				posicao - Vector2(7, 7),
				Vector2(14, 14)
			),
			cor
		)

		draw_rect(
			Rect2(
				posicao - Vector2(3, 3),
				Vector2(6, 6)
			),
			Color("#fff3ff")
		)
