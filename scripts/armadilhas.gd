extends Node2D
## Armadilhas piscam: uma janela segura permite atravesar o fogo.
const T = 32
const FOGOS = [
    preload("res://assets/objetos/fogo_0.png"),
    preload("res://assets/objetos/fogo_1.png"),
    preload("res://assets/objetos/fogo_2.png"),
    preload("res://assets/objetos/fogo_3.png")
]
var fase
var fogos: Array = []
var tempo: float = 0.0

func configurar(dados) -> void:
    fase = dados
    fogos.clear()
    for f in fase.dados_fogos:
        fogos.append({"pos": fase.pos(f["pos"]), "fase": float(f["fase"]), "periodo": float(f["periodo"]), "ligado": float(f["ligado"])})

func aceso(c: Vector2i) -> bool:
    for f in fogos:
        if f["pos"] == c:
            return fposmod(tempo + f["fase"], f["periodo"]) < f["ligado"]
    return false

func _process(delta: float) -> void:
    if fase == null:
        return
    tempo += delta
    queue_redraw()

func _draw() -> void:
    for f in fogos:
        var on: bool = fposmod(tempo + f["fase"], f["periodo"]) < f["ligado"]
        var quadro := int(tempo * 7.0) % 3 if on else 3
        draw_texture(FOGOS[quadro], Vector2(f["pos"]) * T)
