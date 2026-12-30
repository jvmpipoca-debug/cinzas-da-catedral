# Animações — Cinzas da Catedral (Godot 4)
Elias (quadros reais recortados das pranchas autorizadas img02/05, derivados documentados):
idle 4 quadros, caminhada marcha 1–5, corrida marcha 4–9, salto, queda, aterrissagem,
espada/combo ataque 2–5, chicote 1–4, esquiva, defesa, dano, morte (quadro real),
magia/habilidade. Ataque pesado/aéreo/interação usam quadros de ataque/magia existentes
(sem inventar poses) — pendente arte dedicada. Pivô nos pés, hitbox separada do visual.
Inimigos: 1–3 quadros por tipo + telegraph (modulate), recuo, dano e morte com fade/partículas;
chefe 3 fases com barra segmentada. Arquitetura: máquina de estados em GDScript
(player.gd/enemy.gd) com janelas de ataque, i-frames de esquiva, bloqueio/contra-ataque;
AnimatedSprite2D usado na cena demo. AnimationTree não adotado: estados discretos com
quadros de prancha não ganham com blend; reavaliar com arte de quadros intermediários.
