
extends Node2D

## Placas de pedra e grades para as Fases 2, 3 e 4.
## Continua anexado ao no Mundo/MecanismosFase2 que ja existe.

const T: float = 32.0

var jogo
var fase_carregada = null
var mecanismos: Array[Dictionary] = []
var tempo: float = 0.0


func _ready() -> void:
	jogo = get_parent().get_parent()
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func coordenada(par: Array) -> Vector2i:
	return Vector2i(int(par[0]), int(par[1]))


func mapa_compativel() -> bool:
	if jogo == null or jogo.fase == null:
		return false

	var dados = jogo.fase
	if dados.grade.size() != dados.altura:
		return false

	for linha in dados.grade:
		if not (linha is Array):
			return false
		if linha.size() != dados.largura:
			return false

	return true


func preparar() -> void:
	mecanismos.clear()
	queue_redraw()

	if not mapa_compativel():
		push_warning("Grade do checkpoint diferente das dimensoes da fase.")
		return

	var caminho: String = "res://dados/fase%02d.json" % jogo.fase_atual
	if not FileAccess.file_exists(caminho):
		return

	var lido: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(caminho)
	)
	if not (lido is Dictionary):
		push_warning("Nao foi possivel ler os mecanismos de " + caminho)
		return

	var dados: Dictionary = lido
	var posicoes: Dictionary = {}
	for placa in dados.get("placas", []):
		posicoes[String(placa["id"])] = coordenada(placa["pos"])

	for entrada in dados.get("grades", []):
		var id: String = String(entrada["id"])
		if not posicoes.has(id):
			push_warning("Placa nao encontrada: " + id)
			continue

		var p: Vector2i = posicoes[id]
		var g: Vector2i = coordenada(entrada["pos"])
		if not jogo.fase.dentro(p) or not jogo.fase.dentro(g):
			push_warning("Mecanismo fora do mapa: " + id)
			continue

		# A pedra permanece no nicho mesmo depois do checkpoint.
		var aberta: bool = jogo.pedras.existe(p)
		mecanismos.append({
			"id": id,
			"placa": p,
			"grade": g,
			"aberta": aberta,
			"avisou": false,
			"efeito": 0.0
		})

		jogo.fase.grade[g.y][g.x] = "." if aberta else "#"

	jogo.cenario.queue_redraw()
	queue_redraw()


func _process(delta: float) -> void:
	if jogo == null or jogo.fase == null:
		return

	if fase_carregada != jogo.fase:
		fase_carregada = jogo.fase
		preparar()

	if jogo.encerrado or jogo.trocando_fase or not mapa_compativel():
		return

	tempo += delta

	for m in mecanismos:
		m["efeito"] = maxf(0.0, float(m["efeito"]) - delta)
		if bool(m["aberta"]):
			continue

		var placa: Vector2i = m["placa"]
		var grade: Vector2i = m["grade"]
		var distancia: int = (
			abs(jogo.jogadora.celula.x - placa.x)
			+ abs(jogo.jogadora.celula.y - placa.y)
		)

		if distancia <= 5 and not bool(m["avisou"]):
			m["avisou"] = true
			jogo.interface.mostrar_popup(
				"MECANISMO %s: derrube a pedra sobre a placa!" % m["id"],
				"aviso", 2.3
			)

		# O peso da pedra, nao a personagem, ativa a grade.
		if not jogo.pedras.existe(placa):
			continue

		m["aberta"] = true
		m["efeito"] = 2.0
		jogo.fase.grade[grade.y][grade.x] = "."
		jogo.cenario.queue_redraw()
		jogo.tocar_som("Pedra")
		jogo.tocar_som("Portao")
		jogo.interface.mostrar_popup(
			"PLACA %s ATIVADA! PASSAGEM ABERTA!" % m["id"],
			"portao", 2.7
		)

		# Checkpoint no local seguro da personagem.
		jogo.registrar_checkpoint(jogo.jogadora.celula)

	queue_redraw()


func _draw() -> void:
	for m in mecanismos:
		var p: Vector2 = Vector2(m["placa"]) * T
		var g: Vector2 = Vector2(m["grade"]) * T
		var aberta: bool = bool(m["aberta"])
		var brilho: Color = Color("72efb4") if aberta else Color("f3b153")

		# Placa no chao de um nicho lateral.
		draw_rect(Rect2(p + Vector2(2, 24), Vector2(28, 7)), Color("29413c"))
		draw_rect(Rect2(p + Vector2(4, 25), Vector2(24, 5)), brilho)
		for x in [6.0, 26.0]:
			draw_circle(p + Vector2(x, 20), 2.5, brilho)

		if not aberta:
			# Grade fechada: barras verticais, sem atalhos.
			draw_rect(Rect2(g + Vector2(1, 1), Vector2(30, 30)), Color("172a30"))
			for x in [5.0, 12.0, 19.0, 26.0]:
				draw_rect(Rect2(g + Vector2(x, 2), Vector2(3, 28)), Color("7bcfdf"))
			draw_rect(Rect2(g + Vector2(1, 1), Vector2(30, 30)), Color("d1d3b0"), false, 2.0)
		else:
			# Apenas a moldura permanece quando a grade abre.
			draw_rect(Rect2(g + Vector2(1, 1), Vector2(30, 30)), Color("6fcbad"), false, 2.0)
			if float(m["efeito"]) > 0.0:
				draw_rect(
					Rect2(g + Vector2(3, 3), Vector2(26, 26)),
					Color(0.2, 1.0, 0.7, 0.18 * float(m["efeito"]))
				)
