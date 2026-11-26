
extends RefCounted

## Dados das fases do Aventura dos Cristais.
## Aceita fase01.json, fase02.json, fase03.json e fase04.json.

var numero_fase: int = 1
var titulo: String = ""
var minimo_cristais: int = 0

var largura: int = 0
var altura: int = 0
var grade: Array = []

var inicio: Vector2i = Vector2i.ZERO
var entrada: Vector2i = Vector2i.ZERO
var saida: Vector2i = Vector2i.ZERO

var portao: Vector2i = Vector2i.ZERO
var portao_aberto: bool = false
var portoes: Dictionary = {}

var cristais: Dictionary = {}
var baus: Dictionary = {}

var posicoes_pedras: Array[Vector2i] = []
var dados_cobras: Array = []
var dados_fogos: Array = []

var xp_cristal: int = 100
var xp_segredo: int = 150


func pos(v: Array) -> Vector2i:
	return Vector2i(int(v[0]), int(v[1]))


func caminho_fase(numero: int) -> String:
	return "res://dados/fase%02d.json" % numero


func carregar(numero: int = 1) -> bool:
	var arquivo: String = caminho_fase(numero)

	if not FileAccess.file_exists(arquivo):
		push_warning("Mapa ainda nao encontrado: " + arquivo)
		return false

	var conteudo: String = FileAccess.get_file_as_string(
		arquivo
	)

	var resultado: Variant = JSON.parse_string(conteudo)

	if not (resultado is Dictionary):
		push_error("JSON invalido: " + arquivo)
		return false

	var d: Dictionary = resultado

	# Confere o mapa antes de substituir os dados.
	if not d.has("mapa"):
		push_error("A fase nao possui mapa: " + arquivo)
		return false

	var linhas: Array = d["mapa"]
	var nova_largura: int = int(d.get("largura", 0))
	var nova_altura: int = int(d.get("altura", 0))

	if nova_largura <= 0 or nova_altura <= 0:
		push_error("Dimensoes invalidas: " + arquivo)
		return false

	if linhas.size() != nova_altura:
		push_error("Quantidade de linhas incorreta: " + arquivo)
		return false

	for linha_texto in linhas:
		if String(linha_texto).length() != nova_largura:
			push_error("Linha com tamanho incorreto: " + arquivo)
			return false

	# Limpa os dados da fase anterior.
	grade.clear()
	cristais.clear()
	baus.clear()
	portoes.clear()
	posicoes_pedras.clear()
	dados_cobras.clear()
	dados_fogos.clear()

	numero_fase = numero
	largura = nova_largura
	altura = nova_altura

	titulo = String(
		d.get("titulo", "Templo Perdido")
	)

	minimo_cristais = int(
		d.get("cristais_minimos", 0)
	)

	xp_cristal = int(d.get("xp_por_cristal", 100))
	xp_segredo = int(d.get("xp_por_segredo", 150))

	inicio = pos(d["inicio"])
	entrada = pos(d.get("entrada", d["inicio"]))
	saida = pos(d["saida"])
	portao = pos(d.get("portao", d["saida"]))

	portao_aberto = false

	# Converte cada linha do mapa em celulas.
	for linha_texto in linhas:
		var linha: Array = []
		var texto_linha: String = String(linha_texto)

		for x in range(texto_linha.length()):
			linha.append(texto_linha.substr(x, 1))

		grade.append(linha)

	# Portoes especificos da fase.
	if d.has("portoes"):
		for pd in d["portoes"]:
			portoes[pos(pd["pos"])] = {
				"id": String(pd["id"]),
				"aberto": false
			}
	else:
		# Compatibilidade com mapas antigos.
		portoes[portao] = {
			"id": "1",
			"aberto": false
		}

	# Cristais.
	for p in d.get("cristais", []):
		cristais[pos(p)] = true

	# Baus e suas recompensas.
	for b in d.get("baus", []):
		var cobertura: Variant = null

		if b.has("folha_pos"):
			cobertura = pos(b["folha_pos"])

		baus[pos(b["pos"])] = {
			"tipo": String(b["recompensa"]),
			"oculto": bool(b.get("oculto", false)),
			"folha_pos": cobertura,
			"chave_id": String(b.get("chave_id", "1")),
			"aberto": false
		}

	# Pedras.
	for p in d.get("pedras", []):
		posicoes_pedras.append(pos(p))

	# Cobras e fogos.
	dados_cobras = d.get("cobras", [])
	dados_fogos = d.get("fogos", [])

	# A meta nao pode ser negativa.
	minimo_cristais = maxi(0, minimo_cristais)

	if minimo_cristais > total_cristais():
		push_warning(
			"Meta maior que a quantidade de cristais: "
			+ arquivo
		)

	return true


func dentro(p: Vector2i) -> bool:
	return (
		p.x >= 0
		and p.y >= 0
		and p.x < largura
		and p.y < altura
	)


func tipo(p: Vector2i) -> String:
	if not dentro(p):
		return "#"

	return String(grade[p.y][p.x])


func remover_folha(p: Vector2i) -> bool:
	if tipo(p) != "V":
		return false

	grade[p.y][p.x] = "."
	return true


func bau_visivel(p: Vector2i) -> bool:
	if not baus.has(p):
		return false

	if not bool(baus[p]["oculto"]):
		return true

	var cobertura: Variant = baus[p]["folha_pos"]

	if cobertura != null:
		return tipo(cobertura) != "V"

	return tipo(p + Vector2i.UP) != "V"


func portao_fechado(p: Vector2i) -> bool:
	return (
		portoes.has(p)
		and not bool(portoes[p]["aberto"])
	)


func abrir_portao(p: Vector2i) -> void:
	if not portoes.has(p):
		return

	portoes[p]["aberto"] = true
	portao_aberto = not portao_fechado(portao)


func total_portoes() -> int:
	return portoes.size()


func portoes_abertos() -> int:
	var total: int = 0

	for p in portoes:
		if bool(portoes[p]["aberto"]):
			total += 1

	return total


func todos_portoes_abertos() -> bool:
	return portoes_abertos() == total_portoes()


func total_cristais() -> int:
	return cristais.size()


func total_chaves() -> int:
	var total: int = 0

	for p in baus:
		if String(baus[p]["tipo"]) == "chave":
			total += 1

	return total
