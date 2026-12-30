# Correção — Mobilidade, separação, paisagem limpa e solidez (13/12/2026)

Feedback do usuário: personagens entrando um dentro do outro, mobilidade
abaixo do padrão metroidvania, paisagem com detalhe demais, falta de solidez.
Só Cemitério Real; GBA intacto; sistemas/balanceamento/save preservados.
Backup pré-etapa: `~/workspace/cinzas_nextgen/backup_pre_mobilidade.zip`.

## O que mudou
- **Separação suave** (`scripts/systems/separacao.gd`, novo): raios de
  presença Elias 80 / inimigo 92 / chefe 185 imóvel / NPC 72 imóvel; ninguém
  atravessa nem empilha; esquiva atravessa e sai limpa; morto não bloqueia;
  máx. 2 inimigos atacando (fila espaçada); bruxa mantém distância; inimigo
  desacelera e para na distância de combate; recuo de dano decai sem entrar
  em outros corpos. Layers: mundo 1, jogador 2, inimigo 4 (máscara só mundo).
- **Mobilidade Elias**: aceleração/freio/virada/controle aéreo próprios,
  coyote+jump buffer+altura variável mantidos, aterrissagem sem travar,
  golpe avança um passo, cancelamento no fim da recuperação, esquiva na
  direção do input, câmera com olhar à frente suave.
- **Paisagem limpa**: removida a camada de plano médio densa e ~20 props
  competindo; fundo dessaturado/escurecido; detalhe em pontos focais
  (catedral, anjo monumental, lua, altar, cruz-braseiro); primeiro plano
  discreto; lamparinas/estandartes espaçados; névoa leve; partículas
  reduzidas.
- **Ruído corrigido**: plataforma era fragmento de prancha — virou laje de
  pedra sólida com juntas/apoios; molde do minimapa com texto embutido —
  virou painel limpo; ícones de slot fragmentados removidos.
- **Solidez**: 57 sprites solidificados (alpha firme, contraste, nitidez —
  `tools/solidificar_sprites.py`), contorno de leitura no Elias, sombra de
  contato reforçada, faixa firme do piso, gravidade sem flutuação,
  velocidade terminal.
- **HUD**: sem sobreposição/corte; teclas corrigidas para as reais
  (J espada · K chicote · U magia · I bloquear · L esquiva · E interagir).

## Testes executados
- Unitários headless: **41/41** (inclui 5 novos de separação).
- Regressão jogável automatizada (Xvfb/OpenGL llvmpipe, 960×540): corrida,
  salto, espada, chicote, magia, esquiva, diálogo, inventário+equipar,
  interrupção `estado=dano`, bloqueio vida 107→104 janela_contra=1.1,
  save/load `ok=true`, arena do chefe — **0 erros de script**, 44 frames.
- Cenário de mobilidade medido (grupo cercando, Elias correndo contra eles,
  combatendo e esquivando através): distância mínima Elias–inimigo
  **152,9px** (alvo 172, transitório ao colidir), entre inimigos **166,7px**
  (alvo 184), distância final **154,5px**, esquiva de x=1860 para x=2056
  (atravessou o grupo), terminou no chão.
- **Não testados**: Windows real, gamepad físico, GPU real, Linux/Android.
  60 FPS não declarado (ambiente de renderização por software).

## Revisão independente (auditoria separada) e correções aplicadas
Uma segunda IA auditou o código sem editar e achou críticos que foram
corrigidos antes da entrega: inimigos plantados fora do alcance (alcances e
zona de plantio refeitos), chefe batendo durante diálogo (inimigos param com
Elias travado), stunlock do chefe (poise total; comuns com janela
anti-stunlock), "imóvel" cedendo (fator 0,08) e separação atravessando
parede (test_move), overlap visual residual (raios aumentados), separação
entre níveis de plataforma (dy 190), esquiva deslocando inimigos, overshoot
da correção dupla, interações sem checagem de nível, HUD/minimapa, teste
sobrescrevendo save real (agora usa save de teste) e sem asserções (agora
falha com exit 1).

## Pendente / limites
- Aprovação do Cemitério pelo usuário (gate para expandir regiões).
- Mapa completo/elevador e quadros dedicados de pesado/aéreo (herdados).
- Plataformas são lajes estilizadas limpas; arte de pedra dedicada pode
  substituí-las mantendo a mesma colisão.
