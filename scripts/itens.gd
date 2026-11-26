
extends Node2D

## Elementos visuais do Aventura dos Cristais.
## Cristais, baus, portoes e passagem EXIT.

const T = 32

const CRISTAL = [
	preload("res://assets/objetos/cristal_0.png"),
	preload("res://assets/objetos/cristal_1.png")
]

const BAU_FECHADO = preload(
	"res://assets/objetos/bau_fechado.png"
)

const BAU_ABERTO = preload(
	"res://assets/objetos/bau_aberto.png"
)

const PORTAO = preload(
	"res://assets/objetos/portao_fechado.png"
)

const PORTAO_ABERTO = preload(
	"res://assets/objetos/portao_aberto.png"
)

const ENTRADA = preload(
	"res://assets/objetos/entrada.png"
)

var fase
var tempo: float = 0.0
var placa_exit: Label


func configurar(dados) -> void:
	fase = dados
	tempo = 0.0

	# Cria a placa EXIT acima da passagem.
	if is_instance_valid(placa_exit):
		placa_exit.queue_free()

	placa_exit = Label.new()
	placa_exit.text = "EXIT"

	placa_exit.position = (
		Vector2(fase.saida) * T
		+ Vector2(1, -15)
	)

	placa_exit.add_theme_font_size_override(
		"font_size",
		12
	)

	placa_exit.add_theme_color_override(
		"font_color",
		Color("ffdc80")
	)

	placa_exit.add_theme_color_override(
		"font_shadow_color",
		Color.BLACK
	)

	placa_exit.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(placa_exit)
	queue_redraw()


func _process(delta: float) -> void:
	if fase == null:
		return

	tempo += delta
	queue_redraw()


func desenhar_exit() -> void:
	var p: Vector2 = Vector2(fase.saida) * T

	# Moldura externa de pedra antiga.
	draw_rect(
		Rect2(p, Vector2(32, 32)),
		Color("796342")
	)

	# Interior escuro da passagem.
	draw_rect(
		Rect2(
			p + Vector2(5, 4),
			Vector2(22, 28)
		),
		Color("060b12")
	)

	# Contorno interno dourado.
	draw_rect(
		Rect2(
			p + Vector2(4, 3),
			Vector2(24, 29)
		),
		Color("c6a165"),
		false,
		2.0
	)

	# Animacao de brilho no interior do portal.
	var brilho: float = (
		0.16 + 0.14 * (sin(tempo * 3.0) + 1.0)
	)

	draw_rect(
		Rect2(
			p + Vector2(8, 8),
			Vector2(16, 23)
		),
		Color(0.12, 0.45, 0.38, brilho)
	)

	# Detalhes de pedra nos cantos.
	draw_rect(
		Rect2(
			p + Vector2(0, 0),
			Vector2(6, 6)
		),
		Color("b8a075")
	)

	draw_rect(
		Rect2(
			p + Vector2(26, 0),
			Vector2(6, 6)
		),
		Color("b8a075")
	)

	# Musgo na parte superior.
	draw_line(
		p + Vector2(3, 2),
		p + Vector2(13, 2),
		Color("4f8b48"),
		2.0
	)

	draw_line(
		p + Vector2(20, 2),
		p + Vector2(29, 2),
		Color("4f8b48"),
		2.0
	)


func _draw() -> void:
	if fase == null:
		return

	# Entrada da fase.
	draw_texture(
		ENTRADA,
		Vector2(fase.entrada) * T
	)

	# Passagem EXIT animada.
	desenhar_exit()

	# Portoes trancados e destrancados.
	for p in fase.portoes:
		var aberta: bool = bool(
			fase.portoes[p]["aberto"]
		)

		draw_texture(
			PORTAO_ABERTO if aberta else PORTAO,
			Vector2(p) * T
		)

	# Cristais.
	for p in fase.cristais.keys():
		if not bool(fase.cristais[p]):
			continue

		# Nao revela cristais escondidos.
		if fase.tipo(p) == "V":
			continue

		var salta: float = (
			sin(
				tempo * 3.5
				+ p.x * 0.8
				+ p.y * 0.5
			) * 1.6
		)

		var quadro: int = (
			int(tempo * 3.0 + p.x) % 2
		)

		draw_texture(
			CRISTAL[quadro],
			Vector2(p) * T + Vector2(0, salta)
		)

	# Baus.
	for p in fase.baus.keys():
		if not fase.bau_visivel(p):
			continue

		var aberta: bool = bool(
			fase.baus[p]["aberto"]
		)

		draw_texture(
			BAU_ABERTO if aberta else BAU_FECHADO,
			Vector2(p) * T
		)
