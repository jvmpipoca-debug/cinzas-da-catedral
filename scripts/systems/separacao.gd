class_name Separacao
extends RefCounted
## Separação suave entre corpos (soft collision) — correção de mobilidade.
## Personagens NÃO se atravessam nem empilham: cada corpo tem um raio de
## presença; quando dois raios se sobrepõem no mesmo nível do chão, ambos
## são empurrados para lados opostos de forma proporcional à sobreposição.
## É propositalmente suave (sem física rígida entre personagens) para não
## prender Elias em inimigos/paredes — sensação metroidvania, não empurrão.
## A esquiva ignora a separação (atravessa com i-frames e sai limpa).

## Distância mínima (centro a centro) entre dois raios de presença.
static func distancia_minima(raio_a: float, raio_b: float) -> float:
	return raio_a + raio_b

## Deslocamento horizontal (px neste frame) que `corpo` deve receber para não
## ficar dentro de nenhum outro corpo. `forca` escala a resposta; o chefe
## (raio grande, `imovel`) quase não cede — quem cede é o outro.
static func empurrao(corpo: Node2D, raio: float, ignorar: bool = false, delta: float = 1.0 / 60.0) -> float:
	if ignorar or not is_instance_valid(corpo):
		return 0.0
	if corpo.get_meta("imovel", false):
		return 0.0  # chefe/NPC plantado: quem cede e o outro, sem tremedeira
	var total := 0.0
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null:
		return 0.0
	for grupo in ["jogador", "inimigos", "corpos_estaticos"]:
		for outro in arvore.get_nodes_in_group(grupo):
			if outro == corpo or not is_instance_valid(outro):
				continue
			if outro.get("morto") == true:
				continue  # morto não bloqueia passagem
			if outro.get("estado") == "dodge":
				continue  # quem esquiva atravessa sem deslocar os outros
			var raio_outro := float(outro.get_meta("raio_presenca", 52.0))
			var dx: float = corpo.global_position.x - outro.global_position.x
			var dy: float = absf(corpo.global_position.y - outro.global_position.y)
			if dy > 190.0:  # plataforma acima/abaixo nao empurra; salto passa por cima
				continue  # níveis diferentes (plataforma acima/abaixo)
			var minimo := distancia_minima(raio, raio_outro)
			var dist := absf(dx)
			if dist >= minimo:
				continue
			# sobreposição: empurra para fora, mais forte quanto mais dentro
			var sinal := 1.0 if dx >= 0.0 else -1.0
			if dist < 1.0:
				# centros coincidentes: desempata pelo id para não travar
				sinal = 1.0 if corpo.get_instance_id() > outro.get_instance_id() else -1.0
			var sobreposicao := minimo - dist
			if sobreposicao < 2.0:
				continue  # deadband: encostado nao oscila empurra-e-volta
			var peso := 1.0
			if outro.get_meta("solido", false):
				peso = 1.25  # chefe: quem cede e o outro
			elif outro.get_meta("imovel", false):
				peso = 0.08  # NPC: presenca suave, da p/ passar espremido
			# resposta exponencial normalizada pelo delta (mesma em 30/60/120Hz),
			# sem overshoot: aproxima e assenta, nao atravessa p/ o outro lado
			var fator := 1.0 - pow(1.0 - 0.50, delta * 60.0)
			total += sinal * sobreposicao * fator * peso
	var teto := 600.0 * delta  # passo maximo por quadro: nunca teleporte
	return clampf(total, -teto, teto)
