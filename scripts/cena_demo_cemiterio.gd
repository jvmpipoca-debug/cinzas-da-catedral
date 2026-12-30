extends Node2D
## Cena de demonstracao do Cemiterio com os arquivos produzidos:
## TileMapLayer (tileset tecnico 128x128 com colisoes), parallax, sprite
## animado do Elias, iluminacao 2D e HUD minimo.
var _tempo := 0.0
var _elias: AnimatedSprite2D

func _ready() -> void:
	var ceu := Parallax2D.new()
	ceu.scroll_scale = Vector2(0.15, 1.0)
	ceu.repeat_size = Vector2(3840, 0)
	ceu.repeat_times = 2
	ceu.z_index = -40
	var s := Sprite2D.new()
	s.texture = load("res://assets/backgrounds/cemetery/ceu_lua_artes.png")
	s.position = Vector2(1920, 540)
	ceu.add_child(s)
	add_child(ceu)
	var silhuetas := Parallax2D.new()
	silhuetas.scroll_scale = Vector2(0.4, 1.0)
	silhuetas.repeat_size = Vector2(3840, 0)
	silhuetas.repeat_times = 2
	silhuetas.z_index = -30
	var s2 := Sprite2D.new()
	s2.texture = load("res://assets/backgrounds/parallax/camada_silhuetas.png")
	s2.position = Vector2(1920, 540)
	silhuetas.add_child(s2)
	add_child(silhuetas)
	# TileMapLayer com o tileset tecnico: piso, plataforma, parede, decoracao
	var mapa := TileMapLayer.new()
	mapa.tile_set = load("res://assets/tilesets/cemetery/tileset_cemiterio.tres")
	mapa.z_index = 2
	for x in range(16):
		mapa.set_cell(Vector2i(x, 7), 0, Vector2i(0, 0))  # piso modular (colisao)
	for x in range(3, 7):
		mapa.set_cell(Vector2i(x, 5), 0, Vector2i(1, 0))  # plataforma (colisao)
	mapa.set_cell(Vector2i(9, 6), 0, Vector2i(2, 0))  # parede (colisao)
	mapa.set_cell(Vector2i(11, 6), 0, Vector2i(4, 0))  # arco
	mapa.set_cell(Vector2i(13, 6), 0, Vector2i(6, 0))  # tumulo
	mapa.set_cell(Vector2i(14, 6), 0, Vector2i(7, 0))  # cruz
	add_child(mapa)
	# Elias animado (quadros da prancha autorizada)
	_elias = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.add_animation("marcha")
	frames.set_animation_speed("marcha", 9.0)
	for i in range(1, 10):
		frames.add_frame("marcha", load("res://assets/characters/elias/elias_marcha_%d.png" % i))
	_elias.sprite_frames = frames
	_elias.position = Vector2(420, 736)
	_elias.z_index = 10
	add_child(_elias)
	_elias.play("marcha")
	var luz := PointLight2D.new()
	luz.texture = load("res://assets/props/luz_radial.png")
	luz.color = Color(1.0, 0.74, 0.45)
	luz.energy = 0.9
	luz.texture_scale = 1.6
	luz.position = Vector2(1500, 700)
	add_child(luz)
	var hud := CanvasLayer.new()
	add_child(hud)
	var rotulo := Label.new()
	rotulo.text = "DEMO CEMITERIO — TileMapLayer + parallax + Elias animado + luz 2D"
	rotulo.position = Vector2(40, 30)
	rotulo.add_theme_font_size_override("font_size", 30)
	hud.add_child(rotulo)
	print("[DEMO] celulas=", mapa.get_used_cells().size(), " tileset=", mapa.tile_set.tile_size)

func _process(delta: float) -> void:
	_tempo += delta
	_elias.position.x = 420.0 + sin(_tempo * 0.5) * 260.0
	_elias.flip_h = cos(_tempo * 0.5) < 0.0
