extends Node2D
## Cena de teste das artes autorizadas (img01/02/03): valida importacao e
## exibicao de cada conjunto — Elias, inimigos, chefe, tileset, efeitos, UI.
const ITENS := [
	["Elias idle", "res://assets/characters/elias/elias_idle_1.png"],
	["Elias marcha", "res://assets/characters/elias/elias_marcha_5.png"],
	["Elias espada", "res://assets/characters/elias/elias_ataque_4.png"],
	["Elias chicote", "res://assets/characters/elias/elias_chicote_4.png"],
	["Esqueleto", "res://assets/enemies/esqueleto_1.png"],
	["Zumbi blindado", "res://assets/enemies/zumbi_1.png"],
	["Bruxa", "res://assets/enemies/bruxa_2.png"],
	["Lobo", "res://assets/enemies/lobo_1.png"],
	["Gargula", "res://assets/enemies/gargula_1.png"],
	["Rei dos Sepulcros", "res://assets/bosses/rei_1.png"],
	["Fera (reserva)", "res://assets/bosses/fera_1.png"],
	["Anjo monumental", "res://assets/environments/cemetery/anjo_monumental.png"],
	["Arco portal", "res://assets/tilesets/arco_portal.png"],
	["Plataforma modular", "res://assets/tilesets/plataforma_modular.png"],
	["Tumulo modular", "res://assets/tilesets/tumulo_modular.png"],
	["Vitral", "res://assets/environments/cemetery/vitral.png"],
	["Efeito corte", "res://assets/effects/slash.png"],
	["Efeito fogo", "res://assets/effects/fogo_moldes.png"],
	["Retrato", "res://assets/portraits/elias_retrato_hud.png"],
	["Logo titulo", "res://assets/interface/titulo_logo.png"],
]

func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.07, 0.07, 0.14)
	fundo.size = Vector2(1920, 1080)
	add_child(fundo)
	var titulo := Label.new()
	titulo.text = "CENA DE TESTE — ARTES AUTORIZADAS (img01/02/03)"
	titulo.position = Vector2(40, 24)
	titulo.add_theme_font_size_override("font_size", 36)
	add_child(titulo)
	var ok := 0
	for i in range(ITENS.size()):
		var tex: Texture2D = load(ITENS[i][1])
		if tex == null:
			push_error("FALHOU: " + ITENS[i][1])
			continue
		ok += 1
		var s := Sprite2D.new()
		s.texture = tex
		var escala := minf(300.0 / tex.get_height(), 340.0 / tex.get_width())
		s.scale = Vector2.ONE * escala
		s.position = Vector2(110 + (i % 8) * 235, 300 + (i / 8) * 360)
		add_child(s)
		var rotulo := Label.new()
		rotulo.text = ITENS[i][0]
		rotulo.position = s.position + Vector2(-90, 165)
		rotulo.add_theme_font_size_override("font_size", 20)
		add_child(rotulo)
	print("[CENA TESTE ARTES] ", ok, "/", ITENS.size(), " recursos carregados")
