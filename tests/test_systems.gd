extends SceneTree
## Testes unitários/integração dos sistemas (Master 08 Fase F).
## Rodar: godot --headless --path . --script res://tests/test_systems.gd
## Exit 0 = tudo passou; imprime [TESTE-UNIT] por caso.

var _falhas := 0
var _total := 0

func _check(nome: String, cond: bool) -> void:
	_total += 1
	if cond:
		print("[TESTE-UNIT] ok ", nome)
	else:
		_falhas += 1
		printerr("[TESTE-UNIT] FALHOU ", nome)

func _init() -> void:
	_rodar.call_deferred()

func _rodar() -> void:
	# CombatMath — valores das etapas anteriores preservados
	_check("espada combo0", CombatMath.dano_espada(0, 0, false) == 16)
	_check("espada combo2+bonus", CombatMath.dano_espada(2, 4, false) == 30)
	_check("contra x1.9", CombatMath.dano_espada(0, 0, true) == 30)
	_check("chicote", CombatMath.dano_chicote(9) == 22)
	_check("bloqueio 24->3", CombatMath.dano_apos_bloqueio(24) == 3)
	_check("bloqueio minimo 1", CombatMath.dano_apos_bloqueio(4) == 1)
	_check("critico x1.8", CombatMath.dano_critico(20) == 36)
	_check("chance critico", CombatMath.eh_critico(0.14) and not CombatMath.eh_critico(0.16))

	# GameData — integridade e arquivos referenciados existem
	for tipo in GameData.INIMIGOS:
		var c: Dictionary = GameData.INIMIGOS[tipo]
		_check("inimigo %s vida>0" % tipo, int(c["vida"]) > 0)
		for f in c["frames"]:
			_check("frame existe %s" % f, ResourceLoader.exists(f))
	_check("arma foice bonus 9", int(GameData.ARMAS["Foice Sombria"]["bonus"]) == 9)
	_check("regiao piloto", GameData.REGIOES.has("cemiterio_real"))

	# SaveManager — roundtrip, validação e corrompido com fallback p/ backup
	# Caminho exclusivo por execução: nunca lê, sobrescreve ou remove o save real.
	var caminho := "user://cinzas_teste_%d.json" % Time.get_ticks_usec()
	var sm := SaveManager.new(caminho)
	_check("comeca sem save", sm.carregar().is_empty())
	_check("salvar ok", sm.salvar({"x": 1234.0, "vida": 77, "vida_max": 140, "culpa": 30,
		"arma_equipada": "Foice Sombria", "arma_bonus": 9, "chefe_derrotado": true}))
	var d := sm.carregar()
	_check("roundtrip x", float(d["x"]) == 1234.0)
	_check("roundtrip vida", int(d["vida"]) == 77 and int(d["vida_max"]) == 140)
	_check("roundtrip culpa", int(d["culpa"]) == 30)
	_check("roundtrip arma/chefe", str(d["arma_equipada"]) == "Foice Sombria" and bool(d["chefe_derrotado"]))
	_check("salvar 2 (gera .bak)", sm.salvar({"x": 2000.0, "vida": 50}))
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string("{corrompido!!!")
	f.close()
	var d2 := sm.carregar()
	_check("corrompido usa backup", float(d2.get("x", -1.0)) == 1234.0)
	var v := SaveManager.validar({"vida": 99999, "vida_max": 120, "pocoes": -5, "x": "lixo"})
	_check("validacao clamp vida", int(v["vida"]) == 120)
	_check("validacao clamp pocoes", int(v["pocoes"]) == 0)
	_check("validacao tipo errado", typeof(SaveManager.validar("nada")) == TYPE_DICTIONARY)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho + ".bak"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho + ".tmp"))
	_check("temporarios removidos", not FileAccess.file_exists(caminho) and not FileAccess.file_exists(caminho + ".bak") and not FileAccess.file_exists(caminho + ".tmp"))

	# Separacao suave (mobilidade): distancia minima e empurrao
	_check("separacao dist jogador-inimigo", Separacao.distancia_minima(80.0, 92.0) == 172.0)
	_check("separacao dist chefe", Separacao.distancia_minima(80.0, 185.0) == 265.0)
	var a := Node2D.new(); a.position = Vector2(1000, 880)
	var b := Node2D.new(); b.position = Vector2(1040, 880)
	b.set_meta("raio_presenca", 92.0)
	root.add_child(a); root.add_child(b)
	a.add_to_group("jogador"); b.add_to_group("inimigos")
	_check("separacao empurra para fora", Separacao.empurrao(a, 80.0) < 0.0)
	_check("separacao esquiva ignora", Separacao.empurrao(a, 80.0, true) == 0.0)
	b.position = Vector2(1600, 880)
	_check("separacao longe nao empurra", Separacao.empurrao(a, 80.0) == 0.0)

	print("[TESTE-UNIT] fim total=%d falhas=%d" % [_total, _falhas])
	quit(1 if _falhas > 0 else 0)
