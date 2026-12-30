# CINZAS DA CATEDRAL — NEXT-GEN 2D · Relatório da Etapa 1 (piloto Cemitério Real)

Data: 13 de dezembro de 2026 · Engine: **Godot 4.8.stable.official.6b1d9928d** (oficial, godotengine.org/GitHub releases)
Linguagem: GDScript · Referência 1920×1080 com escala adaptativa (stretch canvas_items)
Plataforma inicial: PC Windows 64 bits (executável exportado); arquitetura preparada p/ Linux/Android (renderer GL Compatibility, InputMap com gamepad).

## Não é conversão da ROM
O GBA virou arquivo histórico/referência e **não foi modificado**. O jogo foi reconstruído
com arquitetura moderna (nós/cenas, física CharacterBody2D, Parallax2D, PointLight2D,
CanvasModulate, shader de névoa, partículas, save em arquivo JSON).

### Reutilizado do projeto existente
- Identidade visual: paleta lua/osso/âmbar, vinho em acentos, Elias de capa vinho,
  anjo de espada invertida, névoa luminosa, cinzas caindo.
- Arte em alta resolução do lote do usuário (sprites ~110px limpos de fundo branco,
  transparência real, ampliados 3× com Lanczos+unsharp): Elias (idle/caminhada/corrida/
  salto/queda/aterrissagem/espada/chicote/esquiva/dano/magia), lobo negro, esqueleto,
  zumbi, bruxa/cultista, Rei dos Sepulcros, Padre Matheus, efeitos (corte, fogo, orbe).
- História/universo: Cemitério Real, Padre Matheus, Rei dos Sepulcros
  ("Intruso... Aqui repousam os verdadeiros reis!"), altar, Selo, essências, poções.
- Mecânicas: chicote+espada, esquiva, magia, altar de save/cura, chefe com fases.

### Reconstruído novo
- Cenários pintados em camadas 3840×1080 (céu/lua, catedral monumental com rosácea,
  plano médio com mausoléus/anjo/árvores/grades/lápides, chão de pedra, primeiro plano),
  props (altar, lamparinas, porta da cripta, baú), iluminação dinâmica 2D, névoa por
  shader, partículas de cinzas/brasas/impacto/cura/morte, câmera suavizada com limites.
- Combate moderno: combo de espada de 3 golpes, chicote longo, esquiva com i-frames,
  magia com projétil, números de dano, reação/flash, tremor de câmera.
- IA: espera/patrulha/detecção/perseguição/ataque telegrafado/dano/morte; lobo investe,
  bruxa lança orbes, chefe com 3 fases (velocidade/cooldown/orbes duplos).
- HUD moderno, tela de título, pausa com configurações (tela cheia, qualidade de
  partículas, volume), diálogo, segredo da cripta (Coração das Cinzas, vida +20),
  save/load real em arquivo, respawn no altar.
- Áudio 100% original sintetizado por script (trilha drone+sino fúnebre+cordas em loop,
  SFX de espada/chicote/impacto/dano/magia/sino/morte). Nenhum recurso protegido copiado.

## Testes executados (evidência)
- Importação do projeto no Godot 4.8 headless: OK.
- Teste automatizado rodando o jogo de verdade (Xvfb + OpenGL llvmpipe, 1920×1080):
  script `--teste` simula corrida, salto, espada, chicote, magia, esquiva, save/load
  (ok=true), arena do chefe e combate; **0 erros de script**, saída limpa.
  Resultado: 113 frames capturados, 1 inimigo derrotado, Elias vivo (vida 25).
- Screenshots reais 1920×1080 e vídeo/GIF montados dos frames capturados do jogo
  executado (captura a cada 0,12s de jogo; vídeo a 8 fps = ~14s, 1280×720).
- Exportação Windows com templates oficiais 4.8: `CinzasDaCatedral.exe` PE32+ x86-64
  gerado com PCK embutido.
- **NÃO TESTADO**: execução no Windows real (sem máquina Windows neste ambiente),
  gamepad físico, Linux/Android exportados, desempenho em GPU real (aqui foi llvmpipe).

## Limites honestos desta entrega
- Cenário pintado proceduralmente é estilizado e mais plano que os sprites detalhados;
  é a base visual do piloto, não o teto final. Próxima passada de arte deve elevar
  textura/pintura das camadas ao nível dos personagens.
- Chefe usa 1 quadro-base (arte disponível) com telegraph/flash/fases; animações
  dedicadas de ataque do chefe e execuções/defesa/bloqueio de Elias ficam para a
  próxima etapa. Combos, esquiva, magia e habilidades básicas já funcionam.
- Uma região jogável (Cemitério Real, ~5.760px de mundo, plataformas e segredo);
  as outras sete regiões não foram iniciadas, conforme a estratégia por piloto.
- Inventário completo/mapa/missões múltiplas: estrutura preparada (HUD, save,
  progressão mínima), expansão nas próximas etapas.

## Próximos passos sugeridos
1. Julgamento do usuário no Windows (visual, controles, dificuldade).
2. Passada de arte pintada nas camadas + animações dedicadas do chefe.
3. Etapa 5 completa: mapa, inventário/equipamentos, portas por habilidade.
4. Replicar a estrutura aprovada nas demais regiões, uma a uma.
