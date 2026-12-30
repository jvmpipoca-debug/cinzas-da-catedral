extends SceneTree
## Testes da correcao (frames/boss/tremedeira/harmonizacao).
## Rodar: godot --headless --path . --script res://tests/test_correcao.gd

var _falhas := 0
var _total := 0

func _check(nome: String, cond: bool) -> void:
	_total += 1
	if cond:
		print("[TESTE-CORRECAO] ok ", nome)
	else:
		_falhas += 1
		printerr("[TESTE-CORRECAO] FALHOU ", nome)

func _init() -> void:
	_rodar.call_deferred()

func _rodar() -> void:
	# interpolacao fisica ligada (movimento suave em telas 90/120Hz)
	_check("physics_interpolation ligada",
		bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false)))
	_check("physics 60 ticks",
		int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 0)) == 60)

	# separacao: deadband, imovel plantado, teto de passo por delta
	var a := Node2D.new(); a.position = Vector2(1000, 880)
	var b := Node2D.new(); b.position = Vector2(1171, 880)  # sobreposicao 1px
	b.set_meta("raio_presenca", 92.0)
	root.add_child(a); root.add_child(b)
	a.add_to_group("jogador"); b.add_to_group("inimigos")
	_check("separacao deadband nao oscila", Separacao.empurrao(a, 80.0) == 0.0)
	b.position = Vector2(1100, 880)  # sobreposicao grande
	var emp := Separacao.empurrao(a, 80.0, false, 1.0 / 60.0)
	_check("separacao empurra p/ fora", emp < 0.0)
	_check("separacao passo <= teto delta", absf(emp) <= 600.0 / 60.0 + 0.01)
	var emp30 := Separacao.empurrao(a, 80.0, false, 1.0 / 30.0)
	_check("separacao escala com delta", absf(emp30) > absf(emp))
	a.set_meta("imovel", true)
	_check("imovel (chefe/NPC) nao cede", Separacao.empurrao(a, 80.0) == 0.0)
	a.queue_free(); b.queue_free()

	# sprites limpos + pivos de todos os quadros usados
	for tipo in GameData.INIMIGOS:
		for f in GameData.INIMIGOS[tipo]["frames"]:
			_check("frame limpo existe %s" % f, ResourceLoader.exists(f))
			_check("pivo existe %s" % f, Pivos.PIVOS.has(f.get_file()))
	for nome in ["elias_idle_2.png", "elias_marcha_1.png", "elias_marcha_8.png",
			"elias_ataque_2.png", "rei_1.png", "rei_ataque.png"]:
		_check("pivo %s" % nome, Pivos.PIVOS.has(nome))
		_check("sprite limpo %s" % nome, ResourceLoader.exists("res://assets/limpo/" + nome))
	# idle sem o quadro de outro personagem/arte (elias_idle_1)
	var fonte := FileAccess.get_file_as_string("res://scripts/player.gd")
	_check("idle sem elias_idle_1", not fonte.contains('"elias_idle_1.png"'))
	_check("marcha sem elias_marcha_9", not fonte.contains('"elias_marcha_9.png"'))
	_check("buffer de acao presente", fonte.contains("_buffer_acao"))
	_check("sem piscar invencibilidade 18Hz", not fonte.contains("invulneravel * 18"))
	var fonte_inimigo := FileAccess.get_file_as_string("res://scripts/enemy.gd")
	_check("sem modulate vermelho preso 2.2", not fonte_inimigo.contains("Color(2.2"))
	_check("flash com decaimento", fonte_inimigo.contains("_flash"))
	# fundo harmonizado existe
	for nome in ["ceu_harm.png", "catedral_harm.png", "silhuetas_harm.png",
			"chao_harm.png", "plataforma_harm.png"]:
		_check("fundo harmonizado %s" % nome,
			ResourceLoader.exists("res://assets/harmonizado/" + nome))

	# ---- medicao real de base/pivo por quadro (pixels, nao string) ----
	# Tolerancias declaradas: base do bbox a +-6px da linha do chao;
	# centroide do corpo a +-8px do centro; salto de centroide entre
	# quadros consecutivos da mesma animacao <= 8px.
	var centroides := {}
	for nome in Pivos.PIVOS:
		var img := Image.load_from_file(
			ProjectSettings.globalize_path("res://assets/limpo/" + nome))
		_check("imagem legivel %s" % nome, img != null)
		if img == null:
			continue
		var w := img.get_width()
		var h := img.get_height()
		var dados := img.get_data()
		var topo := h
		var base := 0
		for y in range(h):
			for x in range(0, w, 2):
				if dados[(y * w + x) * 4 + 3] > 40:
					topo = mini(topo, y)
					base = maxi(base, y + 1)
					break
		var oy: float = Pivos.PIVOS[nome].y
		var base_chao := oy + (float(base) - h / 2.0)
		_check("base no chao %s (%.1fpx)" % [nome, base_chao], absf(base_chao) <= 6.0)
		var r0 := int(topo + 0.55 * float(base - topo))
		var soma := 0.0
		var peso := 0.0
		for y in range(r0, base):
			for x in range(w):
				var alfa := float(dados[(y * w + x) * 4 + 3])
				soma += alfa * x
				peso += alfa
		var cx := soma / maxf(peso, 1.0) - w / 2.0
		centroides[nome] = cx
		_check("centroide centrado %s (%.1fpx)" % [nome, cx], absf(cx) <= 8.0)
	var sequencias := [
		["elias_marcha_1.png", "elias_marcha_2.png", "elias_marcha_3.png",
		 "elias_marcha_4.png", "elias_marcha_5.png", "elias_marcha_6.png",
		 "elias_marcha_7.png"],
		["elias_ataque_2.png", "elias_ataque_3.png", "elias_ataque_4.png",
		 "elias_ataque_5.png"],
		["rei_1.png", "rei_ataque.png"],
		["esqueleto_1.png", "esqueleto_2.png"],
		["zumbi_3.png", "zumbi_2.png"],
		["bruxa_1.png", "bruxa_2.png"],
	]
	for seq in sequencias:
		for i in range(1, seq.size()):
			var salto: float = absf(centroides[seq[i]] - centroides[seq[i - 1]])
			_check("salto pivo %s->%s (%.1fpx)" % [seq[i - 1], seq[i], salto],
				salto <= 8.0)

	# cena real: camadas parallax com fatores distintos + chefe solido
	var cena = load("res://cenas/main.tscn").instantiate()
	root.add_child(cena)
	await physics_frame
	await physics_frame
	var fatores := {}
	for c in get_nodes_in_group("camadas_parallax"):
		fatores[float(c.get_meta("fator", -1.0))] = true
	_check("parallax >=4 camadas fatores distintos", fatores.size() >= 4)
	var chefe = cena.get_node_or_null("ReiDosSepulcros")
	_check("chefe existe", chefe != null)
	if chefe:
		_check("alpha modulate chefe == 1", chefe.sprite.modulate.a == 1.0)
		_check("chefe tem ciclo andar (6 quadros)", chefe._frames.size() == 6)
	cena.queue_free()

	print("[TESTE-CORRECAO] fim total=%d falhas=%d" % [_total, _falhas])
	quit(1 if _falhas > 0 else 0)
