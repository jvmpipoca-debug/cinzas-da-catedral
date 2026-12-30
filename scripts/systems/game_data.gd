class_name GameData
extends RefCounted
## Dados de configuração separados da lógica (Master 08 Fase C/F).
## Adicionar inimigo/arma/região = nova entrada aqui, sem tocar nos sistemas.
## Valores idênticos aos das etapas anteriores (sem mudança de balanceamento).

const INIMIGOS := {
	"lobo": {"vida": 42, "dano": 13, "vel": 340.0, "alc": 195.0, "frames": ["res://assets/limpo/lobo_1.png", "res://assets/limpo/lobo_1.png", "res://assets/limpo/lobo_andar_1.png", "res://assets/limpo/lobo_andar_2.png", "res://assets/limpo/lobo_andar_3.png", "res://assets/limpo/lobo_andar_4.png"], "escala": 1.22},
	"esqueleto": {"vida": 66, "dano": 16, "vel": 205.0, "alc": 205.0, "frames": ["res://assets/limpo/esqueleto_1.png", "res://assets/limpo/esqueleto_2.png", "res://assets/limpo/esqueleto_andar_1.png", "res://assets/limpo/esqueleto_andar_2.png", "res://assets/limpo/esqueleto_andar_3.png", "res://assets/limpo/esqueleto_andar_4.png"], "escala": 1.22},
	"zumbi": {"vida": 84, "dano": 18, "vel": 150.0, "alc": 190.0, "frames": ["res://assets/limpo/zumbi_3.png", "res://assets/limpo/zumbi_2.png", "res://assets/limpo/zumbi_andar_1.png", "res://assets/limpo/zumbi_andar_2.png", "res://assets/limpo/zumbi_andar_3.png", "res://assets/limpo/zumbi_andar_4.png"], "escala": 1.22},
	"bruxa": {"vida": 54, "dano": 15, "vel": 175.0, "alc": 560.0, "frames": ["res://assets/limpo/bruxa_1.png", "res://assets/limpo/bruxa_2.png", "res://assets/limpo/bruxa_andar_1.png", "res://assets/limpo/bruxa_andar_2.png", "res://assets/limpo/bruxa_andar_3.png", "res://assets/limpo/bruxa_andar_4.png"], "escala": 1.22},
	"gargula": {"vida": 72, "dano": 19, "vel": 260.0, "alc": 215.0, "frames": ["res://assets/limpo/gargula_1.png", "res://assets/limpo/gargula_1.png", "res://assets/limpo/gargula_andar_1.png", "res://assets/limpo/gargula_andar_2.png", "res://assets/limpo/gargula_andar_3.png", "res://assets/limpo/gargula_andar_4.png"], "escala": 1.28},
	"rei": {"vida": 520, "dano": 26, "vel": 205.0, "alc": 320.0, "frames": ["res://assets/limpo/rei_1.png", "res://assets/limpo/rei_ataque.png", "res://assets/limpo/rei_andar_1.png", "res://assets/limpo/rei_andar_2.png", "res://assets/limpo/rei_andar_3.png", "res://assets/limpo/rei_andar_4.png"], "escala": 1.22},
}

const ARMAS := {
	"Chicote Sagrado": {"bonus": 0, "descricao": "alcance longo"},
	"Espada Longa": {"bonus": 4, "descricao": "dano +4, combo"},
	"Foice Sombria": {"bonus": 9, "descricao": "dano +9 — recompensa do Rei"},
}

# Estrutura metroidvania (referencia de qualidade: Blasphemous/Castlevania),
# enredo e nomes 100% do Cinzas. So o piloto esta implementado; o resto e plano.
const REGIOES := {
	"ruinas": {"nome": "Ruínas da Catedral", "chefe": "", "habilidade": "", "estado": "plano"},
	"claustro": {"nome": "Claustro Sombrio", "chefe": "guardiao_claustro", "habilidade": "esquiva_sombria", "estado": "plano"},
	"torre": {"nome": "Torre Profana", "chefe": "vigia_alado", "habilidade": "salto_duplo", "estado": "plano"},
	"cemiterio_real": {"nome": "Cemitério Real", "largura": 5760.0, "chao_y": 880.0,
		"chefe": "rei", "habilidade": "foice_sombria", "estado": "piloto_jogavel"},
	"catacumbas": {"nome": "Catacumbas", "chefe": "rei_dos_ossos", "habilidade": "coracao_das_cinzas", "estado": "plano"},
	"biblioteca": {"nome": "Biblioteca Proibida", "chefe": "maledictus", "habilidade": "selo_arcano", "estado": "plano"},
	"abismo": {"nome": "Abismo Infernal", "chefe": "senhor_do_abismo", "habilidade": "ruptura_sagrada", "estado": "plano"},
	"salao": {"nome": "Salão do Carrasco", "chefe": "carrasco", "habilidade": "", "estado": "plano"},
}
const FINAIS := ["A Redenção", "O Reino das Cinzas", "O Abismo"]  # plano, ligados a Culpa/escolhas

const MISSOES := {
	"atravessar_cemiterio": "atravesse o Cemitério Real e enfrente o Rei dos Sepulcros.",
}

static func inimigo(tipo: String) -> Dictionary:
	return INIMIGOS.get(tipo, INIMIGOS["lobo"])
