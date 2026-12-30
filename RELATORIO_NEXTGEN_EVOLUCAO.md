# CINZAS DA CATEDRAL — NEXT-GEN · Etapa de Evolução Artística, Gráfica e de Jogabilidade

Godot 4.8.stable.official.6b1d9928d, GDScript, Windows x86-64. Só Cemitério Real;
outras sete regiões não iniciadas; GBA V11/V12 intactos. Backup pré-evolução:
`~/workspace/cinzas_nextgen/backup_pre_evolucao.zip`. Referências do usuário
(Blasphemous/Castlevania/Van Helsing e lotes de 13/12) usadas só como direção de
atmosfera/composição/escala — nenhum recurso protegido copiado; identidade
própria lua/osso/âmbar, vinho em acentos, capa vinho, anjo de espada invertida.

## O que evoluiu (Comandos 01–08 dentro da etapa)
1. **Qualidade visual**: camadas repintadas com textura — ruído fractal de valor,
   fiadas de cantaria com bisel/sombra por bloco, speckle, rachaduras, musgo,
   hera; catedral com torres/contrafortes/arcos botantes, vitrais com traçaria e
   vidros variados, rosácea com traçaria; anjo modelado com asas em 3 camadas de
   penas e manto com dobras; estátuas encapuzadas; árvores retorcidas com corvos
   pousados; grades com pontas e urnas; lápides com inscrições; portal monumental
   de entrada; estandartes vinho bordados; velas; reflexo de piso molhado;
   névoa luminosa no horizonte; 4 planos com parallax real.
2. **Elias**: realce moldado dos sprites (saturação/contraste/unsharp), animações
   idle/caminhada/corrida/salto/queda/aterrissagem/espada/chicote/esquiva/defesa/
   dano/magia integradas (folha de animações na entrega); hitbox separada do visual.
3. **Combate avançado**: combo de espada ×3, chicote longo, esquiva com i-frames,
   **bloqueio frontal** (dano 24→3 provado em teste) abrindo **contra-ataque**
   (×1,9), **crítico** 15% ×1,8, **interrupção** de ataque inimigo ao acertar,
   magia com energia, poção, números de dano, partículas de impacto, SFX.
4. **IA/chefe**: espera/patrulha/detecção/perseguição/telegraph/ataque/dano com
   recuo/morte animada; categorias distintas (lobo investe, bruxa lança orbes);
   Rei dos Sepulcros **monumental** (escala 1,5), 3 fases, onda de chamas roxas,
   barra segmentada nomeada ornamental.
5. **World design**: plataformas em camadas, caminho alternativo elevado, cripta
   secreta com relíquia (Coração das Cinzas), altar de save, NPC Padre Matheus
   com diálogo e missão, fileira de figuras encapuzadas, portal de entrada.
6. **Iluminação/VFX**: luz quente tremulante de lamparinas/velas × lua fria,
   névoa por shader, cinzas, brasas, fumaça, poeira, reflexo molhado, corvos em
   voo; qualidade ajustável na pausa (partículas alta/baixa).
7. **UI/HUD**: HUD ornamental dourado com retrato, vida/energia, poções/Selo/
   essências, diário de missão, **inventário funcional** (TAB: equipar Chicote/
   Espada/Foice desbloqueável, armadura, relíquia, poção), diálogo, pausa com
   configurações (tela cheia, qualidade, volume, salvar), título com continuar.
8. **Performance/QC**: importação e export oficiais, teste automatizado rodando o
   jogo (Xvfb/OpenGL llvmpipe) em 1280×720 — entrada, corrida, salto, espada,
   chicote, magia, esquiva, diálogo, inventário+equipar, interrupção, bloqueio+
   contra-ataque, save/load `ok=true`, arena do chefe — **0 erros de script**,
   76 frames capturados a cada 0,2s de jogo; vídeo 15,4s a 5fps dos frames reais.
   Resolução de referência 1920×1080 com escala adaptativa (testado também em
   1600×900 na Etapa 1). **NÃO TESTADO**: Windows real, gamepad físico, GPU real,
   exports Linux/Android.

## Controles
A/D ou setas mover · ESPAÇO/W saltar · J espada (combo) · K chicote · L/Shift
esquiva · **I bloquear** (ataque logo após = contra-ataque) · U magia · E
interagir (altar/NPC/cripta) · R poção · **TAB/B inventário** (1/2/3 equipar) ·
ESC/P pausa. Gamepad mapeado no InputMap (não testado com hardware).

## Limites honestos
Cenário ainda é pintura procedural texturizada — bem acima do plano vetorial da
Etapa 1, mas abaixo de arte pintada à mão dedicada; chefe usa 1 quadro-base com
telegraph/fases; defesa usa poses existentes; mapa/diário são a missão no HUD +
inventário (mapa explorável completo fica para etapa futura); elevador não há no
piloto (plataformas/atalho elevado cumprem o papel). Aprovação do Cemitério é do
usuário jogando no Windows; só depois expandir às outras sete regiões.

## Integração visual — imagem base oficial (13/12, 03:53)
Base: `user/media_library/image/fa/faadcb46...jpg` (cena do próprio Cinzas).
Aproveitado como direção/composição, sem esticar a imagem como fundo e sem usar
os personagens dela como sprites: ponte de pedra com arcos sob o caminho, anjo
monumental, catedral com rosácea/vitrais sob lua cheia, estandarte vinho, velas/
braseiro, corvos, paleta azul-frio × âmbar. HUD reconstruída como interface real
atualizável nos moldes da referência: retrato + barras vermelha/azul, frascos,
título e **minimapa funcional** (salas, altar, chefe, posição do jogador em
tempo real) no topo direito, itens 1–3 e habilidades Z/X/C nos cantos inferiores.
Estrutura de pastas mantida (assets/{sprites,backgrounds,props,shaders,audio},
cenas/, scripts/) por já ser modular; equivalência: characters/enemies=sprites,
environments/backgrounds=backgrounds+props, ui=HUD em scripts/main.gd.
Pendente: recorte fotográfico de elementos da imagem base (optou-se por
reconstrução texturizada para manter consistência e parallax); ícones desenhados
dos slots (hoje texto ornamental).
