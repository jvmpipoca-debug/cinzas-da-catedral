# RELATÓRIO MASTER 08 — Reengenharia, Tecnologia e Excelência
Cemitério Real (piloto) · Godot 4.8 · Windows x64 · GBA intacto · outras regiões não expandidas.
Backup pré-etapa: `~/workspace/cinzas_nextgen/backup_pre_master08.zip` (96.199.882 bytes).

## Fase A — Auditoria (antes de modificar)
- 654 arquivos, 5 scripts GD (1.658 linhas), 296 PNGs (94 MB assets), 4 cenas/recursos.
- Maior script: `main.gd` 1.077 linhas/45 funções (mundo+HUD+fluxo+teste) — principal dívida.
- Acoplamento: `get_parent()` 12× em player e 12× em enemy (chamadas ao main sem interface).
- `load()` repetido por frame de animação (cache do Godot mitiga, mas sem cache local);
  sinal `energia_mudou` emitido a cada frame físico.
- Save v1 frágil: escrita direta sem backup/validação; faltavam energia/arma/config/checkpoint.
- Dados de inimigos embutidos em `enemy.gd`; matemática de combate espalhada player/main.
- 40 grupos de PNGs duplicados por conteúdo = aliases intencionais da organização
  (ex.: `backgrounds/` × `backgrounds/cemetery/`) — mantidos, custo é tamanho do ZIP.
- 0 referências `res://` quebradas (2 falsos positivos `%d` corrigidos na ferramenta).
- Preservar: gameplay/combate/IA/save funcional/arte; reconstruir: nada do zero.

## Fase B/C — Reengenharia e arquitetura
- Novos sistemas: `scripts/systems/save_manager.gd` (atômico+backup+validação),
  `scripts/systems/game_data.gd` (inimigos/armas/regiões/missões),
  `scripts/combat/combat_math.gd` (dano puro testável).
- `enemy.gd` lê `GameData`; `player.gd`/`main.gd` usam `CombatMath` (valores idênticos);
  cache local de texturas em player/enemy; sinal de energia só quando muda ≥0,5.
- Save v2 completo: posição/região/vida/vida_max/energia/poções/Selo/arma/bônus/
  habilidades/missão/inimigos/chefe/relíquia/checkpoint/configurações.
- Managers nomeados NÃO viraram 14 Autoloads (piloto 1 região; seria global sem benefício);
  extrair na 2ª região. C# sem vantagem concreta demonstrada — não migrado.
- Elias/IA: máquinas de estados existentes preservadas e documentadas em `ARQUITETURA.md`.

## Fase D — Ferramentas/automação
- `tools/auditoria.py` (refs/duplicados/acoplamento, exit≠0 se quebrar),
  `tests/test_systems.gd`, `.github/workflows/ci.yml` (configurada, NÃO executada
  remotamente — sem remoto/credenciais), git local iniciado com commit.
- Avaliação completa em `FERRAMENTAS.md`; nada pago instalado (recomendação).

## Fase E — Performance
- Otimizações com evidência: cache de textura, sinal de energia econômico.
- Medição do ambiente: Xvfb/OpenGL llvmpipe (software) 1280×720 — fps do motor
  registrado no fim do teste = 1,0 (renderização por software + capturas);
  **60 FPS NÃO declarado**; Windows/GPU real não testados.

## Fase F/G — Testes e integração
- Unitários/integração headless: **36/36 ok** (combate, dados/frames, save
  roundtrip, corrompido→backup, clamps).
- Auditoria: 0 refs quebradas.
- Regressão jogável automatizada completa: corrida/salto/espada/chicote/magia/
  esquiva/diálogo/inventário+equipar/interrupção `estado=dano`/bloqueio
  107→104 janela_contra=1.1/save-load `ok=true`/arena do chefe —
  **fim frames=76, 1 inimigo derrotado, 0 erros de script**
  (1 ERROR de áudio do ambiente sem placa de som, não do jogo).
- Gameplay MP4/GIF dos 77 frames reais capturados a cada 0,2s (5 fps, ~15,4s).

## Fase H — Build
- Export Windows regenerado: PE32+ x86-64, exe 176.009.904 bytes, PCK embutido.
- Windows real/gamepad/GPU/Linux/Android: NÃO TESTADOS.

## Concluído × parcial × pendente
- Concluído: auditoria, save confiável, dados separados, matemática testável,
  caches, testes automatizados, CI configurada, git, docs, build, regressão.
- Parcial: `main.gd` segue grande (extração HUD/mundo é a próxima refatoração
  segura); `get_parent()` restante documentado; duplicados-alias mantidos.
- Pendente: aprovação do Cemitério, teste Windows real/60 FPS medido, mapa
  completo/elevador, quadros dedicados pesado/aéreo/interação (herdados).
Próxima etapa: julgamento do Weverton; se aprovar, expandir região a região
reusando SaveManager/GameData/CombatMath.
