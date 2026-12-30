extends CharacterBody2D
## Inimigo do Cemiterio: espera/patrulha/deteccao/perseguicao/ataque/dano/morte.
signal morreu_inimigo(inimigo)

const GRAVIDADE := 2200.0
var tipo := "lobo"
var vida := 40
var vida_max := 40
var dano := 12
var velocidade := 230.0
var alcance_ataque := 150.0
var alcance_visao := 620.0
var facing := -1
var estado := "patrulha"
var timer := 0.0
var cooldown_ataque := 0.0
var poise_timer := 0.0
var origem_x := 0.0
var patrulha_raio := 260.0
var morto := false
var eh_chefe := false
var fase := 1
var _frame := 0
var _ft := 0.0
var _frames: Array = []
var sprite: Sprite2D
var contorno: Sprite2D
var _flash := 0.0  # tempo desde o golpe; envelope fade-in+decaimento
var _flash_ativo := false
var _tele := 0.0  # telegrafia suavizada (entra e sai sem salto)
var _fase_pendente := 0
var _passo := 0.0  # fase do ciclo de locomocao
var _poise_acumulado := 0  # chefe: golpes acumulam ate quebrar a postura
var _tex_cache := {}
var barra_fundo: ColorRect
var barra: ColorRect

# dados em scripts/systems/game_data.gd (Master 08)

func setup(p_tipo: String, pos: Vector2) -> void:
	tipo = p_tipo
	position = pos
	origem_x = pos.x
	var c: Dictionary = GameData.inimigo(tipo)
	vida = c["vida"]; vida_max = c["vida"]; dano = c["dano"]
	velocidade = c["vel"]; alcance_ataque = c["alc"]
	_frames = c["frames"]
	eh_chefe = tipo == "rei"
	if eh_chefe:
		alcance_visao = 980.0
		patrulha_raio = 60.0

func raio_presenca() -> float:
	return 185.0 if eh_chefe else 92.0

func _ready() -> void:
	add_to_group("inimigos")
	set_meta("raio_presenca", raio_presenca())
	if eh_chefe:
		set_meta("imovel", true)  # chefe monumental bloqueia; quem cede e o outro
		set_meta("solido", true)
	collision_layer = 4  # inimigo
	collision_mask = 1   # so o mundo solido; corpos separam suave (Separacao)
	floor_snap_length = 14.0
	floor_block_on_wall = false
	var col := CollisionShape2D.new()
	var forma := CapsuleShape2D.new()
	forma.radius = 78.0 if eh_chefe else 36.0
	forma.height = 540.0 if eh_chefe else 235.0
	col.shape = forma
	col.position = Vector2(0, -270 if eh_chefe else -118)
	add_child(col)
	var sombra := Sprite2D.new()
	sombra.texture = load("res://assets/props/luz_radial.png")
	sombra.modulate = Color(0, 0, 0, 0.68 if eh_chefe else 0.55)
	sombra.scale = Vector2(0.42, 0.08) * (1.6 if eh_chefe else 1.0)
	sombra.position = Vector2(0, -4)
	sombra.z_index = -1
	add_child(sombra)
	sprite = Sprite2D.new()
	sprite.z_index = 9
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.scale = Vector2.ONE * float(GameData.inimigo(tipo)["escala"])
	add_child(sprite)
	contorno = Sprite2D.new()
	contorno.z_index = 8
	contorno.modulate = Color(0.02, 0.01, 0.05, 0.78 if eh_chefe else 0.65)
	contorno.scale = sprite.scale * Vector2(1.07, 1.04)
	add_child(contorno)
	if eh_chefe:
		# luz de recorte (rim) + presenca monumental: nunca apagado no fundo
		var rim := PointLight2D.new()
		rim.texture = load("res://assets/props/luz_radial.png")
		rim.color = Color(1.0, 0.72, 0.5)
		rim.energy = 0.85
		rim.texture_scale = 2.0
		rim.position = Vector2(0, -300)
		rim.z_index = 11
		add_child(rim)
	_aplicar()
	if not eh_chefe:
		barra_fundo = ColorRect.new()
		barra_fundo.color = Color(0, 0, 0, 0.55)
		barra_fundo.size = Vector2(110, 9)
		barra_fundo.position = Vector2(-55, -345)
		add_child(barra_fundo)
		barra = ColorRect.new()
		barra.color = Color(0.78, 0.2, 0.24)
		barra.size = Vector2(106, 5)
		barra.position = Vector2(-53, -343)
		add_child(barra)

func _aplicar() -> void:
	# Mobilidade propria por estado: locomocao usa ciclo de 4 quadros
	# derivados por deformacao (manto/pernas/peso), ataque usa pose de
	# ataque, resto pose base. Sem arrastar imagem parada.
	var idx := 0
	if estado == "ataque":
		idx = 1
	elif estado in ["persegue", "patrulha"] and absf(velocity.x) > 24.0 and _frames.size() > 5:
		var fps_passo := 4.6 if eh_chefe else clampf(absf(velocity.x) / 34.0, 5.0, 9.0)
		_passo += get_physics_process_delta_time() * fps_passo
		idx = 2 + int(_passo) % 4
	var caminho: String = _frames[idx]
	if not _tex_cache.has(caminho):
		_tex_cache[caminho] = load(caminho)
	var t: Texture2D = _tex_cache[caminho]
	if sprite.texture != t:
		sprite.texture = t
		contorno.texture = t
	Pivos.aplicar(sprite, caminho, facing)
	contorno.offset = sprite.offset
	contorno.flip_h = sprite.flip_h

func _mover_para(alvo_vx: float, delta: float, taxa := 1500.0) -> void:
	var t := taxa * (0.55 if eh_chefe else 1.0)  # chefe: peso, arranca/freia devagar
	velocity.x = move_toward(velocity.x, alvo_vx, t * delta)

func _vaga_de_ataque() -> bool:
	# no maximo 2 inimigos atacando ao mesmo tempo: o resto espera na fila,
	# espaçado, em vez de empilhar dentro do Elias e uns dos outros
	if eh_chefe:
		return true
	var ativos := 0
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e != self and not e.morto and e.estado in ["prepara", "ataque"]:
			ativos += 1
	return ativos < 2

func _physics_process(delta: float) -> void:
	if morto:
		return
	var jogador: Node2D = get_tree().get_first_node_in_group("jogador")
	timer -= delta
	cooldown_ataque = maxf(0.0, cooldown_ataque - delta)
	poise_timer = maxf(0.0, poise_timer - delta)
	if not is_on_floor() or velocity.y < 0.0:
		velocity.y = minf(velocity.y + GRAVIDADE * delta, 1500.0)
	if jogador == null or jogador.morto:
		velocity.x = 0.0
		move_and_slide()
		return
	if jogador.travado:
		_mover_para(0.0, delta, 1800.0)
		move_and_slide()
		return  # dialogo: ninguem bate em quem nao pode reagir
	var dx: float = jogador.global_position.x - global_position.x
	var dy: float = absf(jogador.global_position.y - global_position.y)
	var dist := absf(dx)
	match estado:
		"transicao":
			# mudanca de fase fluida: freia no lugar, postura de ataque,
			# invulneravel (janela declarada), posicao continua
			_mover_para(0.0, delta, 900.0)
			if timer <= 0.0:
				fase = _fase_pendente
				estado = "persegue"
				cooldown_ataque = 0.7
				get_parent().chefe_fase_concluida(fase)
		"patrulha", "espera":
			if dist < alcance_visao and dy < 330.0:
				estado = "persegue"
			else:
				if estado == "patrulha":
					_mover_para(facing * velocidade * 0.38, delta, 900.0)
					if absf(global_position.x - origem_x) > patrulha_raio:
						facing = -facing
						estado = "espera"; timer = 1.1
				else:
					_mover_para(0.0, delta, 1200.0)
					if timer <= 0.0:
						estado = "patrulha"
		"persegue":
			if absf(dx) > 28.0:  # histerese: nao vira de costas a cada quadro
				facing = 1 if dx > 0.0 else -1
			# distancia de combate: nunca menor que a separacao dos corpos
			var dist_combate := maxf(alcance_ataque * 0.88, raio_presenca() + 82.0)
			if tipo == "bruxa":
				dist_combate = 470.0  # conjuradora mantem distancia
			# chefe fases 2/3: o orbe exige |dx| > 420 em _executar_ataque,
			# logo o gatilho precisa alcancar alem do alcance corpo a corpo
			# (320); sem isto, a distancia ele so perseguia e nunca conjurava
			var alcance_gatilho := 760.0 if eh_chefe and fase >= 2 else alcance_ataque
			if dist > alcance_visao * 1.7:
				estado = "patrulha"
			elif dist <= alcance_gatilho and dy < 300.0 and cooldown_ataque <= 0.0 and _vaga_de_ataque():
				estado = "prepara"; timer = 0.42 if not eh_chefe else 0.34
			elif dist < dist_combate - 46.0 and dy < 300.0:
				# perto demais (ou sem vaga na fila): recua/espera espacado
				_mover_para(-facing * velocidade * 0.55, delta)
			elif dist <= dist_combate + 34.0 and dy < 300.0 and (cooldown_ataque > 0.0 or not _vaga_de_ataque() or dist <= alcance_ataque):
				_mover_para(0.0, delta, 1800.0)  # plantado na banda de combate
			else:
				var vel := velocidade * (1.35 if eh_chefe and fase == 3 else 1.0)
				# desacelera ao se aproximar: chega e para, nao entra no Elias
				var folga := clampf((dist - dist_combate) / 260.0, 0.25, 1.0)
				_mover_para(facing * vel * folga, delta)
				if tipo == "lobo" and dist < 430.0 and dist > 240.0 and is_on_floor() and randf() < 0.006:
					velocity.y = -640.0  # investida do lobo
		"prepara":
			_mover_para(0.0, delta, 2600.0)
			if timer <= 0.0:
				estado = "ataque"; timer = 0.3
				_executar_ataque(jogador, dx, dy)
		"ataque":
			_mover_para(facing * (340.0 if eh_chefe else 220.0), delta, 2600.0)
			if timer <= 0.0:
				estado = "persegue"
				cooldown_ataque = 0.85 if not eh_chefe else (0.95 - fase * 0.18)
		"dano":
			_mover_para(0.0, delta, 1400.0)  # recuo decai, sem entrar em outros corpos
			if timer <= 0.0:
				estado = "persegue"
	move_and_slide()
	if not morto:
		var emp: float = Separacao.empurrao(self, raio_presenca(), false, delta)
		if emp != 0.0 and not test_move(global_transform, Vector2(emp, 0)):
			global_position.x += emp
		# comuns nao invadem a arena do chefe (leitura da luta)
		global_position.x = clampf(global_position.x, 90.0, 5670.0 if eh_chefe else 4720.0)
	# modulate central: telegrafia ambar com fade-in + flash fade-in/decaimento
	# (nenhum salto instantaneo de cor: onset em ~3 quadros, saida em ~8)
	var alvo_tele := 0.0
	if estado == "prepara":
		var total_prep := 0.34 if eh_chefe else 0.42
		var prog := clampf(1.0 - timer / total_prep, 0.0, 1.0)
		alvo_tele = prog * prog
	_tele = move_toward(_tele, alvo_tele, delta / 0.07)
	var base := Color(1.22, 1.14, 1.06) if eh_chefe else Color(1.24, 1.18, 1.12)
	base = base.lerp(Color(1.32, 1.1, 0.8), _tele)
	base.a = 1.0
	if _flash_ativo:
		_flash += delta
		var k := 0.0
		if _flash < 0.05:
			k = _flash / 0.05
		elif _flash < 0.19:
			k = 1.0 - (_flash - 0.05) / 0.14
		else:
			_flash_ativo = false
		base = base.lerp(Color(1.65, 0.72, 0.72), k * 0.9)
	if estado == "transicao":
		var prog_t := clampf(1.0 - timer / 1.6, 0.0, 1.0)
		var pulso := sin(prog_t * PI)
		base = base.lerp(Color(1.25, 0.85, 1.45), pulso * 0.75)
		var esc := float(GameData.inimigo(tipo)["escala"]) * (1.0 + 0.045 * pulso)
		sprite.scale = Vector2.ONE * esc
		contorno.scale = sprite.scale * Vector2(1.07, 1.04)
	elif eh_chefe:
		sprite.scale = Vector2.ONE * float(GameData.inimigo(tipo)["escala"])
		contorno.scale = sprite.scale * Vector2(1.07, 1.04)
	sprite.modulate = base
	_aplicar()
	if barra:
		barra.size.x = 106.0 * clampf(float(vida) / float(vida_max), 0.0, 1.0)
		barra_fundo.visible = vida < vida_max
		barra.visible = vida < vida_max

func _executar_ataque(jogador: Node2D, dx: float, dy: float) -> void:
	if eh_chefe and fase >= 2 and absf(dx) > 420.0:
		# ataque variado a distancia nas fases 2/3: orbe sombrio telegrafado
		get_parent().lancar_orbe(global_position + Vector2(facing * 90.0, -330.0), facing, dano)
		get_parent().tocar_sfx("magia", -5.0)
		return
	if tipo == "bruxa":
		get_parent().lancar_orbe(global_position + Vector2(facing * 70.0, -250.0), facing, dano)
		get_parent().tocar_sfx("magia", -6.0)
		return
	if eh_chefe and fase >= 2 and randf() < 0.45:
		# onda de ossos / invocacao de chama roxa dos dois lados
		get_parent().lancar_orbe(global_position + Vector2(-120, -300), -1, dano - 6)
		get_parent().lancar_orbe(global_position + Vector2(120, -300), 1, dano - 6)
		get_parent().tremer_camera(9.0)
		return
	velocity.x = facing * (620.0 if tipo == "lobo" else 300.0)
	if absf(dx) <= alcance_ataque + 55.0 and dy < 310.0:
		jogador.receber_dano(dano, global_position.x)

func receber_dano(dano_recebido: int, de_x: float) -> void:
	if morto or estado == "transicao":
		return  # janela de transicao: chefe invulneravel, jogador livre
	vida -= dano_recebido
	if not eh_chefe and poise_timer <= 0.0:
		estado = "dano"; timer = 0.26
		poise_timer = 0.95  # sem stunlock: entre interrupcoes ele age
	elif eh_chefe:
		# reacao controlada: acumula golpes; ao quebrar a postura, interrompe
		# o ataque e entra em recuperacao breve (ameaca preservada)
		_poise_acumulado += dano_recebido
		if _poise_acumulado >= 90 and estado != "dano":
			_poise_acumulado = 0
			estado = "dano"; timer = 0.55
			cooldown_ataque = 0.6
	_flash = 0.0
	_flash_ativo = true  # envelope suave em _physics_process
	velocity.x = signf(global_position.x - de_x) * (120.0 if eh_chefe else 330.0)
	get_parent().numero_dano(global_position + Vector2(0, -360), dano_recebido)
	get_parent().particulas_impacto(global_position + Vector2(0, -200))
	get_parent().tocar_sfx("impacto", -4.0)
	if eh_chefe:
		get_parent().atualizar_barra_chefe(vida, vida_max)
		var nova_fase := 1
		if vida <= vida_max / 4:
			nova_fase = 3
		elif vida <= vida_max / 2:
			nova_fase = 2
		if vida > 0 and nova_fase != fase and estado != "transicao":  # golpe fatal nao anuncia fase nova
			_fase_pendente = nova_fase
			estado = "transicao"
			timer = 1.6
			get_parent().chefe_mudou_fase(nova_fase)
	if vida <= 0:
		morto = true
		collision_layer = 0
		collision_mask = 0  # corpo caido nao bloqueia a passagem
		get_parent().tocar_sfx("morte_inimigo", -3.0)
		get_parent().particulas_morte(global_position + Vector2(0, -180))
		morreu_inimigo.emit(self)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate:a", 0.0, 0.7)
		tw.tween_callback(queue_free)
