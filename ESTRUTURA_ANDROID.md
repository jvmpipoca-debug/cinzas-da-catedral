# Cinzas da Catedral — Android (migração do GBA, 29/12/2026)

Decisão do usuário: tirar do GBA e transformar num jogo que rode no Android
da melhor forma, pegando a estrutura do Blasphemous como referência.

## Limite de originalidade (obrigatório)
A referência é a ESTRUTURA e as mecânicas consagradas do gênero
(metroidvania gótico, exploração interligada com gating por habilidades,
combate pesado e preciso com combo/esquiva/parry, chefes monumentais
telegrafados, culpa/penitência como sistema, altares de descanso, NPCs e
missões, finais múltiplos). NÃO se copia enredo, personagens, nomes, textos,
arte, sprites, cenários nem música do Blasphemous ou de Castlevania.
O enredo é o do Cinzas: Elias, Valdória, Selo das Cinzas, oito regiões,
três finais (A Redenção / O Reino das Cinzas / O Abismo).

## Base técnica
- Godot 4.8, GDScript, GL Compatibility (leve para Android), paisagem,
  referência 1920×1080 escalável (stretch canvas_items/keep).
- Controles: touch (botões virtuais grandes nas bordas, sem cobrir o centro),
  gamepad e teclado pelas mesmas ações do InputMap.
- Export Android arm64-v8a (POCO X8 Pro), ícone próprio, modo imersivo.
- Qualidade ajustável (partículas) no menu de pausa; meta 60 fps no aparelho
  (não medido no aparelho — depende do teste do usuário).

## Reconciliação GBA V17 × Godot × Android
| Item | Origem | Estado |
|---|---|---|
| Mobilidade (aceleração/freio/virada/coyote/buffer/corte) | Godot mobilidade + V17 | integrado |
| Separação de corpos / fila de atacantes | Godot mobilidade | integrado |
| Combo 3 golpes + finalizador, passo do golpe | V17/Godot | integrado |
| Esquiva com i-frames, câmera com olhar à frente | V17/Godot | integrado |
| Parry janela curta + atordoa comum | V17 | integrado nesta etapa |
| Hitstop | V17 | integrado nesta etapa |
| Culpa/penitência + altar purifica | estrutura de referência, regra própria | integrado nesta etapa |
| HUD completo, minimapa, barra do chefe | Godot | integrado |
| Altar save, NPC, missão, segredo, inventário | Godot | integrado |
| Arte nova dos cenários (29/12) | gerada hoje | elementos do Cemitério integrados; demais regiões são fonte |
| 7 outras regiões, gating completo, finais | plano | NÃO implementado — piloto primeiro |

## Progressão planejada (gating)
Ruínas → Claustro (Esquiva Sombria) e Torre (Salto Duplo), em qualquer
ordem → Cemitério Real (piloto, Foice Sombria) → Catacumbas (Coração das
Cinzas) → Biblioteca (Selo Arcano) → Abismo (Ruptura Sagrada) → Salão do
Carrasco. Expansão só após o usuário julgar e aprovar o piloto.

## Histórico preservado
GBA V15–V17 e Godot antigo intactos; esta é uma cópia nova
(`~/workspace/cinzas_android/projeto/`), backup pré-migração ao lado.
