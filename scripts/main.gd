extends Node2D
## CINZAS DA CATEDRAL — NEXT-GEN 2D
## Demonstracao jogavel: Cemiterio Real (Godot 4, GDScript).
## Mundo construido por nos/cenas em codigo organizado; arte reutilizada do
## projeto original (sprites de Elias/inimigos) + cenarios pintados novos.

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TouchScript := preload("res://scripts/systems/controles_touch.gd")
const CHAO_Y := 880.0
const MUNDO_LARGURA := 5760.0
const SAVE_PATH := "user://cinzas_save.json"
var _save := SaveManager.new(SAVE_PATH)

var jogador: CharacterBody2D
var camera: Camera2D
var hud_vida: ColorRect
var hud_energia: ColorRect
var hud_texto: Label
var hud_msg: Label
var barra_chefe: ColorRect
var nome_chefe_node: Label
var barra_chefe_fundo: ColorRect
var painel_chefe: Control
var titulo: Control
var pausa: Control
var dialogo: Control
var dialogo_texto: Label
var iniciado := false
var pausado := false
var em_dialogo := false
var dialogo_falas: Array = []
var dialogo_idx := 0
var shake := 0.0
var altar_x := 520.0
var segredo_aberto := false
var reliquia_pega := false
var chefe_derrotado := false
var chefe_ativado := false
var inimigos_derrotados := 0
var qualidade_alta := true
var volume := 0.8
var _sfx := {}
var _musica: AudioStreamPlayer
var _msg_timer := 0.0
var _teste := false
var _teste_t := 0.0
var _teste_passo := 0
var _frames_capturados := 0
var _dir_captura := ""
var _capturando := false
var inventario: Control
var inventario_aberto := false
var inventario_texto: Label
var arma_equipada := "Chicote Sagrado"
var missao_texto: Label
var _luzes_tremulantes: Array = []
var _corvos: Array = []
var _tempo := 0.0
var _camera_olhar := 0.0
var _mob_min_jogador := 9999.0
var _mob_min_inimigos := 9999.0
var _mob_antes_esquiva := 0.0
var _captura_acc := 0.0
var _teste_falhas := 0
var _video := false
var _video_t := 0.0
var _video_idx := 0
var _video_eventos: Array = []
var minimapa_jogador: ColorRect
var minimapa_chefe: ColorRect
var hud_frascos: Label
var hud_itens: Label
var _npcs_vivos: Array = []

func _ready() -> void:
	randomize()
	_construir_mundo()
	_construir_jogador()
	_construir_inimigos()
	_construir_hud()
	add_child(TouchScript.new())  # botoes virtuais Android (ocultos no desktop)
	_construir_audio()
	_mostrar_titulo()
	var args := OS.get_cmdline_user_args()
	if "--video" in args:
		_video = true
		_save = SaveManager.new("user://cinzas_save_teste.json")
		_montar_video()  # menu -> mapa -> gameplay (tudo real do jogo)
		print("[VIDEO] inicio roteiro gameplay")
	if "--teste" in args:
		_teste = true
		_save = SaveManager.new("user://cinzas_save_teste.json")  # nunca o save real
		Engine.max_physics_steps_per_frame = 32  # ambiente de teste lento nao atrasa a fisica
		process_mode = Node.PROCESS_MODE_ALWAYS  # teste atravessa pausa/inventario
		_dir_captura = OS.get_environment("CINZAS_CAPTURA_DIR")
		if _dir_captura == "":
			_dir_captura = "/tmp/cinzas_capturas"
		DirAccess.make_dir_recursive_absolute(_dir_captura)
		_iniciar_jogo()
		print("[TESTE] inicio automatizado")

# ---------------- construcao do mundo ----------------
func _sprite(caminho: String, pos: Vector2, z: int, escala := 1.0, modulate := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(caminho)
	s.position = pos
	s.z_index = z
	s.scale = Vector2.ONE * escala
	s.modulate = modulate
	return s

func _camada_parallax(textura: String, fator: float, z: int, y: float, repetir := false, modulate := Color.WHITE) -> void:
	var camada := Parallax2D.new()
	camada.scroll_scale = Vector2(fator, 1.0)
	camada.z_index = z
	camada.name = "Parallax_" + textura.get_file().get_basename()
	camada.set_meta("fator", fator)
	camada.add_to_group("camadas_parallax")
	if repetir:
		camada.repeat_size = Vector2(4096, 0)  # tile espelhado: sem costura
		camada.repeat_times = 3
	var s := _sprite(textura, Vector2(2048, y), 0, 1.0, modulate)
	camada.add_child(s)
	add_child(camada)

func _solido(x: float, y: float, w: float, h: float, one_way := false) -> void:
	var corpo := StaticBody2D.new()
	corpo.collision_layer = 1  # mundo solido
	corpo.collision_mask = 0
	var col := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(w, h)
	col.shape = forma
	col.one_way_collision = one_way
	col.one_way_collision_margin = 14.0
	corpo.position = Vector2(x, y)
	corpo.add_child(col)
	add_child(corpo)

func _plataforma(x: float, y: float, w: float) -> void:
	# laje de pedra (textura do chao, mesma paleta) + topo legivel.
	# Colisao ONE-WAY: o vao sob as lajes baixas (196px) e menor que a
	# capsula (230px); solido comum encunhava personagem/inimigo = tremedeira.
	var corpo := TextureRect.new()
	corpo.texture = load("res://assets/harmonizado/plataforma_harm.png")
	corpo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	corpo.stretch_mode = TextureRect.STRETCH_TILE
	corpo.position = Vector2(x - w / 2.0, y)
	corpo.size = Vector2(w, 46)
	corpo.modulate = Color(0.82, 0.84, 0.98)
	corpo.z_index = 2
	corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corpo)
	var topo := ColorRect.new()
	topo.color = Color(0.62, 0.60, 0.72, 0.9)
	topo.position = Vector2(x - w / 2.0, y)
	topo.size = Vector2(w, 5)
	topo.z_index = 3
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(topo)
	var sombra := ColorRect.new()
	sombra.color = Color(0.02, 0.02, 0.05, 0.55)
	sombra.position = Vector2(x - w / 2.0, y + 46)
	sombra.size = Vector2(w, 10)
	sombra.z_index = 1
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sombra)
	for sx in [x - w / 2.0 + 40.0, x + w / 2.0 - 76.0]:
		# pilar de pedra da mesma arte, da laje ate o chao: nada flutua
		var pilar := TextureRect.new()
		pilar.texture = load("res://assets/harmonizado/chao_harm.png")
		pilar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pilar.stretch_mode = TextureRect.STRETCH_TILE
		pilar.position = Vector2(sx, y + 46)
		pilar.size = Vector2(36, CHAO_Y - (y + 46))
		pilar.modulate = Color(0.55, 0.57, 0.72, 0.96)
		pilar.z_index = 1
		pilar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pilar)
		var capitel := ColorRect.new()
		capitel.color = Color(0.3, 0.3, 0.42, 0.95)
		capitel.position = Vector2(sx - 8, y + 46)
		capitel.size = Vector2(52, 14)
		capitel.z_index = 2
		capitel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(capitel)
		var base_pilar := ColorRect.new()
		base_pilar.color = Color(0.16, 0.16, 0.24, 0.9)
		base_pilar.position = Vector2(sx - 10, CHAO_Y - 16)
		base_pilar.size = Vector2(56, 16)
		base_pilar.z_index = 2
		base_pilar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(base_pilar)
	_solido(x, y + 23, w, 46, true)

func _luz(pos: Vector2, cor: Color, energia: float, escala: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = load("res://assets/props/luz_radial.png")
	l.position = pos
	l.color = cor
	l.energy = energia
	l.texture_scale = escala
	l.z_index = 20
	add_child(l)
	_luzes_tremulantes.append([l, energia, randf() * 10.0])
	return l

func _particulas(pos: Vector2, qtd: int, cor: Color, vel: float, grav: Vector2, vida: float, tamanho: float, area := Vector2(60, 10)) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = qtd
	p.lifetime = vida
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel
	p.gravity = grav
	p.scale_amount_min = tamanho * 0.6
	p.scale_amount_max = tamanho
	p.color = cor
	p.z_index = 30
	add_child(p)
	return p

func _corpo_estatico(pos: Vector2, raio := 30.0) -> void:
	# NPC/figura parada: presenca solida suave (ninguem atravessa), sem travar
	var n := Node2D.new()
	n.position = pos
	n.set_meta("raio_presenca", raio)
	n.set_meta("imovel", true)
	n.add_to_group("corpos_estaticos")
	add_child(n)

func _construir_mundo() -> void:
	# Paisagem limpa (pedido do usuario): fundo dessaturado e com respiro,
	# detalhe concentrado nos pontos focais (catedral, anjo, lua, altar).
	# Personagens sao o elemento mais nitido/contrastado da cena.
	var mod := CanvasModulate.new()
	mod.color = Color(0.95, 0.96, 1.0)  # tinta unica da cena (lua azulada)
	add_child(mod)
	# Fundo QUIETO e harmonizado: cada camada original era uma cena inteira
	# (lua + catedral proprias); empilhar 4 = luas duplicadas, costuras e
	# contraste competindo com os personagens. Agora: ceu borrado/escuro,
	# silhuetas distantes e UMA catedral dessaturada atras da acao.
	# Arte nova separada em camadas (tools/harmonizar_assets.py:gerar_fundo_novo)
	_camada_parallax("res://assets/harmonizado/ceu_novo_harm.png", 0.08, -40, 540, true, Color(0.92, 0.94, 1.0))
	_camada_parallax("res://assets/harmonizado/catedral_nova_harm.png", 0.22, -32, 540, true, Color(0.8, 0.82, 0.96, 0.97))
	_camada_parallax("res://assets/harmonizado/meio_novo_harm.png", 0.45, -24, 540, true, Color(0.84, 0.86, 0.98, 0.98))
	# chao principal: faixa firme e legivel onde os pes pisam
	for i in range(6):
		var g := _sprite("res://assets/harmonizado/chao_harm.png", Vector2(480 + i * 960, CHAO_Y + 150), 1, 1.0, Color(0.8, 0.82, 0.96))
		add_child(g)
	var faixa := ColorRect.new()
	faixa.color = Color(0.5, 0.49, 0.62, 0.4)
	faixa.position = Vector2(0, CHAO_Y - 3)
	faixa.size = Vector2(MUNDO_LARGURA, 7)
	faixa.z_index = 4
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(faixa)
	_solido(MUNDO_LARGURA / 2.0, CHAO_Y + 60, MUNDO_LARGURA + 400, 120)
	_solido(10, 400, 40, 1200)
	_solido(MUNDO_LARGURA - 10, 400, 40, 1200)
	# plataformas exploraveis (lajes solidas)
	_plataforma(1150, 640, 520)
	_plataforma(1750, 470, 460)
	_plataforma(2450, 620, 560)
	_plataforma(3200, 450, 480)
	_plataforma(3950, 630, 540)
	_plataforma(4650, 470, 460)
	# pontos focais, espacados: altar, portal, anjo, cruz-braseiro
	add_child(_sprite("res://assets/harmonizado/braseiro_altar_harm.png", Vector2(altar_x, CHAO_Y - 230), 4))
	_luz(Vector2(altar_x, CHAO_Y - 260), Color(1.0, 0.78, 0.5), 0.72, 1.5)
	add_child(_sprite("res://assets/harmonizado/arco_ruina_harm.png", Vector2(260, CHAO_Y - 360), -6, 1.0, Color(0.78, 0.8, 0.94)))
	add_child(_sprite("res://assets/harmonizado/anjo_focal_harm.png", Vector2(2920, CHAO_Y - 295), -6, 1.0, Color(0.86, 0.88, 0.98)))
	# arte nova gerada (29/12/2026) separada em elementos com fade, nunca imagem inteira esticada
	add_child(_sprite("res://assets/harmonizado/anjo_novo_harm.png", Vector2(3550, CHAO_Y - 330), -5, 1.05, Color(0.82, 0.84, 0.97)))
	add_child(_sprite("res://assets/harmonizado/mausoleu_novo_harm.png", Vector2(4550, CHAO_Y - 280), -5, 1.05, Color(0.82, 0.84, 0.97)))
	add_child(_sprite("res://assets/harmonizado/arvore_nova_harm.png", Vector2(1650, CHAO_Y - 360), -5, 1.0, Color(0.8, 0.82, 0.95)))
	add_child(_sprite("res://assets/harmonizado/cruz_braseiro_harm.png", Vector2(5080, CHAO_Y - 310), -4, 1.0, Color(0.85, 0.86, 0.97)))
	_luz(Vector2(5080, CHAO_Y - 300), Color(1.0, 0.66, 0.36), 1.0, 1.5)
	add_child(_sprite("res://assets/harmonizado/arvore_morta_harm.png", Vector2(2280, CHAO_Y - 230), -4, 1.0, Color(0.78, 0.8, 0.94)))
	add_child(_sprite("res://assets/harmonizado/arcebispo_estatua.png", Vector2(5450, CHAO_Y - 303), -7, 1.0, Color(0.72, 0.7, 0.85, 0.92)))
	add_child(_sprite("res://assets/harmonizado/mausoleu_focal_harm.png", Vector2(3900, CHAO_Y - 250), -4, 1.0, Color(0.84, 0.86, 0.97)))
	for x in [980.0, 2850.0, 4400.0]:  # lamparinas espacadas (luz quente pontual)
		add_child(_sprite("res://assets/harmonizado/lamparina_harm.png", Vector2(x, CHAO_Y - 190), 5))
		_luz(Vector2(x, CHAO_Y - 190), Color(1.0, 0.72, 0.42), 0.95, 1.35)
	for x in [1500.0, 4600.0]:  # estandartes vinho (identidade), so dois
		add_child(_sprite("res://assets/harmonizado/estandarte_harm.png", Vector2(x, CHAO_Y - 560), -8, 0.9, Color(0.82, 0.84, 0.96)))
	# cripta secreta + bau
	add_child(_sprite("res://assets/harmonizado/arco_portal_harm.png", Vector2(2620, CHAO_Y - 260), -3, 1.0, Color(0.82, 0.84, 0.96)))
	var bau := _sprite("res://assets/harmonizado/bau_harm.png", Vector2(2620, CHAO_Y - 80), 6)
	bau.name = "BauSecreto"
	add_child(bau)
	# NPC Padre Matheus (presenca solida) + uma figura encapuzada
	var npc := _sprite("res://assets/limpo/npc_padre.png", Vector2(820, CHAO_Y - 203), 6)  # base do canvas normalizado no chao
	npc.name = "PadreMatheus"
	add_child(npc)
	_npcs_vivos.append([npc, 1.0])
	_corpo_estatico(Vector2(820, CHAO_Y))
	_luz(Vector2(820, CHAO_Y - 260), Color(0.9, 0.85, 1.0), 0.5, 1.1)
	var fig := _sprite("res://assets/limpo/npc_guardiao.png", Vector2(1240, CHAO_Y - 187), 3, 0.92, Color(0.78, 0.8, 0.94, 0.97))
	add_child(fig)
	_npcs_vivos.append([fig, 0.92])
	_corpo_estatico(Vector2(1240, CHAO_Y))
	for dx in [1750.0, 3350.0, 4450.0]:  # lapides destrutiveis, espacadas
		var destrutivel := _sprite("res://assets/harmonizado/lapide_harm.png", Vector2(dx, CHAO_Y - 160), 4, 0.9, Color(0.85, 0.86, 0.97))
		destrutivel.add_to_group("destrutiveis")
		add_child(destrutivel)
	# corvos atravessando a lua
	for i in range(2):
		var corvo := _sprite("res://assets/props/corvo.png", Vector2(600.0 + i * 2200.0, 200.0 + i * 60.0), -24, 0.55)
		corvo.set_meta("vel", 95.0 + i * 17.0)
		corvo.set_meta("fase", float(i) * 1.7)
		add_child(corvo)
		_corvos.append(corvo)
	# nevoa leve (uma faixa, discreta)
	var rect := ColorRect.new()
	rect.size = Vector2(MUNDO_LARGURA, 300)
	rect.position = Vector2(0, 760)
	rect.z_index = 7  # atras dos personagens (z 8-10)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/nevoa.gdshader")
	mat.set_shader_parameter("intensidade", 0.055)
	mat.set_shader_parameter("velocidade", 0.016)
	rect.material = mat
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	# cinzas caindo (assinatura), quantidade moderada
	var cinzas := _particulas(Vector2(2880, -60), 90, Color(0.85, 0.85, 0.92, 0.45), 26.0, Vector2(14, 42), 14.0, 3.0, Vector2(2900, 30))
	cinzas.name = "Cinzas"
	var brasas := _particulas(Vector2(2880, CHAO_Y - 30), 26, Color(1.0, 0.62, 0.3, 0.6), 34.0, Vector2(0, -26), 6.0, 2.4, Vector2(2800, 16))
	brasas.name = "Brasas"
	# primeiro plano discreto (nao compete com a acao)
	var fg := Parallax2D.new()
	fg.scroll_scale = Vector2(1.1, 1.0)
	fg.repeat_size = Vector2(4096, 0)
	fg.repeat_times = 3
	fg.z_index = 40
	fg.name = "Parallax_primeiro_plano"
	fg.set_meta("fator", 1.12)
	fg.add_to_group("camadas_parallax")
	fg.add_child(_sprite("res://assets/harmonizado/primeiro_plano_novo_harm.png", Vector2(2048, 540), 0, 1.0, Color(0.7, 0.72, 0.86, 0.35)))
	add_child(fg)

func _construir_jogador() -> void:
	jogador = PlayerScript.new()
	jogador.position = Vector2(380, CHAO_Y)
	jogador.travado = true
	add_child(jogador)
	jogador.atacou.connect(_on_jogador_atacou)
	jogador.morreu.connect(_on_jogador_morreu)
	jogador.parry_perfeito.connect(_on_parry_perfeito)
	jogador.vida_mudou.connect(func(_v, _m): _atualizar_hud())
	jogador.energia_mudou.connect(func(_e, _m): _atualizar_hud())
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.5
	camera.drag_horizontal_enabled = false  # horizontal travada no Elias+olhar: sem arrasto-e-alcance
	camera.drag_vertical_enabled = true
	camera.drag_left_margin = 0.07
	camera.drag_right_margin = 0.07
	camera.drag_top_margin = 0.10
	camera.drag_bottom_margin = 0.10
	camera.limit_left = 0
	camera.limit_right = int(MUNDO_LARGURA)
	camera.limit_top = 0
	camera.limit_bottom = 1080
	camera.offset = Vector2(0, -120)
	jogador.add_child(camera)
	camera.make_current()

func _construir_inimigos() -> void:
	var lista := [
		["lobo", 1500.0], ["esqueleto", 1980.0], ["zumbi", 2380.0],
		["bruxa", 3050.0], ["lobo", 3480.0], ["esqueleto", 3980.0],
		["zumbi", 4320.0], ["gargula", 3720.0], ["bruxa", 4680.0],
	]
	for item in lista:
		var e = EnemyScript.new()
		e.setup(item[0], Vector2(item[1], CHAO_Y))
		e.morreu_inimigo.connect(_on_inimigo_morreu)
		add_child(e)
	var chefe = EnemyScript.new()
	chefe.setup("rei", Vector2(5300, CHAO_Y))
	chefe.name = "ReiDosSepulcros"
	chefe.morreu_inimigo.connect(_on_inimigo_morreu)
	add_child(chefe)

# ---------------- audio ----------------
func _construir_audio() -> void:
	_musica = AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://assets/audio/trilha_cemiterio.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_musica.stream = stream
	_musica.volume_db = -13.0
	add_child(_musica)
	for nome in ["golpe_espada", "chicote", "impacto", "dano", "magia", "sino_altar", "morte_inimigo", "passo"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/" + nome + ".wav")
		add_child(p)
		_sfx[nome] = p

func tocar_sfx(nome: String, vol_db := 0.0) -> void:
	if _sfx.has(nome):
		_sfx[nome].volume_db = vol_db + linear_to_db(maxf(volume, 0.01))
		_sfx[nome].play()

# ---------------- HUD / menus ----------------
func _rotulo(texto: String, pos: Vector2, tamanho: int, cor := Color(0.92, 0.9, 0.84)) -> Label:
	var l := Label.new()
	l.text = texto
	l.position = pos
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _painel(pos: Vector2, tam: Vector2, cor := Color(0.05, 0.04, 0.1, 0.78)) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = tam
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.border_color = Color(0.72, 0.58, 0.32)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	p.add_theme_stylebox_override("panel", estilo)
	return p

func _construir_hud() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)
	var fundo := _painel(Vector2(34, 30), Vector2(520, 148))
	camada.add_child(fundo)
	camada.add_child(_rotulo("ELIAS", Vector2(176, 42), 30, Color(0.95, 0.86, 0.62)))
	var retrato := TextureRect.new()
	retrato.texture = load("res://assets/portraits/elias_retrato_novo.png")
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.size = Vector2(128, 132)
	retrato.position = Vector2(40, 38)
	camada.add_child(retrato)
	var vf := ColorRect.new(); vf.color = Color(0.12, 0.05, 0.08); vf.position = Vector2(176, 84); vf.size = Vector2(356, 22); camada.add_child(vf)
	hud_vida = ColorRect.new(); hud_vida.color = Color(0.8, 0.18, 0.22); hud_vida.position = Vector2(178, 86); hud_vida.size = Vector2(352, 18); camada.add_child(hud_vida)
	var ef := ColorRect.new(); ef.color = Color(0.06, 0.08, 0.18); ef.position = Vector2(176, 112); ef.size = Vector2(356, 16); camada.add_child(ef)
	hud_energia = ColorRect.new(); hud_energia.color = Color(0.3, 0.5, 0.95); hud_energia.position = Vector2(178, 114); hud_energia.size = Vector2(352, 12); camada.add_child(hud_energia)
	hud_texto = _rotulo("", Vector2(56, 190), 24)
	camada.add_child(hud_texto)
	var regiao := _painel(Vector2(1500, 30), Vector2(386, 64))
	camada.add_child(regiao)
	camada.add_child(_rotulo("CEMITÉRIO REAL", Vector2(1542, 44), 32, Color(0.95, 0.86, 0.62)))
	missao_texto = _rotulo("Missão: atravesse o Cemitério Real e enfrente o Rei dos Sepulcros.", Vector2(56, 228), 23, Color(0.84, 0.82, 0.74))
	camada.add_child(missao_texto)
	# cantos ornamentais dourados do HUD (identidade propria)
	for canto in [Vector2(34, 30), Vector2(554, 30), Vector2(34, 178), Vector2(554, 178)]:
		var orn := _rotulo("✦", canto - Vector2(10, 16), 26, Color(0.85, 0.68, 0.36))
		camada.add_child(orn)
	# --- HUD da imagem base oficial, reconstruida como interface real ---
	var mapa_painel := _painel(Vector2(1500, 104), Vector2(386, 152), Color(0.04, 0.04, 0.09, 0.82))
	camada.add_child(mapa_painel)
	camada.add_child(_rotulo("CINZAS DA CATEDRAL ✦", Vector2(1536, 112), 24, Color(0.92, 0.84, 0.62)))
	# salas do Cemiterio no minimapa (chao + plataformas + cripta + arena)
	for sala in [[1516, 224, 354, 10], [1560, 196, 60, 8], [1640, 178, 54, 8], [1720, 196, 64, 8], [1800, 178, 54, 8], [1668, 224, 26, 22]]:
		var r := ColorRect.new(); r.color = Color(0.62, 0.6, 0.72, 0.75)
		r.position = Vector2(sala[0], sala[1]); r.size = Vector2(sala[2], sala[3]); camada.add_child(r)
	var altar_dot := ColorRect.new(); altar_dot.color = Color(1.0, 0.8, 0.4)
	altar_dot.position = Vector2(1500 + 386.0 * altar_x / MUNDO_LARGURA, 218); altar_dot.size = Vector2(7, 7); camada.add_child(altar_dot)
	minimapa_chefe = ColorRect.new(); minimapa_chefe.color = Color(0.9, 0.25, 0.35)
	minimapa_chefe.position = Vector2(1500 + 386.0 * 5300.0 / MUNDO_LARGURA, 214); minimapa_chefe.size = Vector2(9, 9); camada.add_child(minimapa_chefe)
	minimapa_jogador = ColorRect.new(); minimapa_jogador.color = Color(1.0, 0.95, 0.8)
	minimapa_jogador.size = Vector2(9, 9); camada.add_child(minimapa_jogador)
	hud_frascos = _rotulo("", Vector2(172, 274), 28, Color(1.0, 0.62, 0.5))
	camada.add_child(hud_frascos)
	# slots inferiores: itens 1-3 (esq.) e habilidades Z/X/C (dir.), funcionais
	var itens := _painel(Vector2(34, 936), Vector2(352, 114), Color(0.05, 0.04, 0.1, 0.78))
	itens.visible = not (OS.has_feature("android") or DisplayServer.is_touchscreen_available())  # nao cobrir botoes touch
	camada.add_child(itens)
	hud_itens = _rotulo("", Vector2(52, 946), 24, Color(0.94, 0.88, 0.7))
	hud_itens.visible = not (OS.has_feature("android") or DisplayServer.is_touchscreen_available())
	camada.add_child(hud_itens)
	for i in range(3):
		var icone := TextureRect.new()
		icone.texture = load("res://assets/interface/habilidade_%d.png" % (i + 1))
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone.size = Vector2(64, 64)
		icone.position = Vector2(270 + i * 0, 940 + i * 0) if i == 0 else Vector2(270, 940)
		icone.visible = false
		camada.add_child(icone)
	var frasco_icone := TextureRect.new()
	frasco_icone.texture = load("res://assets/interface/frasco.png")
	frasco_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frasco_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frasco_icone.size = Vector2(52, 52); frasco_icone.position = Vector2(56, 262)
	camada.add_child(frasco_icone)
	var selo_icone := TextureRect.new()
	selo_icone.texture = load("res://assets/interface/selo_icone.png")
	selo_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	selo_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	selo_icone.size = Vector2(52, 52); selo_icone.position = Vector2(110, 262)
	camada.add_child(selo_icone)
	for i in range(3):
		var slot := TextureRect.new()
		slot.texture = load(["res://assets/interface/slot_espada.png", "res://assets/interface/slot_chicote.png", "res://assets/interface/slot_magia.png"][i])
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.size = Vector2(72, 72)
		slot.visible = false
		slot.position = Vector2(1568 + i * 104, 852)
		camada.add_child(slot)
	var habs := _painel(Vector2(1534, 936), Vector2(352, 114), Color(0.05, 0.04, 0.1, 0.78))
	var sem_touch := not (OS.has_feature("android") or DisplayServer.is_touchscreen_available())
	habs.visible = sem_touch
	camada.add_child(habs)
	var rotulo_teclas := _rotulo("J espada · K chicote\nU magia · I bloquear\nL esquiva · E interagir", Vector2(1552, 944), 23, Color(0.94, 0.88, 0.7))
	rotulo_teclas.visible = sem_touch
	camada.add_child(rotulo_teclas)
	hud_msg = _rotulo("", Vector2(460, 922), 30, Color(0.96, 0.9, 0.74))
	hud_msg.size = Vector2(1000, 76)
	hud_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_msg.clip_text = true
	hud_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada.add_child(hud_msg)
	# barra do chefe
	painel_chefe = _painel(Vector2(560, 120), Vector2(800, 86), Color(0.08, 0.03, 0.08, 0.82))
	painel_chefe.visible = false
	camada.add_child(painel_chefe)
	var nome_chefe := _rotulo("REI DOS SEPULCROS", Vector2(770, 130), 32, Color(0.95, 0.8, 0.55))
	nome_chefe.name = "NomeChefe"
	camada.add_child(nome_chefe)
	nome_chefe.visible = false
	nome_chefe_node = nome_chefe
	var bf := ColorRect.new(); bf.color = Color(0.14, 0.05, 0.1); bf.position = Vector2(592, 172); bf.size = Vector2(736, 20); bf.name = "BarraChefeFundo"; bf.visible = false; camada.add_child(bf); barra_chefe_fundo = bf
	barra_chefe = ColorRect.new(); barra_chefe.color = Color(0.72, 0.16, 0.3); barra_chefe.position = Vector2(594, 174); barra_chefe.size = Vector2(732, 16); barra_chefe.visible = false; camada.add_child(barra_chefe)
	for i in range(1, 12):  # segmentos da barra do chefe
		var seg := ColorRect.new(); seg.color = Color(0.05, 0.03, 0.08, 0.9); seg.position = Vector2(594 + i * 61, 172); seg.size = Vector2(3, 20); seg.name = "SegChefe"; seg.visible = false; seg.add_to_group("segmentos_chefe"); camada.add_child(seg)
	# dialogo
	dialogo = _painel(Vector2(360, 800), Vector2(1200, 190), Color(0.04, 0.03, 0.09, 0.9))
	dialogo.visible = false
	camada.add_child(dialogo)
	dialogo_texto = _rotulo("", Vector2(410, 830), 34)
	dialogo_texto.size = Vector2(1100, 130)
	dialogo_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	camada.add_child(dialogo_texto)
	dialogo_texto.visible = false
	_atualizar_hud()

func _atualizar_hud() -> void:
	if hud_vida:
		hud_vida.size.x = 352.0 * clampf(float(jogador.vida) / float(jogador.vida_max), 0.0, 1.0)
		hud_energia.size.x = 352.0 * clampf(jogador.energia / jogador.energia_max, 0.0, 1.0)
		hud_texto.text = "Poções: %d   Selo: %d   Essências: %d   Culpa: %d" % [jogador.pocoes, jogador.selo, inimigos_derrotados, jogador.culpa]
		if hud_frascos:
			hud_frascos.text = "✦ " + "⬢ ".repeat(maxi(0, jogador.pocoes)) + "  Selo %d" % jogador.selo
		if hud_itens:
			hud_itens.text = "[1] Poção ×%d\n[2] %s\n[3] %s" % [jogador.pocoes, arma_equipada, "Foice Sombria" if chefe_derrotado else "— bloqueado"]

func mensagem(texto: String, dur := 3.2) -> void:
	hud_msg.text = texto
	_msg_timer = dur

func _mostrar_titulo() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 20
	add_child(camada)
	titulo = Control.new()
	titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(titulo)
	var véu := ColorRect.new()
	véu.color = Color(0.02, 0.02, 0.06, 0.35)
	véu.set_anchors_preset(Control.PRESET_FULL_RECT)
	titulo.add_child(véu)
	var fundo_menu := TextureRect.new()
	fundo_menu.texture = load("res://assets/interface/menu_fundo.png")
	fundo_menu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo_menu.stretch_mode = TextureRect.STRETCH_SCALE
	fundo_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	titulo.add_child(fundo_menu)
	var elias_menu := TextureRect.new()
	elias_menu.texture = load("res://assets/interface/menu_elias.png")
	elias_menu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	elias_menu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	elias_menu.size = Vector2(760, 1080)
	titulo.add_child(elias_menu)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/interface/menu_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(760, 340)
	logo.position = Vector2(900, 60)
	titulo.add_child(logo)
	titulo.add_child(_rotulo("Quando os sinos silenciaram, os mortos encontraram o caminho de volta.", Vector2(880, 400), 28, Color(0.82, 0.84, 0.96)))
	var tem_save := FileAccess.file_exists(SAVE_PATH)
	titulo.add_child(_rotulo("TOQUE NA TELA ou ENTER — Novo jogo" + ("      C — Continuar" if tem_save else ""), Vector2(940, 470), 30))
	titulo.add_child(_rotulo("A/D mover · ESPAÇO saltar · J espada · K chicote · L esquiva\nI bloquear · U magia · E interagir · R poção · TAB inventário · ESC pausa", Vector2(880, 900), 25, Color(0.75, 0.78, 0.9)))
	for def in [["NOVO JOGO", Vector2(980, 540), false], ["CONTINUAR", Vector2(980, 640), true],
			["MAPA DAS FASES", Vector2(980, 740), false], ["SAIR", Vector2(980, 840), false]]:
		var bt := Button.new()
		bt.text = def[0]
		bt.position = def[1]
		bt.custom_minimum_size = Vector2(320, 90)
		bt.size = bt.custom_minimum_size
		bt.focus_mode = Control.FOCUS_NONE
		bt.add_theme_font_size_override("font_size", 34)
		var continuar: bool = def[2]
		var nome_bt: String = def[0]
		bt.pressed.connect(func() -> void:
			if nome_bt == "SAIR":
				get_tree().quit()
			elif nome_bt == "MAPA DAS FASES":
				_mostrar_mapa_fases()
			else:
				_iniciar_jogo()
				if continuar and carregar():
					mensagem("Progresso carregado.", 2.6))
		titulo.add_child(bt)
	titulo.add_child(_rotulo("Teclado e gamepad suportados — controles configuráveis no InputMap do projeto.", Vector2(880, 1000), 24, Color(0.65, 0.68, 0.82)))

func _mostrar_mapa_fases() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 25
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.process_mode = Node.PROCESS_MODE_ALWAYS
	camada.add_child(raiz)
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.02, 0.06, 0.88)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(veu)
	raiz.add_child(_rotulo("MAPA DAS FASES — Oito territórios, um único destino", Vector2(520, 36), 40, Color(0.95, 0.86, 0.62)))
	var regioes := [["ruinas_catedral", "I · Ruínas da Catedral"], ["claustro_sombrio", "II · Claustro Sombrio"],
		["torre_profana", "III · Torre Profana"], ["cemiterio_real", "IV · Cemitério Real (você está aqui)"],
		["catacumbas", "V · Catacumbas"], ["biblioteca_proibida", "VI · Biblioteca Proibida"],
		["abismo_infernal", "VII · Abismo Infernal"], ["salao_carmesim", "VIII · Salão do Carmesim"]]
	for i in range(regioes.size()):
		var col := i % 4
		var lin := i / 4
		var mini := TextureRect.new()
		mini.texture = load("res://assets/interface/regiao_%s.png" % regioes[i][0])
		mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		mini.size = Vector2(420, 335)
		mini.position = Vector2(60 + col * 460, 110 + lin * 410)
		mini.modulate = Color(1.25, 1.15, 1.0) if i == 3 else Color(0.62, 0.62, 0.72)
		raiz.add_child(mini)
		raiz.add_child(_rotulo(regioes[i][1], Vector2(70 + col * 460, 452 + lin * 410), 26,
			Color(1.0, 0.9, 0.6) if i == 3 else Color(0.7, 0.72, 0.85)))
	var fechar := Button.new()
	fechar.text = "FECHAR (M)"
	fechar.position = Vector2(820, 970)
	fechar.custom_minimum_size = Vector2(280, 70)
	fechar.size = fechar.custom_minimum_size
	fechar.add_theme_font_size_override("font_size", 30)
	fechar.pressed.connect(func() -> void: camada.queue_free())
	raiz.add_child(fechar)
	_mapa_aberto = camada

var _mapa_aberto: CanvasLayer
var _m_pressionado := false

func _iniciar_jogo() -> void:
	iniciado = true
	jogador.travado = false
	if titulo:
		titulo.visible = false
	if not _musica.playing:
		_musica.play()
	mensagem("Cemitério Real — atravesse, lute e descanse no altar (E).", 4.5)

func _mostrar_pausa() -> void:
	pausado = true
	get_tree().paused = true
	var camada := CanvasLayer.new()
	camada.layer = 30
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	pausa = Control.new()
	pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	camada.add_child(pausa)
	var véu := ColorRect.new()
	véu.color = Color(0.02, 0.02, 0.06, 0.72)
	véu.set_anchors_preset(Control.PRESET_FULL_RECT)
	pausa.add_child(véu)
	pausa.add_child(_painel(Vector2(660, 240), Vector2(600, 560)))
	var banner := TextureRect.new()
	banner.texture = load("res://assets/interface/menu_banner.png")
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.size = Vector2(110, 540)
	banner.position = Vector2(676, 250)
	pausa.add_child(banner)
	pausa.add_child(_rotulo("PAUSA", Vector2(880, 280), 52, Color(0.95, 0.86, 0.62)))
	pausa.add_child(_rotulo("ESC — Continuar\nF — Tela cheia\nQ — Qualidade (partículas): %s\n←/→ — Volume: %d%%\nS — Salvar no altar atual\n\nA/D mover · ESPAÇO saltar\nJ espada (combo) · K chicote\nL esquiva · U magia · E interagir · R poção" % ["Alta" if qualidade_alta else "Baixa", int(volume * 100)], Vector2(730, 370), 30))

func _fechar_pausa() -> void:
	pausado = false
	get_tree().paused = false
	if pausa:
		pausa.get_parent().queue_free()
		pausa = null

# ---------------- combate / efeitos ----------------
func _on_jogador_atacou(tipo: String, dano: int, alcance: float) -> void:
	# arco visual do golpe
	var arco := _sprite("res://assets/effects/efeito_corte_espada.png" if tipo == "sword" else "res://assets/effects/efeito_chicote_sagrado.png",
		jogador.global_position + Vector2(jogador.facing * (150.0 if tipo == "sword" else 260.0), -200), 35, 0.9 if tipo == "sword" else 0.62)
	arco.flip_h = jogador.facing < 0
	arco.modulate = Color(1.2, 1.1, 1.3, 0.9)
	add_child(arco)
	var tw := create_tween()
	tw.tween_property(arco, "modulate:a", 0.0, 0.22)
	tw.tween_callback(arco.queue_free)
	await get_tree().create_timer(0.1).timeout
	for d in get_tree().get_nodes_in_group("destrutiveis"):
		var ddx: float = d.global_position.x - jogador.global_position.x
		if signf(ddx) == float(jogador.facing) and absf(ddx) <= alcance + 60.0:
			particulas_impacto(d.global_position + Vector2(0, -80))
			tocar_sfx("impacto", -4.0)
			d.queue_free()
			jogador.energia = minf(jogador.energia_max, jogador.energia + 10.0)
			mensagem("Relíquia quebrada: +10 energia", 1.4)
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.morto:
			continue
		var dx: float = e.global_position.x - jogador.global_position.x
		if signf(dx) == float(jogador.facing) and absf(dx) <= alcance + 60.0 and absf(e.global_position.y - jogador.global_position.y) < 340.0:
			var critico := CombatMath.eh_critico(randf())
			var dano_final := CombatMath.dano_critico(dano) if critico else dano
			e.receber_dano(dano_final, jogador.global_position.x)  # interrompe o ataque inimigo (estado dano)
			hitstop(0.05 if critico else 0.032)
			if critico:
				mensagem("CRÍTICO! %d" % dano_final, 1.2)
			jogador.energia = minf(jogador.energia_max, jogador.energia + 4.0)

var _hitstop_ativo := false
func hitstop(dur := 0.045) -> void:
	if _hitstop_ativo:
		return
	_hitstop_ativo = true
	Engine.time_scale = 0.14
	await get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_ativo = false

func _on_parry_perfeito(de_x: float) -> void:
	hitstop(0.055)
	tremer_camera(5.0)
	var alvo = null
	var melhor := 420.0
	for e in get_tree().get_nodes_in_group("inimigos"):
		if not e.morto and not e.eh_chefe:
			var d := absf(e.global_position.x - jogador.global_position.x)
			if d < melhor and signf(e.global_position.x - jogador.global_position.x) == float(jogador.facing):
				melhor = d
				alvo = e
	if alvo:
		alvo.receber_dano(0, jogador.global_position.x)  # atordoa (estado dano), sem dano; chefe nao atordoa (design)

func lancar_magia(pos: Vector2, dir: int) -> void:
	tocar_sfx("magia", -2.0)
	_projetil(pos, dir, 26, true)

func lancar_orbe(pos: Vector2, dir: int, dano: int) -> void:
	_projetil(pos, dir, dano, false)

func _projetil(pos: Vector2, dir: int, dano: int, do_jogador: bool) -> void:
	var p := Area2D.new()
	p.position = pos
	p.set_meta("dir", dir)
	p.set_meta("dano", dano)
	p.set_meta("do_jogador", do_jogador)
	p.set_meta("vida", 1.6)
	var s := _sprite("res://assets/effects/efeito_magia_roxa.png" if do_jogador else "res://assets/effects/efeito_aura_sombria.png", Vector2.ZERO, 35, 0.85)
	s.flip_h = dir < 0
	p.add_child(s)
	var luz := PointLight2D.new()
	luz.texture = load("res://assets/props/luz_radial.png")
	luz.color = Color(1.0, 0.6, 0.3) if do_jogador else Color(0.7, 0.45, 1.0)
	luz.energy = 0.9
	luz.texture_scale = 0.9
	p.add_child(luz)
	add_child(p)
	p.add_to_group("projeteis")

func numero_dano(pos: Vector2, valor: int) -> void:
	var l := _rotulo(str(valor), pos, 40, Color(1.0, 0.85, 0.5))
	l.z_index = 50
	add_child(l)
	var tw := create_tween()
	tw.parallel().tween_property(l, "position:y", pos.y - 90.0, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)

func particulas_impacto(pos: Vector2) -> void:
	var faiscas := _sprite("res://assets/effects/efeito_sangue.png", pos, 36, 0.9)
	add_child(faiscas)
	var twf := create_tween()
	twf.tween_property(faiscas, "modulate:a", 0.0, 0.28)
	twf.tween_callback(faiscas.queue_free)
	var p := _particulas(pos, 22, Color(1.0, 0.72, 0.4), 340.0, Vector2(0, 500), 0.5, 4.0, Vector2(16, 40))
	p.one_shot = true
	p.explosiveness = 0.9
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func particulas_morte(pos: Vector2) -> void:
	var p := _particulas(pos, 70, Color(0.75, 0.72, 0.9, 0.8), 260.0, Vector2(0, -60), 1.2, 4.4, Vector2(60, 90))
	p.one_shot = true
	p.explosiveness = 0.85
	p.emitting = true
	get_tree().create_timer(1.8).timeout.connect(p.queue_free)

func poeira(pos: Vector2) -> void:
	var p := _particulas(pos + Vector2(0, -8), 16, Color(0.7, 0.68, 0.78, 0.5), 130.0, Vector2(0, -30), 0.6, 4.6, Vector2(50, 6))
	p.one_shot = true
	p.explosiveness = 0.8
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func efeito_cura(pos: Vector2) -> void:
	var p := _particulas(pos + Vector2(0, -140), 46, Color(0.65, 1.0, 0.75, 0.85), 90.0, Vector2(0, -160), 1.0, 4.2, Vector2(70, 110))
	p.one_shot = true
	p.explosiveness = 0.7
	p.emitting = true
	tocar_sfx("sino_altar", -8.0)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)

func tremer_camera(forca: float) -> void:
	shake = maxf(shake, forca)

func atualizar_barra_chefe(vida: int, vida_max: int) -> void:
	if barra_chefe:
		barra_chefe.size.x = 732.0 * clampf(float(vida) / float(vida_max), 0.0, 1.0)

func chefe_mudou_fase(fase: int) -> void:
	# transicao fluida (1,6s): sem teletransporte, arena reage, janela justa
	mensagem("O Rei dos Sepulcros desperta... fase %d se aproxima!" % fase, 2.8)
	tremer_camera(6.0)
	tocar_sfx("sino_altar", -4.0)
	var chefe = get_node_or_null("ReiDosSepulcros")
	if chefe:
		particulas_morte(chefe.global_position + Vector2(0, -260))
		_luz(chefe.global_position + Vector2(0, -300), Color(0.72, 0.5, 1.0), 1.1, 1.8)

func chefe_fase_concluida(fase: int) -> void:
	mensagem("Fase %d do Rei dos Sepulcros!" % fase, 2.2)
	tremer_camera(8.0)

func _on_inimigo_morreu(e) -> void:
	inimigos_derrotados += 1
	jogador.selo += 2 if e.eh_chefe else 1
	if e.eh_chefe:
		chefe_derrotado = true
		painel_chefe.visible = false
		barra_chefe.visible = false
		for n in get_tree().get_nodes_in_group("segmentos_chefe"):
			n.visible = false
		nome_chefe_node.visible = false
		barra_chefe_fundo.visible = false
		missao_texto.text = "Missão cumprida: o Rei dos Sepulcros caiu. Salve no altar (E)."
		mensagem("REI DOS SEPULCROS DERROTADO — a Foice Sombria é sua. Volte ao altar e salve (E).", 6.0)
		if not _video and not _teste:
			_mostrar_fim(true)
		efeito_cura(jogador.global_position)
	else:
		mensagem("Essência absorvida. Selo %d." % jogador.selo, 1.8)
	_atualizar_hud()

func _mostrar_fim(vitoria: bool) -> void:
	var camada := CanvasLayer.new()
	camada.layer = 28
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.process_mode = Node.PROCESS_MODE_ALWAYS
	camada.add_child(raiz)
	var veu := ColorRect.new()
	veu.color = Color(0.05, 0.02, 0.08, 0.78) if vitoria else Color(0.08, 0.01, 0.02, 0.82)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(veu)
	raiz.add_child(_rotulo("VITÓRIA" if vitoria else "DERROTA", Vector2(760, 300), 96,
		Color(0.95, 0.86, 0.55) if vitoria else Color(0.9, 0.3, 0.3)))
	raiz.add_child(_rotulo("A escuridão recua diante de você." if vitoria else "Você foi vencido... mas a maldição continua.",
		Vector2(640, 440), 34, Color(0.85, 0.86, 0.95)))
	var bt := Button.new()
	bt.text = "CONTINUAR"
	bt.position = Vector2(800, 560)
	bt.custom_minimum_size = Vector2(320, 84)
	bt.size = bt.custom_minimum_size
	bt.add_theme_font_size_override("font_size", 34)
	bt.pressed.connect(func() -> void: camada.queue_free())
	raiz.add_child(bt)

func _on_jogador_morreu() -> void:
	jogador.culpa += 10  # penitencia acumulada; o altar purifica
	if not _video and not _teste:
		_mostrar_fim(false)
	mensagem("A MALDIÇÃO CONTINUA... Culpa +%d. Elias desperta no altar." % 10, 4.0)
	await get_tree().create_timer(2.2).timeout
	jogador.global_position = Vector2(altar_x + 160.0, CHAO_Y)
	jogador.curar_total()
	_atualizar_hud()

# ---------------- save ----------------
func salvar() -> void:
	var ok := _save.salvar({
		"regiao": "cemiterio_real",
		"x": jogador.global_position.x, "y": jogador.global_position.y,
		"vida": jogador.vida, "vida_max": jogador.vida_max,
		"energia": jogador.energia, "pocoes": jogador.pocoes, "selo": jogador.selo,
		"arma_equipada": arma_equipada, "arma_bonus": jogador.arma_bonus,
		"habilidades": ["foice_sombria"] if chefe_derrotado else [],
		"missao": "atravessar_cemiterio",
		"inimigos_derrotados": inimigos_derrotados,
		"chefe_derrotado": chefe_derrotado, "reliquia": reliquia_pega,
		"checkpoint_x": altar_x, "culpa": jogador.culpa,
		"configuracoes": {"volume": volume, "qualidade_alta": qualidade_alta},
	})
	mensagem("Progresso salvo no altar." if ok else "Falha ao salvar (ver log).", 2.6)

func carregar() -> bool:
	var dados := _save.carregar()
	if dados.is_empty():
		return false
	jogador.global_position = Vector2(float(dados["x"]), float(dados["y"]))
	jogador.vida_max = int(dados["vida_max"])
	jogador.vida = int(dados["vida"])
	jogador.energia = float(dados["energia"])
	jogador.pocoes = int(dados["pocoes"])
	jogador.selo = int(dados["selo"])
	arma_equipada = str(dados["arma_equipada"])
	jogador.arma_bonus = int(dados["arma_bonus"])
	inimigos_derrotados = int(dados["inimigos_derrotados"])
	chefe_derrotado = bool(dados["chefe_derrotado"])
	reliquia_pega = bool(dados["reliquia"])
	altar_x = float(dados["checkpoint_x"])
	jogador.culpa = int(dados.get("culpa", 0))
	var cfg: Dictionary = dados["configuracoes"]
	volume = float(cfg["volume"])
	qualidade_alta = bool(cfg["qualidade_alta"])
	if chefe_derrotado:
		var chefe = get_node_or_null("ReiDosSepulcros")
		if chefe:
			chefe.queue_free()
	_atualizar_hud()
	return true

# ---------------- inventario / equipamentos ----------------
func _alternar_inventario() -> void:
	if inventario_aberto:
		inventario_aberto = false
		get_tree().paused = false
		if inventario:
			inventario.get_parent().queue_free()
			inventario = null
		return
	inventario_aberto = true
	get_tree().paused = true
	var camada := CanvasLayer.new()
	camada.layer = 28
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	inventario = Control.new()
	inventario.set_anchors_preset(Control.PRESET_FULL_RECT)
	inventario.process_mode = Node.PROCESS_MODE_ALWAYS
	camada.add_child(inventario)
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.02, 0.06, 0.74)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	inventario.add_child(veu)
	inventario.add_child(_painel(Vector2(560, 170), Vector2(800, 720)))
	inventario.add_child(_rotulo("INVENTÁRIO", Vector2(820, 210), 48, Color(0.95, 0.86, 0.62)))
	inventario_texto = _rotulo("", Vector2(640, 300), 31)
	inventario.add_child(inventario_texto)
	_atualizar_inventario()

func _atualizar_inventario() -> void:
	if inventario_texto == null:
		return
	var foice := "Foice Sombria (dano +9) — recompensa do Rei" if chefe_derrotado else "Foice Sombria — bloqueada (derrote o Rei dos Sepulcros)"
	inventario_texto.text = "Arma equipada: %s (bônus +%d)\n\n[1] Chicote Sagrado (alcance longo)\n[2] Espada Longa (dano +4, combo)\n[3] %s\n\nArmadura: Caçador das Cinzas (DEF 2)\nRelíquia: %s\nPoções: %d   [R] usar poção\nEssências: %d   Selo das Cinzas: %d\n\nTAB/B — fechar" % [
		arma_equipada, jogador.arma_bonus, foice,
		"Coração das Cinzas (vida máx. +20)" if reliquia_pega else "— nenhuma (há um segredo na cripta)",
		jogador.pocoes, inimigos_derrotados, jogador.selo]

func _equipar(nome: String, bonus: int) -> void:
	arma_equipada = nome
	jogador.arma_bonus = bonus
	_atualizar_inventario()
	_atualizar_hud()
	mensagem("Equipado: " + nome, 1.8)

# ---------------- fluxo ----------------
func _unhandled_input(event: InputEvent) -> void:
	if not iniciado and event is InputEventScreenTouch and event.pressed:
		_iniciar_jogo()
		return
	if not iniciado:
		if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_ENTER):
			_iniciar_jogo()
		elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_C:
			_iniciar_jogo()
			if carregar():
				mensagem("Progresso carregado.", 2.6)
		return
	if iniciado and event.is_action_pressed("inventory") and not em_dialogo:
		_alternar_inventario()
		return
	if inventario_aberto and event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_1: _equipar("Chicote Sagrado", 0)
			KEY_2: _equipar("Espada Longa", 4)
			KEY_3:
				if chefe_derrotado:
					_equipar("Foice Sombria", 9)
				else:
					mensagem("Foice Sombria bloqueada: derrote o Rei dos Sepulcros.", 2.2)
			KEY_R:
				if jogador.pocoes > 0 and jogador.vida < jogador.vida_max:
					jogador.pocoes -= 1
					jogador.vida = mini(jogador.vida_max, jogador.vida + 55)
					_atualizar_hud(); _atualizar_inventario()
		return
	if event.is_action_pressed("pause"):
		if pausado:
			_fechar_pausa()
		elif not em_dialogo:
			_mostrar_pausa()
		return
	if pausado and event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_F:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_WINDOWED)
			KEY_Q:
				qualidade_alta = not qualidade_alta
				var cinzas = get_node_or_null("Cinzas")
				if cinzas: cinzas.amount = 90 if qualidade_alta else 40
				var brasas = get_node_or_null("Brasas")
				if brasas: brasas.amount = 26 if qualidade_alta else 12
				_fechar_pausa(); _mostrar_pausa()
			KEY_LEFT:
				volume = clampf(volume - 0.1, 0.0, 1.0)
				_musica.volume_db = -13.0 + linear_to_db(maxf(volume, 0.01))
				_fechar_pausa(); _mostrar_pausa()
			KEY_RIGHT:
				volume = clampf(volume + 0.1, 0.0, 1.0)
				_musica.volume_db = -13.0 + linear_to_db(maxf(volume, 0.01))
				_fechar_pausa(); _mostrar_pausa()
			KEY_S:
				salvar(); _fechar_pausa()
		return
	if em_dialogo and (event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("attack_sword") or (event is InputEventScreenTouch and event.pressed)):
		avancar_dialogo()

func avancar_dialogo() -> void:
	if not em_dialogo:
		return
	dialogo_idx += 1
	if dialogo_idx >= dialogo_falas.size():
		em_dialogo = false
		jogador.travado = false
		dialogo.visible = false
		dialogo_texto.visible = false
	else:
		dialogo_texto.text = dialogo_falas[dialogo_idx]

func alternar_pausa_touch() -> void:
	if not iniciado or em_dialogo:
		return
	if pausado:
		_fechar_pausa()
	else:
		_mostrar_pausa()

func alternar_inventario_touch() -> void:
	if iniciado and not em_dialogo and not pausado:
		_alternar_inventario()

func ciclar_arma_touch() -> void:
	if not iniciado:
		return
	var armas := [["Chicote Sagrado", 0], ["Espada Longa", 4]]
	if chefe_derrotado:
		armas.append(["Foice Sombria", 9])
	var idx := 0
	for i in range(armas.size()):
		if armas[i][0] == arma_equipada:
			idx = (i + 1) % armas.size()
	_equipar(armas[idx][0], armas[idx][1])

func _iniciar_dialogo(falas: Array) -> void:
	em_dialogo = true
	jogador.travado = true
	dialogo_falas = falas
	dialogo_idx = 0
	dialogo.visible = true
	dialogo_texto.visible = true
	dialogo_texto.text = falas[0]

func _process(delta: float) -> void:
	_tempo += delta
	if minimapa_jogador and jogador:
		minimapa_jogador.position = Vector2(1504.0 + 368.0 * clampf(jogador.global_position.x / MUNDO_LARGURA, 0.0, 1.0), 150.0 + clampf((jogador.global_position.y - 380.0) / 520.0, 0.0, 1.0) * 82.0)
		if minimapa_chefe:
			minimapa_chefe.visible = not chefe_derrotado
	for item in _luzes_tremulantes:
		var l: PointLight2D = item[0]
		if is_instance_valid(l):
			l.energy = float(item[1]) * (0.97 + 0.03 * sin(_tempo * 5.0 + float(item[2])) + 0.015 * sin(_tempo * 9.0 + float(item[2]) * 2.0))
	for item_npc in _npcs_vivos:
		var spr: Sprite2D = item_npc[0]
		if is_instance_valid(spr):
			var esc: float = item_npc[1]
			spr.scale = Vector2(esc, esc * (1.0 + 0.01 * sin(_tempo * 2.2 + spr.position.x)))
	for corvo in _corvos:
		corvo.position.x += float(corvo.get_meta("vel")) * delta
		corvo.position.y += sin(_tempo * 2.2 + float(corvo.get_meta("fase"))) * 26.0 * delta
		if corvo.position.x > MUNDO_LARGURA + 200.0:
			corvo.position.x = -200.0
	if _msg_timer > 0.0:
		_msg_timer -= delta
		if _msg_timer <= 0.0:
			hud_msg.text = ""
	var olhar := clampf(jogador.velocity.x * 0.14, -84.0, 84.0) if jogador else 0.0
	_camera_olhar = lerpf(_camera_olhar, olhar, 1.0 - exp(-3.5 * delta))
	if shake > 0.1:
		var sx := sin(_tempo * 61.0) * shake * 0.7
		var sy := cos(_tempo * 53.0) * shake * 0.5
		camera.offset = Vector2(_camera_olhar + sx, -120.0 + sy)
		shake = lerpf(shake, 0.0, 1.0 - exp(-8.0 * delta))
	else:
		camera.offset = Vector2(_camera_olhar, -120)
	# projeteis
	for p in get_tree().get_nodes_in_group("projeteis"):
		var dir: int = p.get_meta("dir")
		p.position.x += dir * 880.0 * delta
		var vida_p: float = p.get_meta("vida") - delta
		p.set_meta("vida", vida_p)
		if vida_p <= 0.0:
			p.queue_free()
			continue
		if p.get_meta("do_jogador"):
			for e in get_tree().get_nodes_in_group("inimigos"):
				if not e.morto and p.global_position.distance_to(e.global_position + Vector2(0, -200)) < 130.0:
					e.receber_dano(int(p.get_meta("dano")), p.global_position.x)
					p.queue_free()
					break
		elif not jogador.morto and p.global_position.distance_to(jogador.global_position + Vector2(0, -190)) < 105.0:
			jogador.receber_dano(int(p.get_meta("dano")), p.global_position.x)
			p.queue_free()
	if Input.is_key_pressed(KEY_M) and not _m_pressionado:
		_m_pressionado = true
		if _mapa_aberto and is_instance_valid(_mapa_aberto):
			_mapa_aberto.queue_free()
			_mapa_aberto = null
		elif iniciado:
			_mostrar_mapa_fases()
	elif not Input.is_key_pressed(KEY_M):
		_m_pressionado = false
	if not iniciado or pausado or em_dialogo:
		if _teste:
			_rodar_teste(delta)
		if _video:
			_rodar_video(delta)
		return
	# interacoes
	if Input.is_action_just_pressed("interact"):
		var px := jogador.global_position.x
		var no_chao := jogador.global_position.y > 760.0
		if no_chao and absf(px - 820.0) < 200.0 and absf(px - 820.0) < absf(px - altar_x):
			_iniciar_dialogo([
				"Padre Matheus: Elias... o Cemitério Real guarda os reis que a Catedral condenou.",
				"Padre Matheus: O Rei dos Sepulcros desperta no extremo leste. Leve a luz das lamparinas contigo.",
				"Padre Matheus: E há uma cripta selada no coração do cemitério. Nem todo tesouro quer ser encontrado. (E avança)",
			])
		elif no_chao and absf(px - altar_x) < 240.0:
			if jogador.culpa > 0:
				mensagem("Altar: Culpa purificada (%d → 0). Penitência cumprida." % jogador.culpa, 3.0)
				jogador.culpa = 0
			jogador.curar_total()
			efeito_cura(jogador.global_position)
			tocar_sfx("sino_altar", -5.0)
			salvar()
			_atualizar_hud()
		elif no_chao and absf(px - 820.0) < 220.0:
			_iniciar_dialogo([
				"Padre Matheus: Elias... o Cemitério Real guarda os reis que a Catedral condenou.",
				"Padre Matheus: O Rei dos Sepulcros desperta no extremo leste. Leve a luz das lamparinas contigo.",
				"Padre Matheus: E há uma cripta selada no coração do cemitério. Nem todo tesouro quer ser encontrado. (E avança)",
			])
		elif no_chao and absf(px - 2620.0) < 240.0 and not reliquia_pega:
			reliquia_pega = true
			segredo_aberto = true
			jogador.vida_max += 20
			jogador.curar_total()
			mensagem("Segredo descoberto: Coração das Cinzas! Vida máxima +20.", 4.5)
			efeito_cura(jogador.global_position)
			_atualizar_hud()
	# ativacao do chefe
	if not chefe_ativado and not chefe_derrotado and jogador.global_position.x > 4780.0:
		chefe_ativado = true
		painel_chefe.visible = true
		barra_chefe.visible = true
		for n in get_tree().get_nodes_in_group("segmentos_chefe"):
			n.visible = true
		nome_chefe_node.visible = true
		barra_chefe_fundo.visible = true
		if _video:
			mensagem("Rei dos Sepulcros: Intruso... Aqui repousam os verdadeiros reis!", 2.6)
		else:
			_iniciar_dialogo(["Rei dos Sepulcros: Intruso... Aqui repousam os verdadeiros reis!"])
	if _teste:
		_rodar_teste(delta)
	if _video:
		_rodar_video(delta)

# ---------------- roteiro de video (gameplay real, velocidade normal) ----------------
func _video_teleport(x: float) -> void:
	jogador.global_position = Vector2(x, CHAO_Y)
	jogador.velocity = Vector2.ZERO
	jogador.facing = 1
	jogador.estado = "idle"
	jogador.vida = jogador.vida_max
	jogador.energia = 100.0
	camera.reset_smoothing()

func _montar_video() -> void:
	var apertar := func(acao: String) -> void: Input.action_press(acao)
	var soltar := func(acao: String) -> void: Input.action_release(acao)
	_video_eventos = [
		[1.2, func() -> void: _mostrar_mapa_fases()],
		[2.2, func() -> void:
			if _mapa_aberto and is_instance_valid(_mapa_aberto):
				_mapa_aberto.queue_free()
				_mapa_aberto = null
			_iniciar_jogo()],
		[2.6, func() -> void: apertar.call("move_right")],
		[4.3, func() -> void: apertar.call("jump")],
		[4.6, func() -> void: soltar.call("jump")],
		[5.6, func() -> void: soltar.call("move_right"); _video_teleport(1360)],
		[6.0, func() -> void: apertar.call("attack_sword")],
		[6.2, func() -> void: soltar.call("attack_sword")],
		[6.5, func() -> void: apertar.call("attack_sword")],
		[6.7, func() -> void: soltar.call("attack_sword")],
		[7.0, func() -> void: apertar.call("attack_sword")],
		[7.2, func() -> void: soltar.call("attack_sword")],
		[7.7, func() -> void: apertar.call("move_right"); apertar.call("dodge")],
		[7.9, func() -> void: soltar.call("dodge")],
		[8.4, func() -> void: soltar.call("move_right")],
		[8.7, func() -> void: apertar.call("attack_whip")],
		[8.9, func() -> void: soltar.call("attack_whip")],
		[9.4, func() -> void: apertar.call("magic")],
		[9.6, func() -> void: soltar.call("magic")],
		[10.2, func() -> void: _video_teleport(3400)],
		[10.4, func() -> void: apertar.call("move_right")],
		[11.2, func() -> void: apertar.call("jump")],
		[11.6, func() -> void: soltar.call("jump")],
		[12.9, func() -> void: soltar.call("move_right")],
		[13.5, func() -> void:
			_video_teleport(4920)
			var chefe_v = get_node_or_null("ReiDosSepulcros")
			if chefe_v:
				chefe_v.vida = 285  # perto do limiar: golpes disparam a fase 2
				atualizar_barra_chefe(chefe_v.vida, chefe_v.vida_max)
			for e in get_tree().get_nodes_in_group("inimigos"):
				if not e.eh_chefe:
					e.queue_free()],
		[13.7, func() -> void: apertar.call("move_right")],
		[14.6, func() -> void: soltar.call("move_right")],
		[14.8, func() -> void: apertar.call("attack_sword")],
		[14.9, func() -> void: soltar.call("attack_sword")],
		[15.3, func() -> void: apertar.call("attack_sword")],
		[15.4, func() -> void: soltar.call("attack_sword")],
		[15.9, func() -> void: apertar.call("move_left"); apertar.call("dodge")],
		[16.1, func() -> void: soltar.call("dodge"); soltar.call("move_left")],
		[16.6, func() -> void: apertar.call("move_right")],
		[17.1, func() -> void: soltar.call("move_right")],
		[17.2, func() -> void: jogador.vida = jogador.vida_max; _atualizar_hud()],
		[17.4, func() -> void: apertar.call("block")],
		[18.6, func() -> void: soltar.call("block")],
		[18.8, func() -> void: apertar.call("attack_sword")],
		[18.9, func() -> void: soltar.call("attack_sword")],
		[19.4, func() -> void: apertar.call("attack_whip")],
		[19.6, func() -> void: soltar.call("attack_whip")],
		[19.8, func() -> void: jogador.vida = jogador.vida_max; _atualizar_hud()],
		[20.2, func() -> void: apertar.call("magic")],
		[20.3, func() -> void: soltar.call("magic")],
		[21.0, func() -> void: apertar.call("move_right"); apertar.call("dodge")],
		[21.1, func() -> void: soltar.call("dodge")],
		[21.8, func() -> void: soltar.call("move_right")],
	]

func _rodar_video(delta: float) -> void:
	_video_t += delta
	while _video_idx < _video_eventos.size() and _video_t >= float(_video_eventos[_video_idx][0]):
		_video_eventos[_video_idx][1].call()
		_video_idx += 1
	if _video_t > 22.8:
		var chefe = get_node_or_null("ReiDosSepulcros")
		print("[VIDEO] fim t=", snappedf(_video_t, 0.1), " vida=", jogador.vida,
			" pos=", jogador.global_position,
			" vida_chefe=", chefe.vida if chefe else -1)
		get_tree().quit(0)

# ---------------- teste automatizado + capturas ----------------
func _capturar(nome: String) -> void:
	if _capturando:
		return
	_capturando = true
	var img := get_viewport().get_texture().get_image()  # sincrono: ordem dos frames = ordem do video
	img.resize(960, 540)
	img.save_png(_dir_captura + "/" + nome)
	_frames_capturados += 1
	_capturando = false
	print("[TESTE] captura ", nome, " ", img.get_size())

func _rodar_teste(delta: float) -> void:
	_teste_t += delta
	if _teste_t > 26.0:
		print("[TESTE] fim (limite) frames=", _frames_capturados, " passo=", _teste_passo, " vida=", jogador.vida)
		get_tree().quit(0)
		return
	# captura continua p/ video (a cada 0.12s)
	_captura_acc += delta
	if _teste_t > 0.5 and _frames_capturados < 220 and _captura_acc >= 0.12:
		_captura_acc = 0.0
		_capturar("frame_%03d.png" % _frames_capturados)
	if _teste_passo in [70, 71]:  # esquiva (72) atravessa de proposito
		var vivos: Array = []
		for e in get_tree().get_nodes_in_group("inimigos"):
			if not e.morto and e.get_meta("mob_teste", false) and absf(e.global_position.y - jogador.global_position.y) < 300.0:
				vivos.append(e)
				_mob_min_jogador = minf(_mob_min_jogador, absf(e.global_position.x - jogador.global_position.x))
		for i in range(vivos.size()):
			for j in range(i + 1, vivos.size()):
				_mob_min_inimigos = minf(_mob_min_inimigos, absf(vivos[i].global_position.x - vivos[j].global_position.x))
	match _teste_passo:
		0:
			if _teste_t > 0.6:
				Input.action_press("move_right")
				_teste_passo = 1
				print("[TESTE] caminhando/correndo")
		1:
			if _teste_t > 3.2:
				Input.action_press("jump")
				_teste_passo = 2
		2:
			if _teste_t > 3.45:
				Input.action_release("jump")
			if _teste_t > 4.4:
				jogador.global_position = Vector2(1360, CHAO_Y)
				camera.reset_smoothing()
				jogador.facing = 1
				Input.action_release("move_right")
				Input.action_press("attack_sword")
				_teste_passo = 3
				print("[TESTE] combate espada")
		3:
			if _teste_t > 4.6:
				Input.action_release("attack_sword")
			if _teste_t > 5.4:
				Input.action_press("attack_whip")
				_teste_passo = 4
				print("[TESTE] chicote")
		4:
			if _teste_t > 5.6:
				Input.action_release("attack_whip")
			if _teste_t > 6.4:
				Input.action_press("magic")
				_teste_passo = 5
		5:
			if _teste_t > 6.6:
				Input.action_release("magic")
			if _teste_t > 7.4:
				Input.action_press("dodge")
				_teste_passo = 6
		6:
			if _teste_t > 7.6:
				Input.action_release("dodge")
			if _teste_t > 8.0:
				# dialogo com Padre Matheus
				jogador.global_position = Vector2(820, CHAO_Y)
				camera.reset_smoothing()
				_iniciar_dialogo(["Padre Matheus: Elias... o Cemitério Real guarda os reis que a Catedral condenou.", "Padre Matheus: O Rei dos Sepulcros desperta no extremo leste."])
				print("[TESTE] dialogo")
				_teste_passo = 60
		60:
			if _teste_t > 9.2:
				em_dialogo = false; jogador.travado = false; dialogo.visible = false; dialogo_texto.visible = false
				_alternar_inventario()
				_equipar("Espada Longa", 4)
				print("[TESTE] inventario aberto, arma=", arma_equipada)
				_teste_passo = 61
		61:
			if _teste_t > 10.4:
				_alternar_inventario()
				# bloqueio + contra-ataque provados (area segura, golpe frontal simulado)
				jogador.global_position = Vector2(900, CHAO_Y)
				camera.reset_smoothing()
				jogador.facing = 1
				jogador.invulneravel = 0.0
				jogador.estado = "idle"
				jogador.velocity = Vector2.ZERO
				jogador.energia = 100.0
				Input.action_press("block")
				_teste_passo = 62
		62:
			if (_teste_t > 11.0 and jogador.is_on_floor() and jogador.bloqueando) or _teste_t > 12.6:
				var vida_antes: int = jogador.vida
				jogador.receber_dano(24, jogador.global_position.x + 120.0)
				var inimigo_teste = get_tree().get_first_node_in_group("inimigos")
				if inimigo_teste:
					inimigo_teste.estado = "prepara"
					inimigo_teste.receber_dano(10, jogador.global_position.x)
					print("[TESTE] interrupcao estado=", inimigo_teste.estado)
				print("[TESTE] bloqueando=", jogador.bloqueando, " no_chao=", jogador.is_on_floor(), " estado=", jogador.estado)
				print("[TESTE] bloqueio vida ", vida_antes, "->", jogador.vida, " janela_contra=", jogador.janela_contra)
				Input.action_release("block")
				Input.action_press("attack_sword")
				_teste_passo = 63
		63:
			if _teste_t > 11.3:
				Input.action_release("attack_sword")
			if _teste_t > 13.0:
				# --- cenario de mobilidade: grupo cercando o Elias ---
				jogador.global_position = Vector2(1900, CHAO_Y)
				camera.reset_smoothing()
				jogador.facing = 1
				jogador.vida = jogador.vida_max
				jogador.invulneravel = 30.0
				var grupo := get_tree().get_nodes_in_group("inimigos")
				var posicoes := [1720.0, 2060.0, 2210.0]
				for i in range(mini(3, grupo.size())):
					grupo[i].set_meta("mob_teste", true)
					grupo[i].global_position = Vector2(posicoes[i], CHAO_Y)
					grupo[i].estado = "persegue"
					grupo[i].cooldown_ataque = 0.6
				Input.action_press("move_right")  # corre contra o grupo
				_teste_passo = 70
				print("[MOBILIDADE] grupo cercando, correndo contra eles")
		70:
			if _teste_t > 14.6:
				Input.action_release("move_right")
				Input.action_press("attack_sword")
				_teste_passo = 71
		71:
			if _teste_t > 14.85:
				Input.action_release("attack_sword")
			if _teste_t > 15.4:
				_mob_antes_esquiva = jogador.global_position.x
				jogador.energia = 100.0
				Input.action_press("move_right")
				Input.action_press("dodge")  # esquiva atravessa o grupo
				_teste_passo = 72
		72:
			if _teste_t > 15.65:
				Input.action_release("dodge")
			if _teste_t > 16.6:
				Input.action_release("move_right")
				var dist_final := 9999.0
				for e in get_tree().get_nodes_in_group("inimigos"):
					if not e.morto:
						dist_final = minf(dist_final, absf(e.global_position.x - jogador.global_position.x))
				if _mob_min_jogador < 140.0 or _mob_min_inimigos < 150.0 or dist_final < 150.0:
					_teste_falhas += 1
					printerr("[MOBILIDADE] FALHOU separacao")
				print("[MOBILIDADE] min_jogador_inimigo=", snappedf(_mob_min_jogador, 0.1),
					" min_entre_inimigos=", snappedf(_mob_min_inimigos, 0.1),
					" esquiva_de=", snappedf(_mob_antes_esquiva, 0.1),
					" para=", snappedf(jogador.global_position.x, 0.1),
					" dist_final=", snappedf(dist_final, 0.1),
					" no_chao=", jogador.is_on_floor())
				jogador.invulneravel = 0.0
				_teste_passo = 7
				jogador.global_position = Vector2(altar_x + 60, CHAO_Y)
				salvar()
				var ok2 := carregar()
				print("[TESTE] save/load ok=", ok2)
				_teste_t = 9.4
		7:
			if _teste_t > 9.4:
				jogador.vida = jogador.vida_max
				jogador.global_position = Vector2(4960, CHAO_Y)
				camera.reset_smoothing()
				jogador.facing = 1
				_teste_passo = 8
				print("[TESTE] arena do chefe")
		8:
			if _teste_t > 10.8:
				em_dialogo = false
				jogador.travado = false
				dialogo.visible = false
				dialogo_texto.visible = false
				Input.action_press("move_right")
				_teste_passo = 9
		9:
			if _teste_t > 12.6:
				Input.action_release("move_right")
				Input.action_press("attack_whip")
				_teste_passo = 10
		10:
			if _teste_t > 12.9:
				Input.action_release("attack_whip")
			if _teste_t > 15.5:
				print("[TESTE] falhas=", _teste_falhas)
				print("[TESTE] fim frames=", _frames_capturados, " inimigos_derrotados=", inimigos_derrotados, " vida=", jogador.vida, " pos=", jogador.global_position, " fps_medio_ambiente=", Engine.get_frames_per_second())
				get_tree().quit(0)
