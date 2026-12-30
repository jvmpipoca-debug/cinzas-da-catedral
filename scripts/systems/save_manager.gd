class_name SaveManager
extends RefCounted
## Save confiável (Master 08): escrita atômica (tmp + rename), backup .bak,
## validação/clamp de todos os campos e fallback para o backup se o
## arquivo principal estiver corrompido. Sem dependência de cena.

const VERSAO_ATUAL := 2

var caminho: String

func _init(p_caminho: String = "user://cinzas_save.json") -> void:
	caminho = p_caminho

static func padrao() -> Dictionary:
	return {
		"versao": VERSAO_ATUAL, "regiao": "cemiterio_real",
		"x": 380.0, "y": 880.0, "vida": 120, "vida_max": 120,
		"energia": 100.0, "pocoes": 3, "selo": 0,
		"arma_equipada": "Chicote Sagrado", "arma_bonus": 0,
		"habilidades": [], "missao": "atravessar_cemiterio",
		"inimigos_derrotados": 0, "chefe_derrotado": false,
		"reliquia": false, "checkpoint_x": 520.0, "culpa": 0,
		"configuracoes": {"volume": 0.8, "qualidade_alta": true},
	}

static func validar(bruto: Variant) -> Dictionary:
	## Nunca confia no arquivo: tipo errado/corrompido volta ao padrão campo a campo.
	var d := padrao()
	if typeof(bruto) != TYPE_DICTIONARY:
		return d
	var b: Dictionary = bruto
	d["regiao"] = str(b.get("regiao", d["regiao"]))
	d["x"] = clampf(float(b.get("x", d["x"])), 0.0, 20000.0)
	d["y"] = clampf(float(b.get("y", d["y"])), -2000.0, 4000.0)
	d["vida_max"] = clampi(int(b.get("vida_max", 120)), 1, 9999)
	d["vida"] = clampi(int(b.get("vida", d["vida_max"])), 0, int(d["vida_max"]))
	d["energia"] = clampf(float(b.get("energia", 100.0)), 0.0, 100.0)
	d["pocoes"] = clampi(int(b.get("pocoes", 3)), 0, 99)
	d["selo"] = clampi(int(b.get("selo", 0)), 0, 99)
	d["arma_equipada"] = str(b.get("arma_equipada", d["arma_equipada"]))
	d["arma_bonus"] = clampi(int(b.get("arma_bonus", 0)), 0, 999)
	d["habilidades"] = b["habilidades"] if typeof(b.get("habilidades")) == TYPE_ARRAY else []
	d["missao"] = str(b.get("missao", d["missao"]))
	d["inimigos_derrotados"] = maxi(0, int(b.get("inimigos_derrotados", 0)))
	d["chefe_derrotado"] = bool(b.get("chefe_derrotado", false))
	d["reliquia"] = bool(b.get("reliquia", false))
	d["checkpoint_x"] = clampf(float(b.get("checkpoint_x", 520.0)), 0.0, 20000.0)
	d["culpa"] = clampi(int(b.get("culpa", 0)), 0, 999)
	if typeof(b.get("configuracoes")) == TYPE_DICTIONARY:
		var c: Dictionary = b["configuracoes"]
		d["configuracoes"] = {
			"volume": clampf(float(c.get("volume", 0.8)), 0.0, 1.0),
			"qualidade_alta": bool(c.get("qualidade_alta", true)),
		}
	return d

func salvar(dados: Dictionary) -> bool:
	var limpo := validar(dados)
	limpo["versao"] = VERSAO_ATUAL
	var tmp := caminho + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("SaveManager: não abriu %s (%s)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(limpo))
	f.close()
	if FileAccess.file_exists(caminho):
		DirAccess.copy_absolute(caminho, caminho + ".bak")
	var err := DirAccess.rename_absolute(tmp, caminho)
	if err != OK:
		push_warning("SaveManager: rename falhou (%d)" % err)
		return false
	return true

func carregar() -> Dictionary:
	## {} se não há save; dados validados se há (principal ou backup).
	for candidato in [caminho, caminho + ".bak"]:
		if FileAccess.file_exists(candidato):
			var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidato))
			if typeof(bruto) == TYPE_DICTIONARY:
				return validar(bruto)
			push_warning("SaveManager: %s corrompido, tentando backup" % candidato)
	return {}
