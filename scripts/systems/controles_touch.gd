extends CanvasLayer
## Controles touch Android: botoes virtuais grandes nas bordas, sem cobrir o
## centro da acao. Movimento/combate alimentam as acoes do InputMap; pausa,
## inventario, arma e dialogo chamam metodos do jogo direto (action_press nao
## gera evento _unhandled_input — soft-lock corrigido apos auditoria).
## Visiveis no Android/touchscreen; no desktop ficam ocultos.

var _botoes: Array = []
var _acoes: Array = []

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS  # despausar pelo toque
	var mostrar := OS.has_feature("android") or DisplayServer.is_touchscreen_available()
	var defs := [
		["◀", "move_left", Vector2(60, 800), 190],
		["▶", "move_right", Vector2(280, 800), 190],
		["E", "interact", Vector2(500, 860), 130],
		["⚔", "attack_sword", Vector2(1620, 760), 210],
		["SALTO", "jump", Vector2(1400, 860), 190],
		["ESQUIVA", "dodge", Vector2(1620, 520), 170],
		["CHICOTE", "attack_whip", Vector2(1400, 620), 170],
		["DEFESA", "block", Vector2(1180, 860), 160],
		["MAGIA", "magic", Vector2(1180, 640), 150],
		["FRASCO", "potion", Vector2(60, 560), 150],
	]
	for d in defs:
		var b := _botao(d[0], d[2], d[3])
		var acao: String = d[1]
		_acoes.append(acao)
		b.button_down.connect(func() -> void:
			var pai = get_parent()
			if acao == "interact" and pai.get("em_dialogo"):
				pai.avancar_dialogo()
			else:
				Input.action_press(acao))
		b.button_up.connect(func() -> void: Input.action_release(acao))
		b.visible = mostrar
		add_child(b)
		_botoes.append(b)
	# botoes de sistema (chamada direta, funcionam em pausa/dialogo)
	var sistema := [
		["❚❚", Vector2(1760, 270), 110, "alternar_pausa_touch"],
		["MOCHILA", Vector2(60, 380), 150, "alternar_inventario_touch"],
		["ARMA", Vector2(1760, 400), 130, "ciclar_arma_touch"],
	]
	for d in sistema:
		var b := _botao(d[0], d[1], d[2])
		var metodo: String = d[3]
		b.pressed.connect(func() -> void: get_parent().call(metodo))
		b.visible = mostrar
		add_child(b)
		_botoes.append(b)

func _botao(rotulo: String, pos: Vector2, tam: int) -> Button:
	var b := Button.new()
	b.text = rotulo
	b.position = pos
	b.custom_minimum_size = Vector2(tam, tam * 0.82)
	b.size = b.custom_minimum_size
	b.focus_mode = Control.FOCUS_NONE
	b.modulate = Color(1, 1, 1, 0.62)
	b.add_theme_font_size_override("font_size", 30 if rotulo.length() > 2 else 64)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.03, 0.09, 0.55)
	estilo.border_color = Color(0.85, 0.72, 0.45, 0.8)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(28)
	b.add_theme_stylebox_override("normal", estilo)
	var estilo_press := estilo.duplicate() as StyleBoxFlat
	estilo_press.bg_color = Color(0.45, 0.12, 0.18, 0.75)
	b.add_theme_stylebox_override("pressed", estilo_press)
	b.add_theme_stylebox_override("hover", estilo)
	return b

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		for acao in _acoes:
			Input.action_release(acao)  # nenhuma acao presa ao sair/voltar ao app

func definir_visivel(v: bool) -> void:
	for b in _botoes:
		b.visible = v
