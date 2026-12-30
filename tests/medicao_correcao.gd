extends SceneTree
## Medicao instrumentada dos defeitos (frames/jitter/boss/jogabilidade).
## Rodar: godot --headless --path . --script res://tests/medicao_correcao.gd
## Imprime [MEDICAO] ... ; exit 0 sempre (e instrumento, nao teste de aceite).

var main: Node
var jogador: CharacterBody2D

func _stats(nome: String, xs: Array) -> void:
	if xs.size() < 3:
		print("[MEDICAO] ", nome, " amostras=", xs.size())
		return
	var mn := 1e9; var mx := -1e9; var soma := 0.0
	for v in xs:
		mn = minf(mn, v); mx = maxf(mx, v); soma += v
	var media := soma / xs.size()
	var varr := 0.0
	for v in xs:
		varr += (v - media) * (v - media)
	var flips := 0; var max_delta := 0.0; var sinal_ant := 0
	for i in range(1, xs.size()):
		var d: float = xs[i] - xs[i - 1]
		max_delta = maxf(max_delta, absf(d))
		var s := 0
		if d > 0.02: s = 1
		elif d < -0.02: s = -1
		if s != 0 and sinal_ant != 0 and s != sinal_ant:
			flips += 1
		if s != 0:
			sinal_ant = s
	print("[MEDICAO] %s n=%d amplitude=%.2fpx desvio=%.2f inversoes=%d max_delta_quadro=%.2fpx" % [
		nome, xs.size(), mx - mn, sqrt(varr / xs.size()), flips, max_delta])

func _destravar() -> void:
	main.em_dialogo = false
	jogador.travado = false
	if main.dialogo: main.dialogo.visible = false
	if main.dialogo_texto: main.dialogo_texto.visible = false

func _esperar(n: int) -> void:
	for i in range(n):
		await physics_frame

func _limpar_exceto(manter: Array) -> void:
	for e in get_nodes_in_group("inimigos"):
		if e not in manter:
			e.queue_free()
	await _esperar(3)

func _init() -> void:
	_rodar.call_deferred()

func _rodar() -> void:
	seed(12345)
	main = load("res://cenas/main.tscn").instantiate()
	root.add_child(main)
	await _esperar(5)
	jogador = main.jogador
	main._iniciar_jogo()
	jogador.invulneravel = 999.0
	var inimigos := get_nodes_in_group("inimigos")
	var esq = null
	var chefe = null
	for e in inimigos:
		if e.tipo == "esqueleto" and esq == null:
			esq = e
		if e.eh_chefe:
			chefe = e

	# --- 1. contato em repouso (so separacao, IA congelada) ---
	await _limpar_exceto([esq, chefe])
	chefe.global_position = Vector2(5300, 880)
	jogador.global_position = Vector2(2900, 880); jogador.velocity = Vector2.ZERO
	esq.global_position = Vector2(3050, 880); esq.velocity = Vector2.ZERO
	var xs_j: Array = []; var xs_e: Array = []
	for i in range(240):
		esq.estado = "espera"; esq.timer = 10.0; esq.cooldown_ataque = 10.0
		await physics_frame
		if i >= 60:
			xs_j.append(jogador.global_position.x); xs_e.append(esq.global_position.x)
	_stats("contato_repouso_jogador_x", xs_j)
	_stats("contato_repouso_inimigo_x", xs_e)
	print("[MEDICAO] contato_repouso_dist_final=%.1f (minimo=%.0f)" % [
		absf(esq.global_position.x - jogador.global_position.x), 80.0 + 92.0])

	# --- 2. contato com IA perseguindo jogador parado ---
	jogador.global_position = Vector2(2900, 880); jogador.velocity = Vector2.ZERO
	esq.global_position = Vector2(3250, 880); esq.velocity = Vector2.ZERO
	esq.estado = "persegue"; esq.cooldown_ataque = 999.0
	xs_j.clear(); xs_e.clear()
	var flips_facing := 0; var facing_ant: int = esq.facing
	for i in range(360):
		esq.cooldown_ataque = 999.0
		_destravar()
		await physics_frame
		if esq.facing != facing_ant:
			flips_facing += 1; facing_ant = esq.facing
		if i >= 180:
			xs_j.append(jogador.global_position.x); xs_e.append(esq.global_position.x)
	_stats("contato_ia_jogador_x", xs_j)
	_stats("contato_ia_inimigo_x", xs_e)
	print("[MEDICAO] debug_ia jogador=", jogador.global_position, " travado=", jogador.travado, " morto=", jogador.morto, " esq=", esq.global_position, " vel=", esq.velocity, " estado=", esq.estado)
	print("[MEDICAO] contato_ia_dist_final=%.1f viradas_facing=%d estado=%s" % [
		absf(esq.global_position.x - jogador.global_position.x), flips_facing, esq.estado])

	# --- 3. chefe: modulate/facing/posicao sem e com golpes ---
	esq.queue_free()
	await _esperar(3)
	jogador.global_position = Vector2(5040, 880); jogador.velocity = Vector2.ZERO
	jogador.facing = 1
	chefe.global_position = Vector2(5300, 880); chefe.velocity = Vector2.ZERO
	chefe.estado = "persegue"; chefe.vida = chefe.vida_max; chefe.fase = 1
	var xs_b: Array = []; var mod_ant: Color = chefe.sprite.modulate
	var mudancas_mod := 0; var frames_mod_anormal := 0; var max_r := 0.0; var saltos_bruscos := 0
	flips_facing = 0; facing_ant = chefe.facing
	var tex_ant = chefe.sprite.texture; var mudancas_tex := 0
	for i in range(360):
		_destravar()
		if i in [60, 120, 180, 240, 300]:
			chefe.receber_dano(16, jogador.global_position.x)
		await physics_frame
		var m: Color = chefe.sprite.modulate
		if m != mod_ant:
			mudancas_mod += 1
			if absf(m.r - mod_ant.r) > 0.2 or absf(m.a - mod_ant.a) > 0.2:
				saltos_bruscos += 1
			mod_ant = m
		if m != Color.WHITE:
			frames_mod_anormal += 1
		max_r = maxf(max_r, m.r)
		if chefe.facing != facing_ant:
			flips_facing += 1; facing_ant = chefe.facing
		if chefe.sprite.texture != tex_ant:
			mudancas_tex += 1; tex_ant = chefe.sprite.texture
		if i >= 60:
			xs_b.append(chefe.global_position.x)
	_stats("chefe_x", xs_b)
	print("[MEDICAO] chefe mudancas_modulate=%d saltos_bruscos=%d frames_modulate!=branco=%d/360 max_r=%.2f viradas_facing=%d trocas_textura=%d estado=%s" % [
		mudancas_mod, saltos_bruscos, frames_mod_anormal, max_r, flips_facing, mudancas_tex, chefe.estado])

	# --- 3b. mudanca de fase fluida + alpha do chefe ---
	chefe.vida = 270; chefe.fase = 1; chefe.estado = "persegue"
	jogador.global_position = Vector2(5040, 880)
	chefe.receber_dano(16, jogador.global_position.x)
	var xs_t: Array = []
	var viu_transicao := false
	var alpha_min := 1.0
	for i in range(170):
		_destravar()
		await physics_frame
		xs_t.append(chefe.global_position.x)
		if chefe.estado == "transicao":
			viu_transicao = true
		alpha_min = minf(alpha_min, chefe.sprite.modulate.a)
	_stats("chefe_transicao_x", xs_t)
	print("[MEDICAO] chefe transicao_vista=%s fase_final=%d estado=%s alpha_min_modulate=%.2f" % [
		viu_transicao, chefe.fase, chefe.estado, alpha_min])

	# --- 4. corrida + camera (delta por quadro fisico) ---
	chefe.queue_free()
	await _esperar(3)
	jogador.global_position = Vector2(2850, 880); jogador.velocity = Vector2.ZERO
	jogador.invulneravel = 999.0
	await _esperar(10)
	var cam: Camera2D = main.camera
	var xs_c: Array = []; xs_j.clear()
	_destravar()
	Input.action_press("move_right")
	var f_vx100 := -1; var f_vx500 := -1
	for i in range(100):
		_destravar()
		await physics_frame
		if f_vx100 < 0 and jogador.velocity.x >= 100.0: f_vx100 = i
		if f_vx500 < 0 and jogador.velocity.x >= 500.0: f_vx500 = i
		if i >= 40:
			xs_j.append(jogador.global_position.x)
			xs_c.append(cam.get_screen_center_position().x)
	Input.action_release("move_right")
	_stats("corrida_jogador_x", xs_j)
	_stats("corrida_camera_centro_x", xs_c)
	print("[MEDICAO] debug corrida jogador=", jogador.global_position, " travado=", jogador.travado, " estado=", jogador.estado, " vel=", jogador.velocity)
	print("[MEDICAO] latencia quadros_ate_vx100=%d ate_vx500=%d vx_final=%.0f" % [f_vx100, f_vx500, jogador.velocity.x])
	var f_freio := -1
	for i in range(60):
		await physics_frame
		if f_freio < 0 and absf(jogador.velocity.x) < 30.0:
			f_freio = i
	print("[MEDICAO] freio quadros_ate_vx<30=%d dist_freio_aprox=%.0f" % [f_freio, 0.0])

	# --- 5. salto / ataque / esquiva ---
	jogador.global_position = Vector2(2900, 880); jogador.velocity = Vector2.ZERO; jogador.facing = 1
	await _esperar(10)
	var y0: float = jogador.global_position.y
	Input.action_press("jump")
	var f_salto := -1; var apex := 0.0; var ar := 0
	for i in range(120):
		await physics_frame
		if f_salto < 0 and jogador.velocity.y < 0.0: f_salto = i
		apex = maxf(apex, y0 - jogador.global_position.y)
		if not jogador.is_on_floor(): ar += 1
		if i == 20: Input.action_release("jump")
	print("[MEDICAO] salto quadros_ate_subir=%d altura=%.0fpx quadros_no_ar=%d" % [f_salto, apex, ar])
	await _esperar(15)
	jogador.energia = 100.0
	var x_antes: float = jogador.global_position.x
	Input.action_press("dodge")
	await _esperar(2)
	Input.action_release("dodge")
	await _esperar(40)
	print("[MEDICAO] esquiva distancia=%.0fpx estado=%s" % [jogador.global_position.x - x_antes, jogador.estado])
	# buffer de ataque: apertar no meio do golpe deve encadear o combo
	jogador.estado = "idle"; jogador.timer_estado = 0.0; jogador.combo = 0
	Input.action_press("attack_sword"); await _esperar(2); Input.action_release("attack_sword")
	await _esperar(10)
	Input.action_press("attack_sword"); await _esperar(2); Input.action_release("attack_sword")
	var combo_max := 0
	for i in range(50):
		await physics_frame
		combo_max = maxi(combo_max, jogador.combo)
	print("[MEDICAO] combo_buffer combo_max_apos_apertar_no_meio=%d (0=aperto perdido)" % combo_max)
	# --- 6. passagem sob plataforma baixa (encunhamento) ---
	jogador.global_position = Vector2(760, 880); jogador.velocity = Vector2.ZERO
	jogador.estado = "idle"; jogador.invulneravel = 999.0
	await _esperar(10)
	Input.action_press("move_right")
	await _esperar(150)
	Input.action_release("move_right")
	print("[MEDICAO] sob_plataforma_baixa x_final=%.0f (plataforma 890-1410; >1450 = atravessou)" % jogador.global_position.x)
	# --- 7. parallax: fatores distintos, sem salto ao mover camera ---
	var camadas := get_nodes_in_group("camadas_parallax")
	var fatores: Array = []
	for c in camadas:
		fatores.append(float(c.get_meta("fator", -1.0)))
	print("[MEDICAO] parallax camadas=", camadas.size(), " fatores=", fatores)
	jogador.global_position = Vector2(1200, 880); jogador.velocity = Vector2.ZERO
	await _esperar(10)
	var pos_ant := {}
	var salto_max := {}
	for c in camadas:
		pos_ant[c.name] = c.global_position.x
		salto_max[c.name] = 0.0
	Input.action_press("move_right")
	for i in range(180):
		await physics_frame
		for c in camadas:
			var d: float = absf(c.global_position.x - pos_ant[c.name]) if i > 30 else 0.0
			salto_max[c.name] = maxf(salto_max[c.name], d)
			pos_ant[c.name] = c.global_position.x
	Input.action_release("move_right")
	for c in camadas:
		print("[MEDICAO] parallax %s fator=%.2f salto_max_quadro=%.2fpx" % [
			c.name, float(c.get_meta("fator")), salto_max[c.name]])
	print("[MEDICAO] fim")
	quit(0)
