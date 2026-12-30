class_name CombatMath
extends RefCounted
## Matemática de combate pura (sem cena/animação) — testável isolada.
## Regras preservadas da Evolução/Artes: combo, contra-ataque ×1.9,
## bloqueio frontal reduz a 1/8 (mín. 1), crítico 15% ×1.8 (aplicado em main).

const DANO_ESPADA_BASE := 16
const DANO_ESPADA_POR_COMBO := 5
const DANO_CHICOTE_BASE := 13
const MULT_CONTRA := 1.9
const MULT_CRITICO := 1.8
const CHANCE_CRITICO := 0.15
const ALCANCE_ESPADA := 215.0
const ALCANCE_ESPADA_CONTRA := 240.0
const ALCANCE_CHICOTE := 390.0

static func dano_espada(combo: int, arma_bonus: int, contra: bool) -> int:
	var base := DANO_ESPADA_BASE + clampi(combo, 0, 2) * DANO_ESPADA_POR_COMBO + arma_bonus
	return int(base * (MULT_CONTRA if contra else 1.0))

static func dano_chicote(arma_bonus: int) -> int:
	return DANO_CHICOTE_BASE + arma_bonus

static func alcance_espada(contra: bool) -> float:
	return ALCANCE_ESPADA_CONTRA if contra else ALCANCE_ESPADA

static func dano_apos_bloqueio(dano: int) -> int:
	return maxi(1, dano / 8)

static func dano_critico(dano: int) -> int:
	return int(dano * MULT_CRITICO)

static func eh_critico(rolagem: float) -> bool:
	return rolagem < CHANCE_CRITICO
