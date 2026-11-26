
extends Control

## AVENTURA DOS CRISTAIS - INTERFACE
## HUD, popups tematicos e tela final com imagem do templo.
## Substitua TODO o conteudo de scripts/interface.gd.

const ICONE_GEMA = preload("res://assets/objetos/cristal_0.png")
const ICONE_CHAVE = preload("res://assets/objetos/chave.png")
const ICONE_VIDA = preload("res://assets/objetos/coracao.png")
const ICONE_BAU = preload("res://assets/objetos/bau_aberto.png")
const ICONE_PORTAO = preload("res://assets/objetos/portao_aberto.png")
const FOLHAGEM = preload("res://assets/tiles/folha_0.png")

const CAMINHO_VITORIA: String = (
	"res://assets/interface/vitoria_templo.png"
)

var jogo
var fonte: Font

var largura: float = 1280.0
var altura: float = 768.0

var popup_mensagem: String = ""
var popup_categoria: String = ""
var popup_tempo: float = 0.0
var popup_duracao: float = 2.0
var popup_decorrido: float = 0.0

var tempo_animacao: float = 0.0
var tempo_vitoria: float = 0.0
var estava_em_vitoria: bool = false

var fundo_vitoria: Texture2D = null
var tempo_sessao: float = 0.0


# ==========================================
# CONFIGURACAO
# ==========================================

func configurar(controlador) -> void:
	jogo = controlador
	fonte = get_theme_default_font()

	if ResourceLoader.exists(CAMINHO_VITORIA):
		fundo_vitoria = load(
			CAMINHO_VITORIA
		) as Texture2D
	else:
		push_warning(
			"Coloque vitoria_templo.png em res://assets/interface/"
		)

	queue_redraw()


func mostrar_popup(
	mensagem: String,
	categoria: String = "aviso",
	duracao: float = 2.0
) -> void:
	if (
		mensagem == popup_mensagem
		and popup_tempo > 0.0
	):
		return

	popup_mensagem = mensagem
	popup_categoria = categoria

	popup_duracao = maxf(0.7, duracao)
	popup_tempo = popup_duracao
	popup_decorrido = 0.0

	queue_redraw()


func _process(delta: float) -> void:
	tempo_animacao += delta

	if (
		jogo != null
		and not jogo.encerrado
		and not jogo.trocando_fase
	):
		tempo_sessao += delta

	var esta_vencendo: bool = (
		jogo != null
		and jogo.encerrado
		and jogo.vitoria
	)

	if esta_vencendo:
		if not estava_em_vitoria:
			tempo_vitoria = 0.0

		tempo_vitoria += delta
	else:
		tempo_vitoria = 0.0

	estava_em_vitoria = esta_vencendo

	if popup_tempo > 0.0:
		popup_tempo = maxf(
			0.0,
			popup_tempo - delta
		)

		popup_decorrido += delta

	queue_redraw()


# ==========================================
# TEXTO
# ==========================================

func texto(
	posicao: Vector2,
	mensagem: String,
	tamanho: int = 20,
	cor: Color = Color.WHITE
) -> void:
	if fonte == null:
		return

	draw_string(
		fonte,
		posicao + Vector2(2, 2),
		mensagem,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		tamanho,
		Color(0, 0, 0, 0.8 * cor.a)
	)

	draw_string(
		fonte,
		posicao,
		mensagem,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		tamanho,
		cor
	)


func texto_centrado(
	x: float,
	y: float,
	mensagem: String,
	tamanho: int,
	cor: Color
) -> void:
	if fonte == null:
		return

	var medida: float = fonte.get_string_size(
		mensagem,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		tamanho
	).x

	texto(
		Vector2(x - medida * 0.5, y),
		mensagem,
		tamanho,
		cor
	)


# ==========================================
# MISSAO DINAMICA
# ==========================================

func objetivo_atual() -> String:
	if jogo.encerrado:
		if jogo.vitoria:
			return "META: templo concluido!"

		return "META: tente novamente!"

	if jogo.fase_atual == 2:
		if jogo.fase.tipo(Vector2i(25, 17)) == "#":
			return (
				"META: coloque a pedra A na placa "
				+ "para abrir a grade!"
			)

		if jogo.fase.portao_fechado(
			Vector2i(51, 17)
		):
			if jogo.chaves.has("serpente"):
				return (
					"META: destranque o portao da Serpente!"
				)

			return (
				"META: atravesse as curvas "
				+ "e descubra a chave!"
			)

		if jogo.fase.tipo(Vector2i(67, 17)) == "#":
			return "META: ative a placa B com outra pedra!"

		if jogo.fase.portao_fechado(
			Vector2i(73, 29)
		):
			if jogo.chaves.has("santuario"):
				return (
					"META: abra o portao final "
					+ "do Santuario!"
				)

			return (
				"META: procure a chave final "
				+ "atras da folhagem!"
			)

		if (
			jogo.cristais_pegos
			< jogo.fase.minimo_cristais
		):
			return (
				"META: %d/%d cristais para entrar na EXIT!"
				% [
					jogo.cristais_pegos,
					jogo.fase.minimo_cristais
				]
			)

		return "META: caminho liberado! Encontre a EXIT!"

	if jogo.fase.todos_portoes_abertos():
		if (
			jogo.cristais_pegos
			< jogo.fase.minimo_cristais
		):
			return (
				"META: %d/%d cristais para liberar a EXIT!"
				% [
					jogo.cristais_pegos,
					jogo.fase.minimo_cristais
				]
			)

		return "META: encontre a saida do templo!"

	var proxima: String = ""

	for p in jogo.fase.portoes:
		if not bool(
			jogo.fase.portoes[p]["aberto"]
		):
			proxima = String(
				jogo.fase.portoes[p]["id"]
			)
			break

	if jogo.chaves.has(proxima):
		return (
			"META: abra o portao %s!" % proxima
		)

	return (
		"META: encontre a chave %s escondida!"
		% proxima
	)


# ==========================================
# FOLHAGENS DA INTERFACE
# ==========================================

func desenhar_folhas() -> void:
	var balanco: float = (
		sin(tempo_animacao * 1.8) * 2.0
	)

	var cor := Color(1, 1, 1, 0.85)

	draw_texture_rect(
		FOLHAGEM,
		Rect2(balanco, 0, 38, 38),
		false,
		cor
	)

	draw_texture_rect(
		FOLHAGEM,
		Rect2(
			largura - 38 - balanco,
			0,
			38,
			38
		),
		false,
		cor
	)

	draw_texture_rect(
		FOLHAGEM,
		Rect2(
			0,
			altura - 38,
			38,
			38
		),
		false,
		cor
	)

	draw_texture_rect(
		FOLHAGEM,
		Rect2(
			largura - 38,
			altura - 38,
			38,
			38
		),
		false,
		cor
	)


# ==========================================
# POPUPS TEMATICOS
# ==========================================

func titulo_do_popup() -> String:
	match popup_categoria:
		"chave":
			return "CHAVE ENCONTRADA!"

		"vida":
			return "VIDA EXTRA!"

		"bau":
			return "TESOURO DESCOBERTO!"

		"portao":
			return "PASSAGEM ABERTA!"

	var mensagem: String = (
		popup_mensagem.to_lower()
	)

	if "trancad" in mensagem:
		return "PASSAGEM TRANCADA!"

	if (
		"serpente" in mensagem
		or "cobra" in mensagem
	):
		return "CUIDADO, AVENTUREIRA!"

	if (
		"fogo" in mensagem
		or "chamas" in mensagem
	):
		return "PERIGO NO TEMPLO!"

	return "AVISO DO TEMPLO"


func icone_do_popup() -> Texture2D:
	match popup_categoria:
		"chave":
			return ICONE_CHAVE

		"vida":
			return ICONE_VIDA

		"bau":
			return ICONE_BAU

		"portao":
			return ICONE_PORTAO

	return null


func desenhar_raizes_popup(
	alpha: float
) -> void:
	var balanco: float = (
		sin(tempo_animacao * 2.1) * 3.0
	)

	var marrom := Color(
		0.33, 0.27, 0.16, alpha
	)

	var verde := Color(
		0.27, 0.48, 0.27, alpha
	)

	draw_line(
		Vector2(-323, -55),
		Vector2(-303 + balanco, -28),
		marrom,
		5.0
	)

	draw_line(
		Vector2(-303 + balanco, -28),
		Vector2(-288 + balanco, -12),
		marrom,
		3.0
	)

	draw_line(
		Vector2(-315, -43),
		Vector2(-296 + balanco, -47),
		verde,
		3.0
	)

	draw_line(
		Vector2(323, -55),
		Vector2(303 - balanco, -27),
		marrom,
		5.0
	)

	draw_line(
		Vector2(303 - balanco, -27),
		Vector2(291 - balanco, -10),
		marrom,
		3.0
	)

	draw_line(
		Vector2(315, -42),
		Vector2(296 - balanco, -47),
		verde,
		3.0
	)


func desenhar_popup() -> void:
	if popup_tempo <= 0.0:
		return

	var entrada: float = clampf(
		popup_decorrido / 0.25,
		0.0,
		1.0
	)

	var saida: float = clampf(
		popup_tempo / 0.35,
		0.0,
		1.0
	)

	var alpha: float = minf(
		entrada,
		saida
	)

	var escala: float = 1.0

	if entrada < 0.75:
		escala = lerpf(
			0.86,
			1.04,
			entrada / 0.75
		)
	else:
		escala = lerpf(
			1.04,
			1.0,
			(entrada - 0.75) / 0.25
		)

	var deslocamento: float = (
		-16.0 * (1.0 - entrada)
	)

	var centro := Vector2(
		largura * 0.5,
		155.0 + deslocamento
	)

	draw_set_transform(
		centro,
		0.0,
		Vector2(escala, escala)
	)

	var sombra := Color(
		0.0, 0.0, 0.0, 0.45 * alpha
	)

	var pedra := Color(
		0.08, 0.15, 0.16, 0.98 * alpha
	)

	var pedra_clara := Color(
		0.15, 0.26, 0.25, alpha
	)

	var ouro := Color(
		0.86, 0.68, 0.37, alpha
	)

	var musgo := Color(
		0.22, 0.42, 0.25, alpha
	)

	draw_rect(
		Rect2(-319, -52, 650, 122),
		sombra
	)

	draw_rect(
		Rect2(-325, -60, 650, 120),
		pedra
	)

	draw_rect(
		Rect2(-318, -54, 636, 15),
		pedra_clara
	)

	draw_rect(
		Rect2(-318, 48, 636, 7),
		musgo
	)

	draw_rect(
		Rect2(-325, -60, 650, 120),
		ouro,
		false,
		4.0
	)

	draw_rect(
		Rect2(-315, -50, 630, 100),
		Color(
			0.40,
			0.49,
			0.35,
			alpha
		),
		false,
		2.0
	)

	for i in range(7):
		var xx: float = (
			-280.0 + float(i) * 92.0
		)

		draw_line(
			Vector2(xx, -54),
			Vector2(xx + 9, -48),
			Color(
				0.45,
				0.54,
				0.42,
				0.55 * alpha
			),
			2.0
		)

	for xx in [-325.0, 303.0]:
		for yy in [-60.0, 38.0]:
			draw_rect(
				Rect2(xx, yy, 22, 22),
				ouro
			)

			draw_rect(
				Rect2(
					xx + 5,
					yy + 5,
					12,
					12
				),
				pedra
			)

	desenhar_raizes_popup(alpha)

	var vento: float = (
		sin(tempo_animacao * 2.5) * 4.0
	)

	var cor_folha := Color(
		1,
		1,
		1,
		0.93 * alpha
	)

	draw_texture_rect(
		FOLHAGEM,
		Rect2(
			-333 + vento,
			-65,
			52,
			52
		),
		false,
		cor_folha
	)

	draw_texture_rect(
		FOLHAGEM,
		Rect2(
			281 - vento,
			-65,
			52,
			52
		),
		false,
		cor_folha
	)

	var icone: Texture2D = (
		icone_do_popup()
	)

	if icone != null:
		var pulsar: float = (
			1.0
			+ 0.08 * sin(
				tempo_animacao * 9.0
			)
		)

		var tamanho_icone: float = (
			48.0 * pulsar
		)

		draw_texture_rect(
			icone,
			Rect2(
				-270.0
				- tamanho_icone * 0.5,
				-tamanho_icone * 0.5,
				tamanho_icone,
				tamanho_icone
			),
			false,
			Color(1, 1, 1, alpha)
		)

	texto(
		Vector2(-225, -11),
		titulo_do_popup(),
		24,
		Color(
			1.0,
			0.85,
			0.48,
			alpha
		)
	)

	var tamanho_texto: int = 19

	if fonte != null:
		while tamanho_texto > 14:
			var medida: Vector2 = (
				fonte.get_string_size(
					popup_mensagem,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					tamanho_texto
				)
			)

			if medida.x <= 530.0:
				break

			tamanho_texto -= 1

	texto(
		Vector2(-225, 25),
		popup_mensagem,
		tamanho_texto,
		Color(
			0.91,
			0.94,
			0.86,
			alpha
		)
	)

	draw_set_transform(
		Vector2.ZERO,
		0.0,
		Vector2.ONE
	)


# ==========================================
# TEMPO DA SESSAO
# ==========================================

func relogio(
	segundos: float
) -> String:
	var total: int = maxi(
		0,
		int(segundos)
	)

	var horas: int = int(
		float(total) / 3600.0
	)

	var minutos: int = int(
		float(total % 3600) / 60.0
	)

	var resto: int = total % 60

	if horas > 0:
		return "%02d:%02d:%02d" % [
			horas,
			minutos,
			resto
		]

	return "%02d:%02d" % [
		minutos,
		resto
	]


# ==========================================
# BOTAO E ESCALA DA TELA FINAL
# ==========================================

func escala_final() -> Vector2:
	return Vector2(
		largura / 1280.0,
		altura / 768.0
	)


func area_botao_final() -> Rect2:
	var escala: Vector2 = escala_final()

	return Rect2(
		Vector2(470.0, 433.0) * escala,
		Vector2(340.0, 42.0) * escala
	)


func _input(
	event: InputEvent
) -> void:
	if jogo == null or not jogo.encerrado:
		return

	if (
		jogo.vitoria
		and event is InputEventKey
	):
		var tecla: InputEventKey = (
			event as InputEventKey
		)

		if (
			tecla.pressed
			and tecla.keycode == KEY_R
		):
			get_viewport().set_input_as_handled()
			return

	if not (event is InputEventMouseButton):
		return

	var clique: InputEventMouseButton = (
		event as InputEventMouseButton
	)

	if (
		not clique.pressed
		or clique.button_index != MOUSE_BUTTON_LEFT
	):
		return

	if not area_botao_final().has_point(
		clique.position
	):
		return

	get_viewport().set_input_as_handled()

	get_tree().change_scene_to_file(
		"res://cenas/menu_principal.tscn"
	)


# ==========================================
# CARTOES COM RESULTADOS DINAMICOS
# ==========================================

func cartao_vitoria(
	x: float,
	y: float,
	rotulo: String,
	valor: String,
	icone: Texture2D
) -> void:
	var retangulo := Rect2(
		x,
		y,
		270,
		53
	)

	draw_rect(
		retangulo,
		Color(
			0.08,
			0.18,
			0.18,
			0.94
		)
	)

	draw_rect(
		retangulo,
		Color("bda26a"),
		false,
		1.5
	)

	draw_texture_rect(
		icone,
		Rect2(
			x + 12.0,
			y + 11.0,
			30.0,
			30.0
		),
		false
	)

	texto(
		Vector2(
			x + 51,
			y + 21
		),
		rotulo,
		13,
		Color("b4dec6")
	)

	texto(
		Vector2(
			x + 51,
			y + 44
		),
		valor,
		21,
		Color("ffe7a2")
	)


# ==========================================
# NOVA TELA DE VITORIA
# ==========================================

func desenhar_vitoria() -> void:
	# A imagem preenche o fundo inteiro.
	# Nenhum numero fica fixo na imagem.

	if fundo_vitoria != null:
		draw_texture_rect(
			fundo_vitoria,
			Rect2(
				Vector2.ZERO,
				Vector2(
					largura,
					altura
				)
			),
			false
		)
	else:
		draw_rect(
			Rect2(
				0,
				0,
				largura,
				altura
			),
			Color("102a2c")
		)

	# Trabalhamos sobre uma base 1280 x 768.
	draw_set_transform(
		Vector2.ZERO,
		0.0,
		escala_final()
	)

	# Painel compacto.
	# Deixa o trofeu da imagem visivel abaixo.
	draw_rect(
		Rect2(
			330,
			213,
			620,
			266
		),
		Color(
			0.035,
			0.10,
			0.12,
			0.86
		)
	)

	draw_rect(
		Rect2(
			330,
			213,
			620,
			266
		),
		Color("cba96e"),
		false,
		2.5
	)

	texto_centrado(
		640,
		249,
		"O TEMPLO FOI CONQUISTADO!",
		25,
		Color("ffdc8a")
	)

	texto_centrado(
		640,
		274,
		"Os quatro misterios foram desvendados",
		15,
		Color("cfebd4")
	)

	# Tempo real da sessao atual.
	texto_centrado(
		640,
		297,
		"Tempo nesta sessao: "
		+ relogio(tempo_sessao),
		15,
		Color("e8d5a6")
	)

	# Cristais da ultima fase.
	cartao_vitoria(
		359,
		309,
		"CRISTAIS DA FASE FINAL",
		"%d/%d" % [
			jogo.cristais_pegos,
			jogo.fase.total_cristais()
		],
		ICONE_GEMA
	)

	# Cristais acumulados durante a aventura.
	cartao_vitoria(
		651,
		309,
		"CRISTAIS DA AVENTURA",
		str(
			jogo.cristais_aventura
		),
		ICONE_GEMA
	)

	# Vidas restantes.
	cartao_vitoria(
		359,
		369,
		"VIDAS RESTANTES",
		str(jogo.vidas),
		ICONE_VIDA
	)

	# XP acumulado.
	cartao_vitoria(
		651,
		369,
		"PONTUACAO FINAL",
		"%d XP" % jogo.pontos,
		ICONE_CHAVE
	)

	# Botao para voltar ao menu.
	var mouse: Vector2 = (
		get_viewport().get_mouse_position()
	)

	var passando: bool = (
		area_botao_final().has_point(
			mouse
		)
	)

	var botao := Rect2(
		470,
		433,
		340,
		42
	)

	if passando:
		draw_rect(
			botao,
			Color("4b7552")
		)
	else:
		draw_rect(
			botao,
			Color("29523f")
		)

	draw_rect(
		botao,
		Color("f4d18a"),
		false,
		2.0
	)

	texto_centrado(
		640,
		461,
		"VOLTAR AO MENU PRINCIPAL",
		18,
		Color("ffe7a4")
	)

	# Cristais roxos pulando discretamente.
	for i in range(8):
		var x: float = (
			340.0
			+ float(i) * 82.0
		)

		var y: float = (
			494.0
			- absf(
				sin(
					tempo_vitoria * 3.2
					+ float(i) * 0.9
				)
			) * 12.0
		)

		draw_texture_rect(
			ICONE_GEMA,
			Rect2(
				x,
				y,
				16,
				16
			),
			false,
			Color(
				1,
				1,
				1,
				0.75
			)
		)

	draw_set_transform(
		Vector2.ZERO,
		0.0,
		Vector2.ONE
	)


# ==========================================
# TELA DE DERROTA
# ==========================================

func desenhar_derrota() -> void:
	draw_rect(
		Rect2(
			0,
			0,
			largura,
			altura
		),
		Color(
			0.01,
			0.02,
			0.05,
			0.94
		)
	)

	draw_set_transform(
		Vector2.ZERO,
		0.0,
		escala_final()
	)

	draw_rect(
		Rect2(
			310,
			200,
			660,
			350
		),
		Color("172b29")
	)

	draw_rect(
		Rect2(
			310,
			200,
			660,
			350
		),
		Color("d7ad67"),
		false,
		4.0
	)

	texto_centrado(
		640,
		275,
		"FIM DE JOGO",
		36,
		Color("f4cf8c")
	)

	texto_centrado(
		640,
		324,
		"A aventura ainda nao terminou.",
		21,
		Color("c1d5c5")
	)

	texto_centrado(
		640,
		358,
		"Pressione R para voltar ao checkpoint",
		19,
		Color("c1d5c5")
	)

	draw_rect(
		Rect2(
			470,
			433,
			340,
			42
		),
		Color("29523f")
	)

	draw_rect(
		Rect2(
			470,
			433,
			340,
			42
		),
		Color("f4d18a"),
		false,
		2.0
	)

	texto_centrado(
		640,
		461,
		"VOLTAR AO MENU PRINCIPAL",
		18,
		Color("ffe7a4")
	)

	draw_set_transform(
		Vector2.ZERO,
		0.0,
		Vector2.ONE
	)


# ==========================================
# DESENHO DO HUD
# ==========================================

func _draw() -> void:
	if jogo == null or jogo.fase == null:
		return

	largura = get_viewport_rect().size.x
	altura = get_viewport_rect().size.y

	# Na vitoria ou derrota, nao desenha
	# as barras do jogo por tras da tela final.
	if jogo.encerrado:
		if jogo.vitoria:
			desenhar_vitoria()
		else:
			desenhar_derrota()

		return

	var fundo := Color("111322")
	var ouro := Color("e2b663")

	# Barra superior.
	draw_rect(
		Rect2(
			0,
			0,
			largura,
			70
		),
		fundo
	)

	draw_rect(
		Rect2(
			0,
			66,
			largura,
			4
		),
		ouro
	)

	texto(
		Vector2(28, 44),
		"AVENTURA DOS CRISTAIS",
		27,
		Color("ffdc80")
	)

	# Vidas.
	draw_texture_rect(
		ICONE_VIDA,
		Rect2(
			largura * 0.40,
			15,
			32,
			32
		),
		false
	)

	texto(
		Vector2(
			largura * 0.40 + 34,
			44
		),
		"VIDAS: %d" % jogo.vidas,
		20
	)

	# Cristais.
	draw_texture_rect(
		ICONE_GEMA,
		Rect2(
			largura * 0.56,
			15,
			32,
			32
		),
		false
	)

	texto(
		Vector2(
			largura * 0.56 + 34,
			44
		),
		"%d/%d" % [
			jogo.cristais_pegos,
			jogo.fase.total_cristais()
		],
		20
	)

	# Chaves.
	draw_texture_rect(
		ICONE_CHAVE,
		Rect2(
			largura * 0.70,
			15,
			32,
			32
		),
		false
	)

	texto(
		Vector2(
			largura * 0.70 + 34,
			44
		),
		"CHAVES: %d/%d" % [
			jogo.chaves_encontradas,
			jogo.fase.total_chaves()
		],
		19
	)

	# XP.
	texto(
		Vector2(
			largura * 0.84,
			44
		),
		"XP: %d" % jogo.pontos,
		20,
		Color("ffe287")
	)

	# Barra inferior.
	draw_rect(
		Rect2(
			0,
			altura - 70,
			largura,
			70
		),
		fundo
	)

	draw_rect(
		Rect2(
			0,
			altura - 70,
			largura,
			4
		),
		ouro
	)

	texto(
		Vector2(
			46,
			altura - 39
		),
		objetivo_atual(),
		19,
		Color("ffdf99")
	)

	texto(
		Vector2(
			46,
			altura - 14
		),
		"SETAS/WASD: mover | E: abrir | L: luz | R: checkpoint",
		14,
		Color("aebcd1")
	)

	desenhar_folhas()
	desenhar_popup()
