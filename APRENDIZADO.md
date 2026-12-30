# Registro de aprendizado — Cinzas da Catedral

Problemas reais apontados pelo usuário, causa raiz e padrão adotado.
Não repetir: consultar antes de cada etapa.

## 13/12/2026 — Mobilidade / overlap / densidade / solidez
- **Overlap de personagens** ("entrando um dentro do outro"): corpos físicos
  rígidos + IA perseguindo o centro exato do Elias = empilhamento.
  Padrão: personagens NÃO colidem rigidamente entre si (layers: mundo=1,
  jogador=2, inimigo=4; máscara só mundo). Separação suave por raio de
  presença (`scripts/systems/separacao.gd`): Elias 80, inimigo 92, chefe 185
  (imóvel de verdade, fator 0,08), NPC 72 imóvel. Distâncias mínimas: 172
  (Elias–inimigo), 184 (inimigo–inimigo), 265 (Elias–chefe). Separação com
  test_move (nunca atravessa parede), dy<190 (níveis não se empurram),
  correção 0,34 por corpo (sem overshoot). Alcance de ataque inimigo precisa
  ser MAIOR que a distância de separação, senão o inimigo planta fora do
  alcance e nunca ataca. Chefe com poise total; diálogo pausa inimigos.
  Esquiva ignora separação (atravessa com i-frames, sai limpa). Morto não
  bloqueia. Máx. 2 inimigos atacando ao mesmo tempo (fila espaçada).
- **Mobilidade dura**: aceleração única + aterrissagem travando + ataque
  parando o corpo. Padrão: aceleração/freio/virada/controle aéreo separados,
  coyote+jump buffer+altura variável, aterrissagem sem travar, golpe avança
  um passo, cancelamento no fim da recuperação, câmera com olhar à frente.
- **Paisagem densa demais** ("muito detalhe"): props em toda a tela competindo
  com a ação. Padrão: fundo dessaturado/escurecido atrás da ação, detalhe só
  em pontos focais espaçados (catedral, anjo, lua, altar), primeiro plano
  discreto (alpha baixo), personagens = elemento mais nítido da cena.
- **Ruído visual**: textura de plataforma era fragmento de prancha (escadas/
  ícones embutidos) e molde do minimapa tinha texto da prancha. Padrão:
  conferir a textura isolada antes de usar; fragmento de prancha nunca vira
  superfície de gameplay. Plataformas = lajes sólidas legíveis.
- **Solidez** ("deixe mais sólido"): sprites com véu semi-transparente
  residual da extração = borrado/mole. Padrão: curva de alpha firme +
  contraste/nitidez (`tools/solidificar_sprites.py`), contorno escuro de
  leitura, sombra de contato forte, pés firmes (snap de chão, faixa do piso),
  gravidade sempre que vy<0 (sem flutuar após knockback), velocidade
  terminal.
- **HUD**: texto cortado/sobreposto e teclas erradas (Z/X/C ≠ J/K/U reais).
  Padrão: conferir HUD em screenshot real; teclas do HUD = InputMap real.
- **Captura de teste**: `await frame_post_draw` embaralhava a ordem dos
  frames do vídeo; captura síncrona. Teleporte em teste exige
  `camera.reset_smoothing()`.
