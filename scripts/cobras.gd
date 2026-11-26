
extends Node2D

## AVENTURA DOS CRISTAIS
## SERPENTES COM ALGORITMO DE BRESENHAM
##
## Fases 1 e 2: patrulhas normais.
## Fase 3: tres serpentes reagem a lanterna.
## Fase 4: guardias do setor final reagem a luz.
##
## V: mostra os calculos de linha de visao.
##
## O algoritmo de Bresenham percorre as celulas
## de uma linha usando coordenadas inteiras.
## Paredes, folhagens, pedras e portoes
## podem interromper a visao.

const T: int = 32

const ALCANCE_LUZ: float = 5.5
const MEMORIA_LUZ: float = 1.1
const TEMPO_ALERTA: float = 0.45
const DISTANCIA_DA_BASE: int = 9

const DIRECOES = [
	Vector2i.UP,
	Vector2i.DOWN,
	Vector2i.LEFT,
	Vector2i.RIGHT
]

const SPRITES = [
	preload("res://assets/objetos/cobra_0.png"),
	preload("res://assets/objetos/cobra_1.png")
]

var fase = null
var jogo = null

var cobras: Array = []
var tempo: float = 0.0
var mostrou_aviso_luz: bool = false

# Visualizacao didatica para a apresentacao.
var mostrar_bresenham: bool = false


# ==========================================
# CONFIGURACAO DAS SERPENTES
# ==========================================

func configurar(dados, controlador) -> void:
	fase = dados
	jogo = controlador

	cobras.clear()
	tempo = 0.0
	mostrou_aviso_luz = false

	for i in range(fase.dados_cobras.size()):
		var dados_cobra: Dictionary = (
			fase.dados_cobras[i]
		)

		var rota: Array = []

		for p in dados_cobra["rota"]:
			rota.append(fase.pos(p))

		if rota.is_empty():
			continue

		var sensivel: bool = (
			(
				fase.numero_fase == 3
				and (i == 0 or i == 2 or i == 4)
			)
			or (
				fase.numero_fase == 4
				and i >= 4
			)
		)

		cobras.append({
			"rota": rota,
			"indice": 0,
			"direcao": 1,
			"ativa": true,
			"tempo": 0.0,
			"ritmo": float(
				dados_cobra["velocidade"]
			),
			"c": rota[0],
			"visual": Vector2(rota[0]) * T,
			"circular": i > 0,
			"sensivel_luz": sensivel,
			"memoria_luz": 0.0,
			"reacao_luz": 0.0,
			"alvo_luz": rota[0],
			"alerta": false
		})

	queue_redraw()


# ==========================================
# COLISOES
# ==========================================

func em(p: Vector2i) -> bool:
	for cobra in cobras:
		if (
			bool(cobra["ativa"])
			and cobra["c"] == p
		):
			return true

	return false


func aplastar(p: Vector2i) -> bool:
	# Essa funcao continua sendo chamada
	# pelo sistema de pedras em queda.

	for cobra in cobras:
		if (
			bool(cobra["ativa"])
			and cobra["c"] == p
		):
			cobra["ativa"] = false

			jogo.pontos += 200
			jogo.avisar(
				"Serpente esmagada pela pedra! +200 XP"
			)

			queue_redraw()
			return true

	return false


# ==========================================
# ESTADO DA ILUMINACAO
# ==========================================

func setor_final_escuro() -> bool:
	if fase == null or jogo == null:
		return false

	if fase.numero_fase != 4:
		return false

	var ultimo_portao := Vector2i(44, 16)

	return (
		jogo.jogadora.celula.x > ultimo_portao.x
		and not fase.portao_fechado(
			ultimo_portao
		)
	)


func modo_luz_ativo() -> bool:
	if fase == null or jogo == null:
		return false

	if not jogo.jogadora.lanterna.enabled:
		return false

	return (
		fase.numero_fase == 3
		or setor_final_escuro()
	)


# ==========================================
# OBSTACULOS PARA A LUZ
# ==========================================

func bloqueia_visao(p: Vector2i) -> bool:
	if not fase.dentro(p):
		return true

	var piso: String = fase.tipo(p)

	return (
		piso == "#"
		or piso == "V"
		or fase.portao_fechado(p)
		or jogo.pedras.existe(p)
		or jogo.tem_bau_fechado(p)
	)


# ==========================================
# ALGORITMO DE BRESENHAM
# ==========================================

func calcular_linha_bresenham(
	origem: Vector2i,
	destino: Vector2i
) -> Array[Vector2i]:
	# Calcula as celulas que formam um segmento.
	#
	# dx e dy representam as distancias
	# absolutas entre origem e destino.
	#
	# erro decide quando a linha avanca
	# horizontalmente ou verticalmente.
	#
	# Sao usadas operacoes com inteiros.

	var celulas: Array[Vector2i] = []

	var x: int = origem.x
	var y: int = origem.y

	var dx: int = absi(
		destino.x - origem.x
	)

	var dy: int = absi(
		destino.y - origem.y
	)

	var sx: int = (
		1 if origem.x < destino.x else -1
	)

	var sy: int = (
		1 if origem.y < destino.y else -1
	)

	var erro: int = dx - dy

	while true:
		celulas.append(Vector2i(x, y))

		if x == destino.x and y == destino.y:
			break

		var erro_duplo: int = 2 * erro

		if erro_duplo > -dy:
			erro -= dy
			x += sx

		if erro_duplo < dx:
			erro += dx
			y += sy

	return celulas


func analisar_linha_de_visao(
	origem: Vector2i,
	destino: Vector2i
) -> Dictionary:
	# Usa Bresenham para obter a sequencia
	# de celulas entre os dois objetos.
	#
	# Em seguida, verifica se existe
	# algum obstaculo nesse caminho.

	var celulas: Array[Vector2i] = (
		calcular_linha_bresenham(
			origem,
			destino
		)
	)

	var celula_bloqueio: Vector2i = (
		Vector2i(-1, -1)
	)

	var livre: bool = true

	# Ignora a primeira e a ultima celula,
	# pois contem a cobra e a personagem.
	for i in range(1, celulas.size() - 1):
		var p: Vector2i = celulas[i]

		if bloqueia_visao(p):
			livre = false
			celula_bloqueio = p
			break

	# Protecao adicional em diagonais:
	# impede que a visao atravesse a quina
	# de uma parede entre duas celulas.
	if livre:
		for i in range(1, celulas.size()):
			var anterior: Vector2i = celulas[i - 1]
			var atual: Vector2i = celulas[i]

			var mudou_x: bool = (
				anterior.x != atual.x
			)

			var mudou_y: bool = (
				anterior.y != atual.y
			)

			if mudou_x and mudou_y:
				var lateral_x := Vector2i(
					atual.x,
					anterior.y
				)

				var lateral_y := Vector2i(
					anterior.x,
					atual.y
				)

				if (
					bloqueia_visao(lateral_x)
					or bloqueia_visao(lateral_y)
				):
					livre = false
					celula_bloqueio = atual
					break

	return {
		"livre": livre,
		"celulas": celulas,
		"bloqueio": celula_bloqueio
	}


func tem_linha_de_visao(
	origem: Vector2i,
	destino: Vector2i
) -> bool:
	var resultado: Dictionary = (
		analisar_linha_de_visao(
			origem,
			destino
		)
	)

	return bool(resultado["livre"])


# ==========================================
# DETECCAO DA PERSONAGEM
# ==========================================

func detectou_lanterna(
	cobra: Dictionary
) -> bool:
	if not modo_luz_ativo():
		return false

	var posicao: Vector2i = cobra["c"]
	var alvo: Vector2i = jogo.jogadora.celula
	var base: Vector2i = cobra["rota"][0]

	# Cada serpente protege somente
	# sua regiao de patrulha.
	var distancia_da_base: int = (
		absi(alvo.x - base.x)
		+ absi(alvo.y - base.y)
	)

	if distancia_da_base > DISTANCIA_DA_BASE:
		return false

	# Primeiro verifica a distancia.
	var distancia: float = (
		Vector2(posicao).distance_to(
			Vector2(alvo)
		)
	)

	if distancia > ALCANCE_LUZ:
		return false

	# Depois usa Bresenham para saber
	# se a parede bloqueia a visao.
	return tem_linha_de_visao(
		posicao,
		alvo
	)


# ==========================================
# MOVIMENTACAO PERMITIDA
# ==========================================

func livre_para_cobra(
	p: Vector2i
) -> bool:
	return (
		fase.tipo(p) == "."
		and not fase.portao_fechado(p)
		and not jogo.pedras.existe(p)
		and not jogo.tem_bau_fechado(p)
	)


func buscar_passo(
	origem: Vector2i,
	objetivos: Array
) -> Dictionary:
	# Busca em largura (BFS).
	#
	# Bresenham calcula a visibilidade.
	# BFS calcula por onde a cobra pode andar.
	# Sao algoritmos com funcoes diferentes.

	var fila: Array[Vector2i] = [origem]

	var visitados: Dictionary = {}
	visitados[origem] = true

	var anterior: Dictionary = {}
	var leitura: int = 0

	while (
		leitura < fila.size()
		and leitura < 130
	):
		var atual: Vector2i = fila[leitura]
		leitura += 1

		if objetivos.has(atual):
			var passo: Vector2i = atual

			while (
				anterior.has(passo)
				and anterior[passo] != origem
			):
				passo = anterior[passo]

			return {"passo": passo}

		for direcao in DIRECOES:
			var proxima: Vector2i = (
				atual + direcao
			)

			if visitados.has(proxima):
				continue

			if not livre_para_cobra(proxima):
				continue

			if (
				em(proxima)
				and proxima != origem
			):
				continue

			visitados[proxima] = true
			anterior[proxima] = atual
			fila.append(proxima)

	return {}


func mover(
	cobra: Dictionary,
	destino: Vector2i
) -> void:
	if destino == cobra["c"]:
		return

	if em(destino):
		return

	cobra["c"] = destino

	if destino == jogo.jogadora.celula:
		jogo.receber_dano(
			"Uma serpente encontrou voce!"
		)


# ==========================================
# PERSEGUICAO PELA LUZ
# ==========================================

func seguir_luz(
	cobra: Dictionary
) -> void:
	var alvo: Vector2i = cobra.get(
		"alvo_luz",
		cobra["c"]
	)

	var base: Vector2i = cobra["rota"][0]

	var distancia: int = (
		absi(alvo.x - base.x)
		+ absi(alvo.y - base.y)
	)

	if distancia > DISTANCIA_DA_BASE:
		return

	var caminho: Dictionary = buscar_passo(
		cobra["c"],
		[alvo]
	)

	if not caminho.is_empty():
		mover(
			cobra,
			caminho["passo"]
		)


func voltar_patrulha(
	cobra: Dictionary
) -> void:
	var rota: Array = cobra["rota"]

	var idx: int = rota.find(
		cobra["c"]
	)

	if idx >= 0:
		cobra["indice"] = idx
		cobra["alerta"] = false
		return

	var caminho: Dictionary = buscar_passo(
		cobra["c"],
		rota
	)

	if not caminho.is_empty():
		mover(
			cobra,
			caminho["passo"]
		)


# ==========================================
# PATRULHA NORMAL
# ==========================================

func patrulhar(
	cobra: Dictionary
) -> void:
	var rota: Array = cobra["rota"]

	if rota.size() < 2:
		return

	var idx: int = int(
		cobra["indice"]
	)

	var proximo: int = (
		idx + int(cobra["direcao"])
	)

	if bool(cobra["circular"]):
		proximo = (
			idx + 1
		) % rota.size()

	elif (
		proximo < 0
		or proximo >= rota.size()
	):
		cobra["direcao"] = (
			-int(cobra["direcao"])
		)

		proximo = (
			idx + int(cobra["direcao"])
		)

	var destino: Vector2i = rota[proximo]

	if (
		jogo.pedras.existe(destino)
		or fase.portao_fechado(destino)
	):
		return

	if (
		(
			fase.numero_fase == 3
			or fase.numero_fase == 4
		)
		and not livre_para_cobra(destino)
	):
		return

	if em(destino):
		return

	cobra["indice"] = proximo

	mover(
		cobra,
		destino
	)


# ==========================================
# ATUALIZACAO DAS SERPENTES
# ==========================================

func _process(delta: float) -> void:
	if fase == null or jogo == null:
		return

	if jogo.encerrado or jogo.trocando_fase:
		return

	tempo += delta

	for i in range(cobras.size()):
		var cobra: Dictionary = cobras[i]

		if not bool(
			cobra.get("ativa", false)
		):
			continue

		# Interpolacao visual do movimento.
		var alvo_visual: Vector2 = (
			Vector2(cobra["c"]) * T
		)

		cobra["visual"] = Vector2(
			cobra.get(
				"visual",
				alvo_visual
			)
		).lerp(
			alvo_visual,
			minf(1.0, delta * 10.0)
		)

		if fase.numero_fase == 4:
			cobra["sensivel_luz"] = (
				i >= 4
			)

		elif not cobra.has("sensivel_luz"):
			cobra["sensivel_luz"] = (
				fase.numero_fase == 3
				and (
					i == 0
					or i == 2
					or i == 4
				)
			)

		var sensivel: bool = bool(
			cobra["sensivel_luz"]
		)

		var detectou: bool = (
			sensivel
			and detectou_lanterna(cobra)
		)

		if detectou:
			if not bool(
				cobra.get("alerta", false)
			):
				cobra["alerta"] = true
				cobra["reacao_luz"] = TEMPO_ALERTA
				cobra["tempo"] = 0.0

				if not mostrou_aviso_luz:
					mostrou_aviso_luz = true

					jogo.interface.mostrar_popup(
						"A LUZ ATRAI SERPENTES! Apague com L!",
						"aviso",
						2.4
					)

			cobra["memoria_luz"] = MEMORIA_LUZ

			cobra["alvo_luz"] = (
				jogo.jogadora.celula
			)

		elif sensivel:
			cobra["memoria_luz"] = maxf(
				0.0,
				float(
					cobra.get(
						"memoria_luz",
						0.0
					)
				) - delta
			)

		cobra["tempo"] = float(
			cobra.get(
				"tempo",
				0.0
			)
		) + delta

		# Reacao de serpente sensivel a luz.
		if (
			sensivel
			and bool(
				cobra.get("alerta", false)
			)
		):
			var reacao: float = float(
				cobra.get(
					"reacao_luz",
					0.0
				)
			)

			if reacao > 0.0:
				cobra["reacao_luz"] = maxf(
					0.0,
					reacao - delta
				)

				continue

			if float(
				cobra.get(
					"memoria_luz",
					0.0
				)
			) > 0.0:
				var intervalo: float = maxf(
					0.29,
					float(cobra["ritmo"]) * 0.72
				)

				if (
					float(cobra["tempo"])
					>= intervalo
				):
					cobra["tempo"] = 0.0
					seguir_luz(cobra)

				continue

			if (
				float(cobra["tempo"])
				>= 0.38
			):
				cobra["tempo"] = 0.0
				voltar_patrulha(cobra)

			continue

		# Outras serpentes patrulham normalmente.
		if (
			float(cobra["tempo"])
			>= float(cobra["ritmo"])
		):
			cobra["tempo"] = 0.0
			patrulhar(cobra)

	queue_redraw()


# ==========================================
# TECLA V: VISUALIZACAO DIDATICA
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

	if tecla.keycode != KEY_V:
		return

	if fase == null or jogo == null:
		return

	if (
		fase.numero_fase != 3
		and fase.numero_fase != 4
	):
		return

	mostrar_bresenham = (
		not mostrar_bresenham
	)

	var mensagem: String = (
		"BRESENHAM: linhas de visao ativadas!"
		if mostrar_bresenham
		else "BRESENHAM: visualizacao desligada!"
	)

	jogo.interface.mostrar_popup(
		mensagem,
		"aviso",
		2.0
	)

	queue_redraw()

	get_viewport().set_input_as_handled()


# ==========================================
# DESENHO DA LINHA DE BRESENHAM
# ==========================================

func desenhar_bresenham() -> void:
	if not mostrar_bresenham:
		return

	if fase == null or jogo == null:
		return

	var destino: Vector2i = (
		jogo.jogadora.celula
	)

	for cobra in cobras:
		if not bool(
			cobra.get("ativa", false)
		):
			continue

		if not bool(
			cobra.get("sensivel_luz", false)
		):
			continue

		var origem: Vector2i = cobra["c"]

		var distancia: float = (
			Vector2(origem).distance_to(
				Vector2(destino)
			)
		)

		# Mostra somente as serpentes
		# proximas, evitando poluir a tela.
		if distancia > 10.0:
			continue

		var resultado: Dictionary = (
			analisar_linha_de_visao(
				origem,
				destino
			)
		)

		var celulas: Array = (
			resultado["celulas"]
		)

		var bloqueio: Vector2i = (
			resultado["bloqueio"]
		)

		var cor_linha := Color(
			0.20,
			1.0,
			0.68,
			0.85
		)

		if not bool(resultado["livre"]):
			cor_linha = Color(
				1.0,
				0.35,
				0.32,
				0.85
			)

		# Desenha a linha entre os centros.
		draw_line(
			Vector2(origem) * T
			+ Vector2(16, 16),
			Vector2(destino) * T
			+ Vector2(16, 16),
			cor_linha,
			2.0
		)

		# Cada quadrado representa uma
		# celula calculada por Bresenham.
		for p in celulas:
			var celula: Vector2i = p

			var cor := Color(
				0.14,
				0.88,
				0.70,
				0.22
			)

			if celula == bloqueio:
				cor = Color(
					1.0,
					0.16,
					0.16,
					0.72
				)

			draw_rect(
				Rect2(
					Vector2(celula) * T
					+ Vector2(6, 6),
					Vector2(20, 20)
				),
				cor
			)


# ==========================================
# DESENHO DAS SERPENTES
# ==========================================

func _draw() -> void:
	if fase == null:
		return

	for cobra in cobras:
		if not bool(
			cobra.get("ativa", false)
		):
			continue

		var posicao: Vector2 = Vector2(
			cobra["visual"]
		)

		var quadro: int = (
			int(tempo * 5.0) % 2
		)

		draw_texture(
			SPRITES[quadro],
			posicao
		)

		if (
			(
				fase.numero_fase == 3
				or fase.numero_fase == 4
			)
			and bool(
				cobra.get("alerta", false)
			)
		):
			draw_circle(
				posicao + Vector2(16, 3),
				5.0,
				Color("a72236")
			)

			draw_circle(
				posicao + Vector2(16, 3),
				2.5,
				Color("ffda77")
			)

	# Sobrepoe o calculo visual.
	desenhar_bresenham()
