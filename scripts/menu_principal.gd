
extends Control

## AVENTURA DOS CRISTAIS - O TEMPLO PERDIDO
## Menu com Novo Jogo e Continuar Partida.
## Godot 4 - GDScript

const CENA_JOGO: String = "res://cenas/jogo.tscn"

# Mesmo arquivo usado pelo sistema de checkpoints.
const ARQUIVO_SAVE: String = (
	"user://aventura_cristais_checkpoint.dat"
)

const FUNDO_MENU = preload(
	"res://assets/interface/menu_principal_roxo.png"
)

const CRISTAL = preload(
	"res://assets/objetos/cristal_0.png"
)

const CHAVE = preload(
	"res://assets/objetos/chave.png"
)

const BAU = preload(
	"res://assets/objetos/bau_fechado.png"
)

const CORACAO = preload(
	"res://assets/objetos/coracao.png"
)

const FOLHA = preload(
	"res://assets/tiles/folha_0.png"
)

const OURO = Color("#e9bf78")
const ROXO = Color("#cda3ff")
const VERDE = Color("#a9d6aa")
const TEXTO = Color("#f1ead7")
const CINZA = Color("#b1c1b6")

var tela: String = "menu"
var painel_atual: ColorRect = null

var botao_destacado: int = -1
var tempo: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_ARROW

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	resized.connect(queue_redraw)

	mostrar_menu()


func _process(delta: float) -> void:
	tempo += delta

	if tela == "menu" and botao_destacado >= 0:
		queue_redraw()


# ==========================================
# CAPA PRINCIPAL COM CRISTAIS ROXOS
# ==========================================

func escala_imagem() -> float:
	var tamanho: Vector2 = FUNDO_MENU.get_size()

	return maxf(
		size.x / tamanho.x,
		size.y / tamanho.y
	)


func origem_imagem() -> Vector2:
	var tamanho: Vector2 = (
		FUNDO_MENU.get_size() * escala_imagem()
	)

	return (size - tamanho) * 0.5


func area_botao(indice: int) -> Rect2:
	# Coordenadas da capa original.

	match indice:
		0:
			return Rect2(450, 574, 635, 97)

		1:
			return Rect2(475, 689, 590, 85)

		2:
			return Rect2(475, 793, 590, 87)

	return Rect2()


func botao_na_posicao(posicao: Vector2) -> int:
	var escala: float = escala_imagem()
	var origem: Vector2 = origem_imagem()

	var ponto: Vector2 = (
		(posicao - origem) / escala
	)

	for i in range(3):
		if area_botao(i).has_point(ponto):
			return i

	return -1


func _draw() -> void:
	var escala: float = escala_imagem()
	var origem: Vector2 = origem_imagem()

	# Mantem a imagem que ja esta funcionando.
	draw_texture_rect(
		FUNDO_MENU,
		Rect2(
			origem,
			FUNDO_MENU.get_size() * escala
		),
		false
	)

	if tela != "menu" or botao_destacado < 0:
		return

	var area: Rect2 = area_botao(
		botao_destacado
	)

	var retangulo := Rect2(
		origem + area.position * escala,
		area.size * escala
	)

	var brilho: float = (
		0.60 + sin(tempo * 5.0) * 0.15
	)

	draw_rect(
		retangulo.grow(2.0 * escala),
		Color(1.0, 0.82, 0.43, brilho),
		false,
		maxf(1.0, 2.0 * escala)
	)


func _gui_input(event: InputEvent) -> void:
	if tela != "menu":
		return

	if event is InputEventMouseMotion:
		var movimento := event as InputEventMouseMotion

		var novo: int = botao_na_posicao(
			movimento.position
		)

		if novo != botao_destacado:
			botao_destacado = novo
			queue_redraw()

		if novo >= 0:
			mouse_default_cursor_shape = (
				Control.CURSOR_POINTING_HAND
			)
		else:
			mouse_default_cursor_shape = (
				Control.CURSOR_ARROW
			)

	elif event is InputEventMouseButton:
		var clique := event as InputEventMouseButton

		if not clique.pressed:
			return

		if clique.button_index != MOUSE_BUTTON_LEFT:
			return

		var indice: int = botao_na_posicao(
			clique.position
		)

		if indice < 0:
			return

		accept_event()

		match indice:
			0:
				mostrar_escolha_partida()

			1:
				mostrar_capitulos()

			2:
				sair_do_jogo()


# ==========================================
# LEITURA DO CHECKPOINT
# ==========================================

func obter_salvamento() -> Dictionary:
	if not FileAccess.file_exists(ARQUIVO_SAVE):
		return {}

	var arquivo: FileAccess = FileAccess.open(
		ARQUIVO_SAVE,
		FileAccess.READ
	)

	if arquivo == null:
		return {}

	if arquivo.get_length() == 0:
		arquivo.close()
		return {}

	# O jogo salva com store_var().
	# O menu le com get_var().
	var conteudo: Variant = arquivo.get_var()
	arquivo.close()

	if not (conteudo is Dictionary):
		return {}

	var dados: Dictionary = conteudo

	if int(dados.get("versao", 0)) != 1:
		return {}

	# Confere os campos usados pelo jogo.gd.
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
			return {}

	var numero: int = int(dados["fase"])

	if numero < 1 or numero > 4:
		return {}

	# Nao oferece continuar se o mapa salvo
	# nao existe mais no projeto.
	var caminho: String = (
		"res://dados/fase%02d.json" % numero
	)

	if not FileAccess.file_exists(caminho):
		return {}

	return dados


func existe_partida_salva() -> bool:
	return not obter_salvamento().is_empty()


# ==========================================
# ELEMENTOS VISUAIS
# ==========================================

func estilo_pedra(
	fundo: Color,
	borda: Color = OURO,
	espessura: int = 2,
	raio: int = 9
) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()

	estilo.bg_color = fundo
	estilo.border_color = borda

	estilo.set_border_width_all(espessura)
	estilo.set_corner_radius_all(raio)

	estilo.shadow_color = Color(0, 0, 0, 0.48)
	estilo.shadow_size = 5

	return estilo


func criar_texto(
	mensagem: String,
	tamanho: int,
	cor: Color
) -> Label:
	var rotulo := Label.new()

	rotulo.text = mensagem
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	rotulo.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	rotulo.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	rotulo.add_theme_font_size_override(
		"font_size",
		tamanho
	)

	rotulo.add_theme_color_override(
		"font_color",
		cor
	)

	rotulo.add_theme_color_override(
		"font_shadow_color",
		Color(0, 0, 0, 0.65)
	)

	rotulo.add_theme_constant_override(
		"shadow_offset_x",
		1
	)

	rotulo.add_theme_constant_override(
		"shadow_offset_y",
		2
	)

	return rotulo


func criar_icone(
	textura: Texture2D,
	tamanho: float = 40.0
) -> TextureRect:
	var icone := TextureRect.new()

	icone.texture = textura
	icone.custom_minimum_size = Vector2(
		tamanho,
		tamanho
	)

	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

	icone.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)

	icone.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	icone.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	return icone


func criar_divisor() -> ColorRect:
	var divisor := ColorRect.new()

	divisor.color = Color("#896e4c")
	divisor.custom_minimum_size = Vector2(0, 2)

	return divisor


func criar_botao(
	mensagem: String,
	acao: Callable,
	principal: bool = false,
	habilitado: bool = true
) -> Button:
	var botao := Button.new()

	botao.text = mensagem
	botao.custom_minimum_size = Vector2(0, 54)

	botao.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	botao.add_theme_font_size_override(
		"font_size",
		17
	)

	botao.add_theme_color_override(
		"font_color",
		Color("#fff0ca")
	)

	botao.add_theme_color_override(
		"font_hover_color",
		Color.WHITE
	)

	botao.add_theme_color_override(
		"font_disabled_color",
		Color("#8f9f98")
	)

	var normal: Color = (
		Color("#38533d")
		if principal
		else Color("#263c3a")
	)

	botao.add_theme_stylebox_override(
		"normal",
		estilo_pedra(normal, OURO, 3)
	)

	botao.add_theme_stylebox_override(
		"hover",
		estilo_pedra(
			Color("#527750"),
			Color("#ffe2a0"),
			3
		)
	)

	botao.add_theme_stylebox_override(
		"pressed",
		estilo_pedra(
			Color("#192c26"),
			ROXO,
			3
		)
	)

	botao.add_theme_stylebox_override(
		"disabled",
		estilo_pedra(
			Color("#27312e"),
			Color("#69746c"),
			2
		)
	)

	botao.add_theme_stylebox_override(
		"focus",
		StyleBoxEmpty.new()
	)

	botao.disabled = not habilitado

	if habilitado:
		botao.pressed.connect(acao)

	return botao


# ==========================================
# PAINEL DE PEDRA ANIMADO
# ==========================================

func criar_painel(
	titulo: String,
	subtitulo: String,
	largura_painel: float = 750.0,
	altura_painel: float = 520.0
) -> VBoxContainer:
	if is_instance_valid(painel_atual):
		remove_child(painel_atual)
		painel_atual.queue_free()
		painel_atual = null

	var cobertura := ColorRect.new()

	cobertura.color = Color(
		0.01, 0.025, 0.025, 0.76
	)

	cobertura.mouse_filter = (
		Control.MOUSE_FILTER_STOP
	)

	add_child(cobertura)

	cobertura.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	painel_atual = cobertura

	var centro := CenterContainer.new()

	cobertura.add_child(centro)

	centro.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var moldura := PanelContainer.new()

	moldura.custom_minimum_size = Vector2(
		largura_painel,
		altura_painel
	)

	moldura.add_theme_stylebox_override(
		"panel",
		estilo_pedra(
			Color("#172c29"),
			Color("#d0a263"),
			4,
			14
		)
	)

	centro.add_child(moldura)

	var margem := MarginContainer.new()

	margem.add_theme_constant_override(
		"margin_left",
		28
	)

	margem.add_theme_constant_override(
		"margin_right",
		28
	)

	margem.add_theme_constant_override(
		"margin_top",
		22
	)

	margem.add_theme_constant_override(
		"margin_bottom",
		22
	)

	moldura.add_child(margem)

	var coluna := VBoxContainer.new()

	coluna.add_theme_constant_override(
		"separation",
		13
	)

	coluna.alignment = (
		BoxContainer.ALIGNMENT_CENTER
	)

	margem.add_child(coluna)

	var ornamento := HBoxContainer.new()

	ornamento.alignment = (
		BoxContainer.ALIGNMENT_CENTER
	)

	ornamento.add_theme_constant_override(
		"separation",
		12
	)

	ornamento.add_child(
		criar_icone(FOLHA, 35)
	)

	var cristal_central := criar_icone(
		CRISTAL,
		43
	)

	ornamento.add_child(cristal_central)

	ornamento.add_child(
		criar_icone(FOLHA, 35)
	)

	coluna.add_child(ornamento)

	coluna.add_child(
		criar_texto(titulo, 29, OURO)
	)

	coluna.add_child(
		criar_texto(subtitulo, 16, VERDE)
	)

	coluna.add_child(criar_divisor())

	# Animacao de entrada.
	moldura.pivot_offset = Vector2(
		largura_painel / 2.0,
		altura_painel / 2.0
	)

	moldura.scale = Vector2(0.94, 0.94)
	moldura.modulate.a = 0.0

	var animacao := create_tween()
	animacao.set_parallel(true)

	animacao.tween_property(
		moldura,
		"scale",
		Vector2.ONE,
		0.28
	).set_trans(
		Tween.TRANS_BACK
	).set_ease(
		Tween.EASE_OUT
	)

	animacao.tween_property(
		moldura,
		"modulate:a",
		1.0,
		0.22
	)

	# Cristal pulsante.
	var brilho := create_tween()
	brilho.bind_node(cristal_central)
	brilho.set_loops()

	brilho.tween_property(
		cristal_central,
		"modulate:a",
		0.65,
		0.85
	)

	brilho.tween_property(
		cristal_central,
		"modulate:a",
		1.0,
		0.85
	)

	return coluna


# ==========================================
# MENU PRINCIPAL
# ==========================================

func mostrar_menu() -> void:
	tela = "menu"
	botao_destacado = -1

	mouse_default_cursor_shape = (
		Control.CURSOR_ARROW
	)

	if is_instance_valid(painel_atual):
		remove_child(painel_atual)
		painel_atual.queue_free()
		painel_atual = null

	queue_redraw()


# ==========================================
# NOVO JOGO OU CONTINUAR
# ==========================================

func mostrar_escolha_partida() -> void:
	tela = "escolha"

	var coluna := criar_painel(
		"SUA AVENTURA",
		"Como deseja explorar o Templo Perdido?",
		710,
		485
	)

	var dados: Dictionary = obter_salvamento()

	if not dados.is_empty():
		var numero: int = int(dados["fase"])
		var vidas_salvas: int = int(dados["vidas"])
		var xp_salvo: int = int(dados["pontos"])

		coluna.add_child(
			criar_texto(
				"CHECKPOINT ENCONTRADO",
				17,
				ROXO
			)
		)

		coluna.add_child(
			criar_texto(
				"Fase %d  |  Vidas: %d  |  XP: %d" % [
					numero,
					vidas_salvas,
					xp_salvo
				],
				16,
				TEXTO
			)
		)

		coluna.add_child(
			criar_botao(
				"CONTINUAR PARTIDA",
				Callable(self, "continuar_partida"),
				true
			)
		)

	else:
		coluna.add_child(
			criar_texto(
				"Nenhum checkpoint salvo encontrado.",
				17,
				CINZA
			)
		)

		coluna.add_child(
			criar_botao(
				"CONTINUAR PARTIDA",
				Callable(),
				true,
				false
			)
		)

	coluna.add_child(
		criar_botao(
			"NOVO JOGO",
			Callable(self, "mostrar_introducao")
		)
	)

	coluna.add_child(
		criar_botao(
			"VOLTAR AO MENU",
			Callable(self, "mostrar_menu")
		)
	)


# ==========================================
# PROLOGO DO NOVO JOGO
# ==========================================

func mostrar_introducao() -> void:
	tela = "introducao"

	var coluna := criar_painel(
		"PROLOGO",
		"O TEMPLO PERDIDO",
		750,
		565
	)

	coluna.add_child(
		criar_texto(
			"A LENDA DOS CRISTAIS",
			20,
			OURO
		)
	)

	coluna.add_child(
		criar_texto(
			"Quatro regioes esquecidas repousam "
			+ "sob as ruinas de um antigo templo.",
			18,
			TEXTO
		)
	)

	coluna.add_child(
		criar_divisor()
	)

	coluna.add_child(
		criar_texto(
			"OS GUARDIOES DO TEMPLO",
			20,
			ROXO
		)
	)

	coluna.add_child(
		criar_texto(
			"Serpentes, pedras e magias ancestrais "
			+ "protegem passagens secretas.\n"
			+ "Encontre as chaves e descubra os cristais.",
			18,
			TEXTO
		)
	)

	if existe_partida_salva():
		coluna.add_child(
			criar_texto(
				"ATENCAO: iniciar uma nova aventura "
				+ "substituira o checkpoint anterior.",
				15,
				Color("#ffd38a")
			)
		)

	coluna.add_child(
		criar_botao(
			"COMECAR DO ZERO - FASE 1",
			Callable(self, "iniciar_novo_jogo"),
			true
		)
	)

	coluna.add_child(
		criar_botao(
			"VOLTAR",
			Callable(self, "mostrar_escolha_partida")
		)
	)


# ==========================================
# CARTOES DOS QUATRO CAPITULOS
# ==========================================

func criar_cartao_fase(
	numero: int,
	nome: String,
	conceito: String,
	textura: Texture2D,
	cor: Color
) -> PanelContainer:
	var caminho: String = (
		"res://dados/fase%02d.json" % numero
	)

	var jogavel: bool = FileAccess.file_exists(
		caminho
	)

	var cartao := PanelContainer.new()

	cartao.custom_minimum_size = Vector2(
		320, 125
	)

	cartao.add_theme_stylebox_override(
		"panel",
		estilo_pedra(
			Color("#263b38"),
			cor,
			2
		)
	)

	var margem := MarginContainer.new()

	margem.add_theme_constant_override(
		"margin_left",
		12
	)
	margem.add_theme_constant_override(
		"margin_right",
		12
	)
	margem.add_theme_constant_override(
		"margin_top",
		10
	)
	margem.add_theme_constant_override(
		"margin_bottom",
		10
	)

	cartao.add_child(margem)

	var linha := HBoxContainer.new()

	linha.add_theme_constant_override(
		"separation",
		10
	)

	margem.add_child(linha)

	linha.add_child(
		criar_icone(textura, 46)
	)

	var textos := VBoxContainer.new()

	textos.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	textos.add_theme_constant_override(
		"separation",
		5
	)

	linha.add_child(textos)

	var titulo := criar_texto(
		"CAPITULO %d - %s" % [numero, nome],
		15,
		cor
	)

	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	textos.add_child(titulo)

	var conceito_label := criar_texto(
		conceito,
		13,
		TEXTO
	)

	conceito_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	textos.add_child(conceito_label)

	var estado := criar_texto(
		"MAPA DISPONIVEL"
		if jogavel
		else "EM CONSTRUCAO",
		12,
		VERDE if jogavel else CINZA
	)

	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	textos.add_child(estado)

	return cartao


func mostrar_capitulos() -> void:
	tela = "capitulos"

	var coluna := criar_painel(
		"OS QUATRO CAPITULOS",
		"Uma tecnica de Computacao Grafica em cada fase",
		785,
		590
	)

	var grade := GridContainer.new()

	grade.columns = 2

	grade.add_theme_constant_override(
		"h_separation",
		12
	)

	grade.add_theme_constant_override(
		"v_separation",
		12
	)

	coluna.add_child(grade)

	grade.add_child(
		criar_cartao_fase(
			1,
			"TEMPLO DOS ENIGMAS",
			"Coordenadas 2D e transformacoes",
			CHAVE,
			Color("#eac17e")
		)
	)

	grade.add_child(
		criar_cartao_fase(
			2,
			"GALERIA DAS SERPENTES",
			"Curvas de Bezier e animacao",
			CRISTAL,
			Color("#c69eea")
		)
	)

	grade.add_child(
		criar_cartao_fase(
			3,
			"CAVERNA DAS CHAMAS",
			"Iluminacao e sombreamento",
			BAU,
			Color("#e39d6b")
		)
	)

	grade.add_child(
		criar_cartao_fase(
			4,
			"SANTUARIO DOS CRISTAIS",
			"Camera e regiao visivel",
			CORACAO,
			Color("#98d3cf")
		)
	)

	coluna.add_child(
		criar_texto(
			"Os capitulos sao acessados "
			+ "pela progressao da aventura.",
			15,
			VERDE
		)
	)

	coluna.add_child(
		criar_botao(
			"VOLTAR AO MENU",
			Callable(self, "mostrar_menu")
		)
	)


# ==========================================
# CONTINUAR PARTIDA
# ==========================================

func continuar_partida() -> void:
	if not existe_partida_salva():
		mostrar_escolha_partida()
		return

	# Nao apaga nem modifica o checkpoint.
	# O jogo.gd carrega o save no _ready().
	abrir_cena_jogo()


# ==========================================
# NOVO JOGO
# ==========================================

func iniciar_novo_jogo() -> void:
	# Confere se a cena de jogo esta disponivel.
	if not ResourceLoader.exists(CENA_JOGO):
		mostrar_erro(
			"A cena do jogo nao foi encontrada."
		)
		return

	# Novo jogo apaga somente o checkpoint atual.
	# Nao apaga mapas, scripts ou recursos.
	if FileAccess.file_exists(ARQUIVO_SAVE):
		var caminho_absoluto: String = (
			ProjectSettings.globalize_path(
				ARQUIVO_SAVE
			)
		)

		var erro: Error = (
			DirAccess.remove_absolute(
				caminho_absoluto
			)
		)

		if erro != OK:
			mostrar_erro(
				"Nao foi possivel substituir "
				+ "o salvamento anterior."
			)
			return

	# Como nao existe mais o checkpoint,
	# jogo.gd inicia normalmente na Fase 1
	# com 3 vidas e 0 XP.
	abrir_cena_jogo()


func abrir_cena_jogo() -> void:
	var erro: Error = (
		get_tree().change_scene_to_file(
			CENA_JOGO
		)
	)

	if erro != OK:
		mostrar_erro(
			"Nao foi possivel abrir a cena de jogo."
		)


func mostrar_erro(mensagem: String) -> void:
	tela = "erro"

	var coluna := criar_painel(
		"AVISO DO TEMPLO",
		"Ocorreu um problema ao iniciar a aventura.",
		670,
		390
	)

	coluna.add_child(
		criar_texto(
			mensagem,
			18,
			TEXTO
		)
	)

	coluna.add_child(
		criar_botao(
			"VOLTAR AO MENU",
			Callable(self, "mostrar_menu")
		)
	)


# ==========================================
# SAIR E TECLA ESC
# ==========================================

func sair_do_jogo() -> void:
	get_tree().quit()


func _unhandled_key_input(
	event: InputEvent
) -> void:
	if not (event is InputEventKey):
		return

	var tecla: InputEventKey = event as InputEventKey

	if not tecla.pressed or tecla.echo:
		return

	if tecla.keycode == KEY_ESCAPE:
		if tela != "menu":
			mostrar_menu()
