
extends Control

## AVENTURA DOS CRISTAIS
## RECORTE DE LINHAS - COHEN-SUTHERLAND
##
## Fase 4: demonstra a regiao visivel da Camera2D
## e calcula o recorte de um segmento.
##
## K = mostrar ou ocultar a demonstracao.
## C = alterar zoom (ja existe em cenario.gd).
##
## O algoritmo abaixo foi implementado em GDScript.
## Ele nao substitui o recorte interno do Godot.

const TAMANHO_CELULA: float = 32.0

# Codigos binarios das regioes externas.
const ESQUERDA: int = 1
const DIREITA: int = 2
const ABAIXO: int = 4
const ACIMA: int = 8

var jogo = null
var mostrar: bool = false
var tempo: float = 0.0


func _ready() -> void:
	jogo = get_parent().get_parent()

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	z_index = 20
	visible = false


# =============================================
# CALCULO DO RETANGULO VISIVEL
# =============================================

func retangulo_da_camera() -> Rect2:
	var camera: Camera2D = jogo.camera

	var centro: Vector2 = (
		camera.get_screen_center_position()
	)

	var tamanho_tela: Vector2 = (
		get_viewport_rect().size
	)

	var zoom: Vector2 = camera.zoom

	var largura_visivel: float = (
		tamanho_tela.x / maxf(zoom.x, 0.001)
	)

	var altura_visivel: float = (
		tamanho_tela.y / maxf(zoom.y, 0.001)
	)

	var dimensoes := Vector2(
		largura_visivel,
		altura_visivel
	)

	return Rect2(
		centro - dimensoes * 0.5,
		dimensoes
	)


# =============================================
# CODIGO DE REGIAO DE COHEN-SUTHERLAND
# =============================================

func codigo_regiao(
	p: Vector2,
	janela: Rect2
) -> int:
	var codigo: int = 0

	var esquerda: float = janela.position.x
	var direita: float = janela.end.x
	var cima: float = janela.position.y
	var baixo: float = janela.end.y

	if p.x < esquerda:
		codigo |= ESQUERDA

	elif p.x > direita:
		codigo |= DIREITA

	if p.y < cima:
		codigo |= ACIMA

	elif p.y > baixo:
		codigo |= ABAIXO

	return codigo


# =============================================
# ALGORITMO COHEN-SUTHERLAND
# =============================================

func recortar_segmento(
	ponto_a: Vector2,
	ponto_b: Vector2,
	janela: Rect2
) -> Dictionary:
	var a: Vector2 = ponto_a
	var b: Vector2 = ponto_b

	for tentativa in range(12):
		var codigo_a: int = codigo_regiao(
			a,
			janela
		)

		var codigo_b: int = codigo_regiao(
			b,
			janela
		)

		# Os dois pontos estao dentro:
		# o segmento restante e aceito.
		if codigo_a == 0 and codigo_b == 0:
			return {
				"visivel": true,
				"a": a,
				"b": b
			}

		# Os dois pontos estao do mesmo lado
		# de uma fronteira externa:
		# segmento inteiramente rejeitado.
		if (codigo_a & codigo_b) != 0:
			return {
				"visivel": false
			}

		# Pelo menos um ponto esta fora.
		# Calculamos a intersecao com uma
		# das bordas da janela retangular.
		var codigo_fora: int = codigo_a

		if codigo_fora == 0:
			codigo_fora = codigo_b

		var ponto: Vector2 = Vector2.ZERO
		var dx: float = b.x - a.x
		var dy: float = b.y - a.y

		if (codigo_fora & ACIMA) != 0:
			if absf(dy) < 0.00001:
				return {"visivel": false}

			ponto.y = janela.position.y

			ponto.x = a.x + dx * (
				(ponto.y - a.y) / dy
			)

		elif (codigo_fora & ABAIXO) != 0:
			if absf(dy) < 0.00001:
				return {"visivel": false}

			ponto.y = janela.end.y

			ponto.x = a.x + dx * (
				(ponto.y - a.y) / dy
			)

		elif (codigo_fora & DIREITA) != 0:
			if absf(dx) < 0.00001:
				return {"visivel": false}

			ponto.x = janela.end.x

			ponto.y = a.y + dy * (
				(ponto.x - a.x) / dx
			)

		elif (codigo_fora & ESQUERDA) != 0:
			if absf(dx) < 0.00001:
				return {"visivel": false}

			ponto.x = janela.position.x

			ponto.y = a.y + dy * (
				(ponto.x - a.x) / dx
			)

		# Substituimos o ponto externo pela
		# intersecao calculada.
		if codigo_fora == codigo_a:
			a = ponto
		else:
			b = ponto

	return {"visivel": false}


# =============================================
# TECLA K - DEMONSTRACAO
# =============================================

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

	if tecla.keycode != KEY_K:
		return

	if jogo == null or jogo.fase == null:
		return

	if jogo.fase.numero_fase != 4:
		return

	mostrar = not mostrar
	visible = mostrar

	if mostrar:
		jogo.interface.mostrar_popup(
			"RECORTE 2D: Cohen-Sutherland ativado!",
			"aviso",
			2.0
		)
	else:
		jogo.interface.mostrar_popup(
			"Visualizacao do recorte desativada.",
			"aviso",
			1.5
		)

	queue_redraw()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if jogo == null or jogo.fase == null:
		return

	if jogo.fase.numero_fase != 4:
		if mostrar:
			mostrar = false
			visible = false
		return

	if not mostrar:
		return

	tempo += delta

	if tempo >= 0.08:
		tempo = 0.0
		queue_redraw()


# =============================================
# CONVERSAO PARA O MINIMAPA
# =============================================

func ponto_no_mini(
	ponto_mundo: Vector2,
	origem: Vector2,
	escala: float
) -> Vector2:
	return (
		origem + ponto_mundo * escala
	)


func desenhar_texto(
	p: Vector2,
	mensagem: String,
	tamanho: int,
	cor: Color
) -> void:
	var fonte: Font = get_theme_default_font()

	draw_string(
		fonte,
		p,
		mensagem,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		tamanho,
		cor
	)


# =============================================
# VISUALIZACAO DIDATICA
# =============================================

func _draw() -> void:
	if not mostrar:
		return

	if jogo == null or jogo.fase == null:
		return

	if jogo.fase.numero_fase != 4:
		return

	var fase = jogo.fase

	var largura_mundo: float = (
		float(fase.largura) * TAMANHO_CELULA
	)

	var altura_mundo: float = (
		float(fase.altura) * TAMANHO_CELULA
	)

	var largura_painel: float = 354.0
	var altura_painel: float = 245.0

	var largura_tela: float = (
		get_viewport_rect().size.x
	)

	var painel := Rect2(
		largura_tela - largura_painel - 14.0,
		83.0,
		largura_painel,
		altura_painel
	)

	var fundo := Color(0.035, 0.095, 0.11, 0.94)
	var dourado := Color("#e7c17a")

	draw_rect(painel, fundo)

	draw_rect(
		painel,
		dourado,
		false,
		2.0
	)

	desenhar_texto(
		painel.position + Vector2(12, 25),
		"CG: RECORTE COHEN-SUTHERLAND",
		15,
		dourado
	)

	# Escala para caber o mapa inteiro.
	var escala: float = minf(
		310.0 / largura_mundo,
		148.0 / altura_mundo
	)

	var origem := (
		painel.position + Vector2(18, 42)
	)

	# Desenha a planta do mapa.
	for y in range(fase.altura):
		for x in range(fase.largura):
			var posicao := Vector2(
				float(x) * TAMANHO_CELULA,
				float(y) * TAMANHO_CELULA
			)

			var destino: Vector2 = (
				ponto_no_mini(
					posicao,
					origem,
					escala
				)
			)

			var cor := Color("#2c594a")

			var celula: String = fase.tipo(
				Vector2i(x, y)
			)

			if celula == "#":
				cor = Color("#69776b")

			elif celula == "V":
				cor = Color("#408844")

			draw_rect(
				Rect2(
					destino,
					Vector2.ONE * maxf(
						1.0,
						TAMANHO_CELULA * escala
					)
				),
				cor
			)

	# Retangulo que a Camera2D visualiza.
	var janela: Rect2 = retangulo_da_camera()

	var janela_mini := Rect2(
		ponto_no_mini(
			janela.position,
			origem,
			escala
		),
		janela.size * escala
	)

	draw_rect(
		janela_mini,
		Color(0.96, 0.78, 0.38, 0.17)
	)

	draw_rect(
		janela_mini,
		Color("#ffdf8a"),
		false,
		2.0
	)

	# Segmento de exemplo:
	# da personagem ate a EXIT.
	var personagem: Vector2 = (
		Vector2(jogo.jogadora.celula)
		* TAMANHO_CELULA
		+ Vector2(16, 16)
	)

	var saida: Vector2 = (
		Vector2(fase.saida)
		* TAMANHO_CELULA
		+ Vector2(16, 16)
	)

	var inicio_mini: Vector2 = ponto_no_mini(
		personagem,
		origem,
		escala
	)

	var fim_mini: Vector2 = ponto_no_mini(
		saida,
		origem,
		escala
	)

	# Segmento original em cinza.
	draw_line(
		inicio_mini,
		fim_mini,
		Color("#b5b5b5"),
		1.5
	)

	# Nosso algoritmo encontra a parte
	# do segmento que cruza a janela.
	var resultado: Dictionary = (
		recortar_segmento(
			personagem,
			saida,
			janela
		)
	)

	if bool(resultado["visivel"]):
		var a: Vector2 = ponto_no_mini(
			resultado["a"],
			origem,
			escala
		)

		var b: Vector2 = ponto_no_mini(
			resultado["b"],
			origem,
			escala
		)

		draw_line(
			a,
			b,
			Color("#61f2b3"),
			3.0
		)

	# Personagem e EXIT no mapa inteiro.
	draw_circle(
		inicio_mini,
		4.0,
		Color("#c88cff")
	)

	draw_circle(
		fim_mini,
		4.0,
		Color("#ffe18d")
	)

	var texto_resultado: String = (
		"Segmento: ACEITO / RECORTADO"
		if bool(resultado["visivel"])
		else "Segmento: FORA DA JANELA"
	)

	desenhar_texto(
		painel.position + Vector2(14, 209),
		texto_resultado,
		13,
		Color("#a7f1ce")
	)

	desenhar_texto(
		painel.position + Vector2(14, 230),
		"K: ocultar  |  C: alterar zoom",
		13,
		Color("#ebce95")
	)
