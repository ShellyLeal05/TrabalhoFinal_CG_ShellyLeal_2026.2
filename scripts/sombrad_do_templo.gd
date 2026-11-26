
extends Node2D

## AVENTURA DOS CRISTAIS - SOMBRAS DO TEMPLO
##
## Gera oclusores de luz a partir das paredes
## do mapa e ativa sombras nas fontes de luz.
##
## Fase 3: sombras da lanterna e das chamas.
## Fase 4: sombras na regiao escura do altar.
##
## Tecla O: liga/desliga as sombras para
## demonstracao de Computacao Grafica.

const TAMANHO_CELULA: float = 32.0
const TEMPO_VERIFICACAO: float = 0.6

var jogo = null
var fase_observada = null

var ultimo_hash: int = -1
var contador: float = 0.0
var sombras_ligadas: bool = true

var oclusores: Array[LightOccluder2D] = []


func _ready() -> void:
	jogo = get_parent().get_parent()


# ==========================================
# IDENTIFICACAO DAS PAREDES
# ==========================================

func eh_parede(p: Vector2i) -> bool:
	if jogo == null or jogo.fase == null:
		return false

	if not jogo.fase.dentro(p):
		return false

	return jogo.fase.tipo(p) == "#"


func parede_exposta(p: Vector2i) -> bool:
	if not eh_parede(p):
		return false

	# Somente paredes junto a corredores
	# precisam produzir oclusao visivel.

	var direcoes = [
		Vector2i.LEFT,
		Vector2i.RIGHT,
		Vector2i.UP,
		Vector2i.DOWN
	]

	for direcao in direcoes:
		var vizinho: Vector2i = p + direcao

		if (
			jogo.fase.dentro(vizinho)
			and not eh_parede(vizinho)
		):
			return true

	return false


func assinatura_do_mapa() -> int:
	if jogo == null or jogo.fase == null:
		return -1

	var texto: String = ""

	for y in range(jogo.fase.altura):
		for x in range(jogo.fase.largura):
			if eh_parede(Vector2i(x, y)):
				texto += "#"
			else:
				texto += "."

	return texto.hash()


# ==========================================
# CRIACAO DE OCLUSORES
# ==========================================

func apagar_oclusores() -> void:
	for oclusor in oclusores:
		if is_instance_valid(oclusor):
			oclusor.queue_free()

	oclusores.clear()


func criar_parede_oclusora(
	x_inicial: int,
	x_final: int,
	y: int
) -> void:
	# Une paredes vizinhas da mesma linha
	# em um unico retangulo. Isso reduz
	# a quantidade de objetos de sombra.

	var largura_parede: float = (
		float(x_final - x_inicial + 1)
		* TAMANHO_CELULA
	)

	var altura_parede: float = TAMANHO_CELULA

	var poligono := OccluderPolygon2D.new()

	poligono.polygon = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(largura_parede, 0.0),
		Vector2(largura_parede, altura_parede),
		Vector2(0.0, altura_parede)
	])

	poligono.closed = true

	poligono.cull_mode = (
		OccluderPolygon2D.CULL_DISABLED
	)

	var oclusor := LightOccluder2D.new()

	oclusor.name = "ParedeSombria"

	oclusor.position = Vector2(
		float(x_inicial) * TAMANHO_CELULA,
		float(y) * TAMANHO_CELULA
	)

	oclusor.occluder = poligono
	oclusor.occluder_light_mask = 1

	add_child(oclusor)
	oclusores.append(oclusor)


func reconstruir_sombras() -> void:
	apagar_oclusores()

	if jogo == null or jogo.fase == null:
		return

	var numero: int = jogo.fase.numero_fase

	# Nas fases 1 e 2, o comportamento
	# visual permanece inalterado.
	if numero != 3 and numero != 4:
		return

	for y in range(jogo.fase.altura):
		var x: int = 0

		while x < jogo.fase.largura:
			var p := Vector2i(x, y)

			if not parede_exposta(p):
				x += 1
				continue

			var inicio: int = x

			# Agrupa paredes expostas
			# consecutivas da mesma linha.
			while x < jogo.fase.largura:
				if not parede_exposta(
					Vector2i(x, y)
				):
					break

				x += 1

			var fim: int = x - 1

			criar_parede_oclusora(
				inicio,
				fim,
				y
			)


# ==========================================
# CONTROLE DAS FONTES DE LUZ
# ==========================================

func pode_projetar_sombras() -> bool:
	if jogo == null or jogo.fase == null:
		return false

	if not sombras_ligadas:
		return false

	if jogo.fase.numero_fase == 3:
		return true

	if jogo.fase.numero_fase == 4:
		# A ultima versao de cenario.gd
		# utiliza altar_desperto.
		# So ativa as sombras no setor final.

		if jogo.cenario == null:
			return false

		var estado: Variant = (
			jogo.cenario.get("altar_desperto")
		)

		if estado is bool:
			return estado

	return false


func atualizar_fontes_de_luz() -> void:
	if jogo == null or jogo.fase == null:
		return

	var ativar: bool = pode_projetar_sombras()

	# Lanterna da personagem.
	var lanterna: PointLight2D = (
		jogo.jogadora.lanterna
	)

	if is_instance_valid(lanterna):
		lanterna.shadow_enabled = ativar

	# Luzes das chamas criadas pelo cenario.
	var fontes: Variant = (
		jogo.cenario.get("luzes")
	)

	if fontes is Array:
		for fonte in fontes:
			if fonte is PointLight2D:
				fonte.shadow_enabled = ativar

	# As sombras podem ser desativadas
	# na demonstracao com a tecla O.
	for oclusor in oclusores:
		if is_instance_valid(oclusor):
			oclusor.visible = ativar


# ==========================================
# ATUALIZACAO DAS FASES
# ==========================================

func _process(delta: float) -> void:
	if jogo == null or jogo.fase == null:
		return

	# Reconstroi os oclusores quando
	# a fase ou o checkpoint muda.
	if fase_observada != jogo.fase:
		fase_observada = jogo.fase
		ultimo_hash = -1

	contador += delta

	if contador >= TEMPO_VERIFICACAO:
		contador = 0.0

		var novo_hash: int = (
			assinatura_do_mapa()
		)

		if novo_hash != ultimo_hash:
			ultimo_hash = novo_hash
			reconstruir_sombras()

	# Atualiza luzes mesmo quando o mapa
	# nao muda, pois o altar pode despertar.
	atualizar_fontes_de_luz()


# ==========================================
# DEMONSTRACAO DA TECNICA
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

	if tecla.keycode != KEY_O:
		return

	if jogo == null or jogo.fase == null:
		return

	if (
		jogo.fase.numero_fase != 3
		and jogo.fase.numero_fase != 4
	):
		return

	sombras_ligadas = not sombras_ligadas
	atualizar_fontes_de_luz()

	var mensagem: String = (
		"SOMBRAS 2D: LIGADAS"
		if sombras_ligadas
		else "SOMBRAS 2D: DESLIGADAS"
	)

	jogo.interface.mostrar_popup(
		mensagem,
		"aviso",
		2.0
	)

	get_viewport().set_input_as_handled()
