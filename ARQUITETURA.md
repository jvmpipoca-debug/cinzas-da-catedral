# Arquitetura — Cinzas da Catedral (Master 08)

Godot 4.8, GDScript tipado, GL Compatibility, 1920×1080 referência (stretch canvas_items).

## Sistemas
| Sistema | Arquivo | Papel |
|---|---|---|
| Mundo/HUD/fluxo | `scripts/main.gd` | construção do Cemitério, HUD, diálogo, inventário, pausa, teste automatizado |
| Elias | `scripts/player.gd` | máquina de estados por string (`idle/walk/run/jump/fall/land/sword/whip/dodge/hurt/magic/dead` + bloqueio), coyote/buffer, i-frames, sinais `vida_mudou/energia_mudou/atacou/morreu` |
| IA inimigos/chefe | `scripts/enemy.gd` | estados `espera/patrulha/persegue/prepara/ataque/dano`, telegraph, fases do chefe (1/2/3 por vida) |
| Save | `scripts/systems/save_manager.gd` | escrita atômica tmp+rename, backup `.bak`, validação/clamp, fallback corrompido |
| Dados | `scripts/systems/game_data.gd` | inimigos/armas/regiões/missões (config separada da lógica) |
| Combate (matemática) | `scripts/combat/combat_math.gd` | dano/combo/contra/crítico/bloqueio puros e testáveis |
| Auditoria | `tools/auditoria.py` | refs quebradas, duplicados, acoplamento |
| Testes | `tests/test_systems.gd` | unitários/integração headless |

Managers nomeados (Game/Scene/Audio/Input/UI/Quest/Dialogue/Checkpoint/Settings):
**não** viraram Autoloads — hoje vivem em `main.gd`/`player.gd` com sinais; criar
14 Autoloads num piloto de 1 região seria acoplamento global sem benefício.
Extrair quando a 2ª região for aprovada. C#: sem vantagem concreta demonstrada
(projeto GDScript, export Windows ok) — não migrar.

## Como fazer
- **Executar:** abrir `project.godot` no Godot 4.8 ou rodar o `.exe` exportado.
- **Exportar Windows:** templates oficiais instalados; preset "Windows Desktop"
  em `export_presets.cfg` (x86_64, PCK embutido) → `../build/windows/`.
- **Adicionar inimigo:** entrada em `GameData.INIMIGOS` + frames em
  `assets/enemies/` + posicionar em `main.gd:_construir_inimigos()`.
- **Adicionar região:** só após aprovação do Cemitério; entrada em
  `GameData.REGIOES`, cena própria reusando player/enemy/save/dados.
- **Adicionar habilidade:** estado em `player.gd` + custo/efeito + entrada de dados.
- **Testar:** `python3 tools/auditoria.py` e
  `godot --headless --path . --script res://tests/test_systems.gd`;
  regressão jogável: `godot --path . -- --teste` (capturas em `CINZAS_CAPTURA_DIR`).
- **Restaurar backup:** `backup_pre_master08.zip` (pré-etapa) em
  `~/workspace/cinzas_nextgen/`; save do jogador tem `.bak` automático.
- **Versões:** git local inicializado nesta etapa (`.gitignore`: `.godot/`, `build/`).

## Save (v2)
Posição, região, vida/vida_max, energia, poções, Selo, arma equipada/bônus,
habilidades, missão, inimigos derrotados, chefe, relíquia, checkpoint (altar),
configurações (volume/qualidade). Arquivo corrompido → backup; campo inválido → clamp/padrão.
