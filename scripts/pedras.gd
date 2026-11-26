
extends Node2D

## Sistema de pedras com gravidade por grade.

const T = 32

const IMAGENS = [
	preload("res://assets/objetos/pedra_0.png"),
	preload("res://assets/objetos/pedra_1.png"),
	preload("res://assets/objetos/pedra_2.png")
]

var fase
var jogo
var pedras: Array = []
var passo_tempo: float = 0.0


func configurar(dados, controlador) -> void:
	fase = dados
	jogo = controlador

	pedras.clear()
	passo_tempo = 0.0

	for i in range(fase.posicoes_pedras.size()):
		var c: Vector2i = fase.posicoes_pedras[i]

		pedras.append({
			"c": c,
			"visual": Vector2(c) * T,
			"caindo": false,
			"espera": 0.0,
			"imagem": i % 3
		})

	queue_redraw()


func pedra_em(p: Vector2i) -> Dictionary:
	for pedra in pedras:
		if pedra["c"] == p:
			return pedra

	return {}


func existe(p: Vector2i) -> bool:
	return not pedra_em(p).is_empty()


func empurrar(
	origem: Vector2i,
	sentido: Vector2i
) -> bool:
	if sentido.y != 0:
		return false

	var p: Dictionary = pedra_em(origem)

	if p.is_empty():
		return false

	var destino: Vector2i = origem + sentido

	if not jogo.livre_para_pedra(destino):
		return false

	# Empurrar pedra nao mata uma cobra.
	if jogo.cobras.em(destino):
		return false

	p["c"] = destino
	p["espera"] = 0.42
	p["caindo"] = false

	queue_redraw()
	return true


func _process(delta: float) -> void:
	if fase == null or jogo.encerrado:
		return

	# Movimento visual suavizado.
	for p in pedras:
		p["visual"] = Vector2(p["visual"]).lerp(
			Vector2(p["c"]) * T,
			minf(1.0, delta * 12.0)
		)

	passo_tempo += delta

	if passo_tempo >= 0.24:
		passo_tempo = 0.0
		atualizar_gravidade()

	queue_redraw()


func atualizar_gravidade() -> void:
	# Atualiza as pedras de baixo para cima.
	var ordem: Array = pedras.duplicate()

	ordem.sort_custom(
		func(a, b): return a["c"].y > b["c"].y
	)

	for p in ordem:
		if float(p["espera"]) > 0.0:
			p["espera"] = maxf(
				0.0,
				float(p["espera"]) - 0.24
			)
			continue

		var abaixo: Vector2i = p["c"] + Vector2i.DOWN
		var apoio: String = fase.tipo(abaixo)

		# Superficies que sustentam a pedra.
		var tem_apoio: bool = (
			apoio == "#"
			or apoio == "V"
			or existe(abaixo)
			or jogo.tem_bau_fechado(abaixo)
			or fase.portao_fechado(abaixo)
		)

		if tem_apoio:
			if bool(p["caindo"]):
				jogo.tocar_som("Pedra")

			p["caindo"] = false
			continue

		# A personagem sustenta uma pedra parada.
		if abaixo == jogo.jogadora.celula:
			if bool(p["caindo"]):
				jogo.tocar_som("Pedra")

				jogo.receber_dano(
					"Uma pedra caiu sobre voce!"
				)

			p["caindo"] = false
			continue

		# Somente uma pedra CAINDO esmaga a cobra.
		if jogo.cobras.em(abaixo):
			jogo.cobras.aplastar(abaixo)
			jogo.tocar_som("Pedra")

		# Gravidade: desce uma celula.
		p["c"] = abaixo
		p["caindo"] = true


func _draw() -> void:
	for p in pedras:
		draw_texture(
			IMAGENS[int(p["imagem"])],
			Vector2(p["visual"])
		)
