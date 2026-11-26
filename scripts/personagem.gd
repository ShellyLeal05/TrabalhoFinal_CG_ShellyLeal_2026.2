extends Node2D
## Personagem em grade; desenho e movimento visual interpolado entre celulas.
const T = 32
var celula: Vector2i = Vector2i.ZERO
var orientacao: String = "frente"
var andando: bool = false
var imunidade: float = 0.0
@onready var sprite: Sprite2D = $Sprite2D
@onready var lanterna: PointLight2D = $PointLight2D

func configurar(p: Vector2i) -> void:
    celula = p
    position = centro(p)
    sprite.texture = load("res://assets/personagem/frente_0.png")
    lanterna.texture = load("res://assets/objetos/luz_radial.png")

func centro(p: Vector2i) -> Vector2:
    return Vector2(p.x * T + T / 2.0, p.y * T + T / 2.0)

func deslocar(para: Vector2i, direcao: Vector2i) -> void:
    celula = para
    if direcao == Vector2i.UP:
        orientacao = "costas"
    elif direcao == Vector2i.DOWN:
        orientacao = "frente"
    elif direcao == Vector2i.LEFT:
        orientacao = "esquerda"
    elif direcao == Vector2i.RIGHT:
        orientacao = "direita"
    andando = true
    var tw := create_tween()
    tw.tween_property(self, "position", centro(para), 0.14).set_trans(Tween.TRANS_SINE)
    tw.tween_callback(func(): andando = false)

func voltar_ao_inicio(p: Vector2i) -> void:
    celula = p
    position = centro(p)
    imunidade = 1.5

func _process(delta: float) -> void:
    if imunidade > 0.0:
        imunidade = maxf(0.0, imunidade - delta)
        modulate.a = 0.42 if int(Time.get_ticks_msec() / 110) % 2 == 0 else 1.0
    else:
        modulate.a = 1.0
    var quadro := 0
    if andando:
        quadro = int(Time.get_ticks_msec() / 110) % 2
    var caminho := "res://assets/personagem/%s_%d.png" % [orientacao, quadro]
    var tex = load(caminho)
    if sprite.texture != tex:
        sprite.texture = tex
