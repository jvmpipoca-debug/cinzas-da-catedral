extends CharacterBody2D
## Elias — controlador moderno: corrida/caminhada, salto com coyote+jump buffer,
## combos de espada, chicote de longo alcance, esquiva com i-frames, magia, pocao.
signal vida_mudou(vida: int, vida_max: int)
signal energia_mudou(energia: float, energia_max: float)
signal morreu
signal atacou(tipo: String, dano: int, alcance: float)
signal parry_perfeito(de_x: float)

const GRAVIDADE := 2200.0
const VEL_CORRIDA := 540.0
const VEL_CAMINHADA := 310.0
const FORCA_SALTO := -1080.0
const RAIO_PRESENCA := 80.0  # separacao suave: ninguem entra em ninguem
const ACEL_CHAO := 3400.0    # arranque com peso, sem deslizar (V17: resposta curta)
const FREIO_CHAO := 3800.0
const ACEL_AR := 1900.0      # controle aereo de verdade
const VIRADA := 5200.0       # virar rapido, sem patinar

var vida_max := 120
var vida := 120
var energia_max := 100.0
var energia := 100.0
var pocoes := 3
var selo := 0
var culpa := 0  # penitencia: sobe ao morrer, altar purifica (estrutura tipo Blasphemous, regra propria)
var _tempo_bloqueio := 99.0
var _parry_recarga := 0.0  # anti-pesca: janela de parry nao rearma sem parar  # tempo desde que apertou defender (janela de parry)
var facing := 1
var estado := "idle"
var timer_estado := 0.0
var combo := 0
var invulneravel := 0.0
var coyote := 0.0
var buffer_salto := 0.0
var _buffer_acao := ""        # buffer de ataque/esquiva (V17): aperto nao se perde
var _buffer_acao_t := 0.0
var morto := false
var bloqueando := false
var janela_contra := 0.0  # apos bloqueio perfeito, proximo golpe vira contra-ataque
var arma_bonus := 0  # equipamento (inventario)
var travado := false  # dialogo/titulo
var _frame := 0
var _frame_timer := 0.0
var _anim_atual := ""
var _anims := {}
var sprite: Sprite2D
var contorno: Sprite2D
var sombra: Sprite2D
var luz: PointLight2D

var _tex_cache := {}
var _energia_emitida := -1.0
var _tempo_vida := 0.0

func _tex(nome: String) -> Texture2D:
	if not _tex_cache.has(nome):
		_tex_cache[nome] = load("res://assets/limpo/" + nome)
	return _tex_cache[nome]

func _ready() -> void:
	add_to_group("jogador")
	set_meta("raio_presenca", RAIO_PRESENCA)
	collision_layer = 2  # jogador
	collision_mask = 1   # so o mundo solido; personagens separam suave (Separacao)
	floor_snap_length = 14.0
	floor_block_on_wall = false
	var col := CollisionShape2D.new()
	var forma := CapsuleShape2D.new()
	forma.radius = 34.0
	forma.height = 230.0
	col.shape = forma
	col.position = Vector2(0, -118)
	add_child(col)
	sombra = Sprite2D.new()
	sombra.texture = load("res://assets/props/luz_radial.png")
	sombra.modulate = Color(0, 0, 0, 0.62)
	sombra.scale = Vector2(0.42, 0.09)
	sombra.position = Vector2(0, -4)
	sombra.z_index = -1
	add_child(sombra)
	sprite = Sprite2D.new()
	sprite.z_index = 10
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sprite)
	# silhueta de leitura: copia escura deslocada atras (contorno) + luz propria
	contorno = Sprite2D.new()
	contorno.z_index = 9
	contorno.modulate = Color(0.02, 0.01, 0.05, 0.7)
	contorno.scale = Vector2(1.03, 1.015)
	add_child(contorno)
	luz = PointLight2D.new()
	luz.texture = load("res://assets/props/luz_radial.png")
	luz.color = Color(1.0, 0.82, 0.62)
	luz.energy = 0.4
	luz.texture_scale = 1.15
	luz.position = Vector2(0, -170)
	add_child(luz)
	# quadros recortados da prancha autorizada (img02) — ver assets/ARTES_AUTORIZADAS.md
	# quadros das imagens novas do Weverton (img6, 30/12/2026) separados em
	# tools/aplicar_imagens_novas.py; caminhada e corrida usam somente suas poses próprias.
	_anims = {
		"idle": ["elias_novo_parado.png", "elias_novo_respiracao.png"],
		"walk": ["elias_novo_caminhada.png", "elias_novo_andar_2.png", "elias_novo_caminhada2.png", "elias_novo_andar_4.png"],  # so poses de caminhada
		"run": ["elias_novo_corrida.png", "elias_novo_correr_2.png", "elias_novo_corrida2.png", "elias_novo_correr_4.png"],  # so poses de corrida
		"jump": ["elias_novo_salto.png"], "fall": ["elias_novo_queda.png"], "land": ["elias_novo_recuperacao.png"],
		"sword": ["elias_novo_ataque_espada.png", "elias_novo_combo.png", "elias_novo_finalizacao.png"],
		"whip": ["elias_novo_ataque_chicote.png"],
		"dodge": ["elias_novo_esquiva.png"], "hurt": ["elias_novo_dano.png"], "dead": ["elias_novo_morte.png"],
		"magic": ["elias_novo_ataque_especial.png"], "crouch": ["elias_novo_recuperacao.png"], "guard": ["elias_novo_bloqueio.png"],
	}
	_tocar("idle")

func _tocar(nome: String, fps: float = 8.0) -> void:
	if nome != _anim_atual:
		_anim_atual = nome
		_frame = 0
		_frame_timer = 0.0
		_aplicar_frame()
	_frame_timer += get_physics_process_delta_time()
	var intervalo := 1.0 / fps
	while _frame_timer >= intervalo:
		_frame_timer -= intervalo
		_frame = (_frame + 1) % _anims[nome].size()
		_aplicar_frame()

func _aplicar_frame() -> void:
	var nome: String = _anims[_anim_atual][mini(_frame, _anims[_anim_atual].size() - 1)]
	var t := _tex(nome)
	sprite.texture = t
	Pivos.aplicar(sprite, nome, facing)
	if contorno:
		contorno.texture = t
		contorno.offset = sprite.offset
		contorno.flip_h = sprite.flip_h

func _physics_process(delta: float) -> void:
	if morto:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		velocity.y += GRAVIDADE * delta
		move_and_slide()
		return
	invulneravel = maxf(0.0, invulneravel - delta)
	energia = minf(energia_max, energia + 7.0 * delta)
	if absf(energia - _energia_emitida) >= 0.5:  # nao emitir a cada frame fisico
		_energia_emitida = energia
		energia_mudou.emit(energia, energia_max)
	# invencivel = translucido estavel; piscar a 18Hz era lido como defeito
	# invencibilidade sem sumir: alpha=1, brilho quente suave
	sprite.modulate = Color(1.45, 1.3, 1.1, 1.0) if invulneravel > 0.0 else Color(1.28, 1.2, 1.12, 1.0)
	if is_on_floor():
		coyote = 0.12
	else:
		coyote = maxf(0.0, coyote - delta)
	buffer_salto = maxf(0.0, buffer_salto - delta)
	if Input.is_action_just_pressed("jump"):
		buffer_salto = 0.14
	timer_estado -= delta
	var dir := Input.get_axis("move_left", "move_right") if not travado else 0.0
	if dir != 0.0 and estado not in ["sword", "whip", "dodge", "hurt", "magic"]:
		facing = 1 if dir > 0.0 else -1
	janela_contra = maxf(0.0, janela_contra - delta)
	var quer_bloquear := not travado and is_on_floor() and Input.is_action_pressed("block") and estado not in ["sword", "whip", "dodge", "hurt", "magic"] and energia > 2.0
	_parry_recarga = maxf(0.0, _parry_recarga - delta)
	if quer_bloquear and not bloqueando and _parry_recarga <= 0.0:
		_tempo_bloqueio = 0.0
		_parry_recarga = 0.9
	else:
		_tempo_bloqueio += delta
	bloqueando = quer_bloquear
	if bloqueando:
		energia = maxf(0.0, energia - 9.0 * delta)
	# buffer de acao: apertar durante o golpe/esquiva guarda o aperto (V17)
	_buffer_acao_t = maxf(0.0, _buffer_acao_t - delta)
	if _buffer_acao_t <= 0.0:
		_buffer_acao = ""
	for acao in ["attack_sword", "attack_whip", "dodge", "magic"]:
		if Input.is_action_just_pressed(acao):
			_buffer_acao = acao
			_buffer_acao_t = 0.16
	# acoes
	var pode_agir := timer_estado <= 0.0 or (estado in ["sword", "whip", "land"] and timer_estado <= 0.1)
	if not travado and pode_agir and not bloqueando:
		if _buffer_acao == "attack_sword":
			_buffer_acao = ""
			_iniciar_ataque("sword")
		elif _buffer_acao == "attack_whip":
			_buffer_acao = ""
			_iniciar_ataque("whip")
		elif _buffer_acao == "dodge" and energia >= 14.0:
			_buffer_acao = ""
			energia -= 14.0
			estado = "dodge"; timer_estado = 0.34; invulneravel = maxf(invulneravel, 0.34)
			if dir != 0.0:
				facing = 1 if dir > 0.0 else -1
			velocity.x = facing * 980.0
			get_parent().tocar_sfx("chicote", -8.0)
		elif _buffer_acao == "magic" and energia >= 26.0:
			_buffer_acao = ""
			energia -= 26.0
			estado = "magic"; timer_estado = 0.45
			get_parent().lancar_magia(global_position + Vector2(facing * 90.0, -210.0), facing)
		elif Input.is_action_just_pressed("potion") and pocoes > 0 and vida < vida_max:
			pocoes -= 1
			vida = mini(vida_max, vida + 55)
			vida_mudou.emit(vida, vida_max)
			get_parent().efeito_cura(global_position)
	if buffer_salto > 0.0 and coyote > 0.0 and not travado and estado not in ["dodge", "hurt"]:
		velocity.y = FORCA_SALTO
		buffer_salto = 0.0; coyote = 0.0
		estado = "jump"
	if not is_on_floor() or velocity.y < 0.0:
		velocity.y = minf(velocity.y + GRAVIDADE * delta, 1500.0)
		if Input.is_action_just_released("jump") and velocity.y < -420.0 and estado == "jump":
			velocity.y = -420.0
	elif estado in ["jump", "fall"]:
		estado = "land"; timer_estado = 0.09  # toque no chao sem travar o passo
		get_parent().poeira(global_position)
	# movimento horizontal: peso, controle aereo, virada sem patinar
	if estado == "dodge":
		velocity.x = move_toward(velocity.x, facing * 980.0, 6000.0 * delta)
	elif bloqueando:
		velocity.x = move_toward(velocity.x, 0.0, FREIO_CHAO * delta)
	elif estado in ["sword", "whip"]:
		# golpe avanca um passo na direcao do ataque (sem atravessar o alvo)
		var avanco := facing * (210.0 if estado == "sword" else 90.0)
		velocity.x = move_toward(velocity.x, avanco, 2400.0 * delta)
	elif estado in ["magic", "hurt"]:
		velocity.x = move_toward(velocity.x, 0.0, 2200.0 * delta)
	else:
		var correndo := absf(dir) > 0.55
		var alvo := dir * (VEL_CORRIDA if correndo else VEL_CAMINHADA)
		var taxa: float
		if not is_on_floor():
			taxa = ACEL_AR if dir != 0.0 else 500.0  # no ar mantem embalo, corrige rumo
		elif dir == 0.0:
			taxa = FREIO_CHAO
		elif signf(dir) != signf(velocity.x) and absf(velocity.x) > 60.0:
			taxa = VIRADA
		else:
			taxa = ACEL_CHAO
		velocity.x = move_toward(velocity.x, alvo, taxa * delta)
	move_and_slide()
	# separacao suave: nunca ficar dentro de inimigo/chefe/NPC (esquiva atravessa)
	if estado != "dodge" and not morto:
		var emp: float = Separacao.empurrao(self, RAIO_PRESENCA, false, delta)
		if emp != 0.0 and not test_move(global_transform, Vector2(emp, 0)):
			global_position.x += emp  # separacao nunca atravessa parede
	global_position.x = clampf(global_position.x, 90.0, 5670.0)
	# animacao
	if estado in ["sword", "whip"]:
		var total := 0.34 if estado == "sword" else 0.42
		var prog := 1.0 - clampf(timer_estado / total, 0.0, 1.0)
		_anim_atual = estado
		_frame = mini(3, int(prog * 4.0))
		_aplicar_frame()
		if timer_estado <= 0.0:
			estado = "idle"
	elif estado in ["dodge", "hurt", "magic", "land"]:
		_tocar(estado if estado != "land" else "land", 10.0)
		if timer_estado <= 0.0:
			if estado == "dodge":
				velocity.x *= 0.42  # sai da esquiva sob controle
			estado = "idle"
	elif bloqueando:
		_tocar("guard", 5.0)
	elif not is_on_floor():
		_tocar("jump" if velocity.y < 60.0 else "fall")
	elif absf(velocity.x) > 380.0:
		_tocar("run", clampf(absf(velocity.x) / 42.0, 10.0, 14.0))
		_poeira_t -= delta
		if _poeira_t <= 0.0:
			_poeira_t = 0.16
			get_parent().poeira(global_position - Vector2(facing * 40.0, 0))
	elif absf(velocity.x) > 30.0:
		_tocar("walk", clampf(absf(velocity.x) / 40.0, 6.0, 10.0))
	else:
		_tocar("idle", 4.5)
	sprite.flip_h = facing < 0
	# respiracao idle sutil (escala vertical ancorada nos pes via offset)
	_tempo_vida += delta
	var respirando := _anim_atual == "idle" and is_on_floor() and not bloqueando
	var escala_y := 1.0 + 0.012 * sin(_tempo_vida * 2.6) if respirando else 1.0
	sprite.scale = Vector2(1.28, 1.28 * escala_y)  # maior em cena, leitura clara
	if contorno:
		contorno.flip_h = sprite.flip_h
		contorno.modulate.a = 0.8
		contorno.scale = Vector2(1.28 * 1.07, 1.28 * 1.04 * escala_y)

var _ultimo_golpe := -10.0
var _poeira_t := 0.0
func _iniciar_ataque(tipo: String) -> void:
	estado = tipo
	if tipo == "sword":
		if Time.get_ticks_msec() / 1000.0 - _ultimo_golpe > 1.2:
			combo = 0
		else:
			combo = (combo + 1) % 3  # 1o golpe = combo 0 (16), depois 21, finalizador 26
		_ultimo_golpe = Time.get_ticks_msec() / 1000.0
		timer_estado = 0.34
		get_parent().tocar_sfx("golpe_espada", -4.0)
		var contra := janela_contra > 0.0
		if contra:
			janela_contra = 0.0
			get_parent().mensagem("CONTRA-ATAQUE!", 1.4)
		atacou.emit("sword", CombatMath.dano_espada(combo, arma_bonus, contra), CombatMath.alcance_espada(contra))
	else:
		timer_estado = 0.42
		get_parent().tocar_sfx("chicote", -2.0)
		atacou.emit("whip", CombatMath.dano_chicote(arma_bonus), CombatMath.ALCANCE_CHICOTE)

func receber_dano(dano: int, de_x: float) -> void:
	if morto or invulneravel > 0.0:
		return
	if bloqueando and _tempo_bloqueio <= 0.18 and signf(de_x - global_position.x) == float(facing):
		# PARRY perfeito (janela curta ao apertar defender): anula o dano,
		# atordoa o atacante comum e abre contra-ataque — padrao V17/Blasphemous
		janela_contra = 1.4
		invulneravel = 0.5
		energia = minf(energia_max, energia + 18.0)
		vida_mudou.emit(vida, vida_max)
		get_parent().tocar_sfx("impacto", 2.0)
		get_parent().particulas_impacto(global_position + Vector2(facing * 90.0, -210.0))
		get_parent().mensagem("PARRY! Contra-ataque agora (⚔)", 1.6)
		parry_perfeito.emit(de_x)
		return
	if bloqueando and signf(de_x - global_position.x) == float(facing):
		# bloqueio frontal: dano quase anulado, abre janela de contra-ataque
		vida -= CombatMath.dano_apos_bloqueio(dano)
		energia = maxf(0.0, energia - 12.0)
		janela_contra = 1.1
		invulneravel = 0.35
		velocity.x = -facing * 220.0
		vida_mudou.emit(vida, vida_max)
		get_parent().tocar_sfx("impacto", -2.0)
		get_parent().particulas_impacto(global_position + Vector2(facing * 80.0, -200.0))
		get_parent().mensagem("Bloqueado! Ataque agora: CONTRA-ATAQUE (J)", 1.6)
		if vida <= 0:
			vida = 1
		return
	vida -= dano
	invulneravel = 0.85
	estado = "hurt"; timer_estado = 0.32
	velocity.x = signf(global_position.x - de_x) * 360.0
	velocity.y = -190.0
	vida_mudou.emit(vida, vida_max)
	get_parent().tocar_sfx("dano", -3.0)
	get_parent().tremer_camera(7.0)
	if vida <= 0:
		vida = 0
		morto = true
		estado = "dead"
		_tocar("dead")  # quadro de morte real da prancha, sem rotacao artificial
		morreu.emit()

func curar_total() -> void:
	vida = vida_max
	energia = energia_max
	pocoes = maxi(pocoes, 3)
	morto = false
	estado = "idle"
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	vida_mudou.emit(vida, vida_max)
