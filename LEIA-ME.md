# CINZAS DA CATEDRAL — NEXT-GEN 2D

Demonstração jogável do **Cemitério Real** em Godot 4 (metroidvania 2D moderno).
O projeto GBA original foi preservado como arquivo histórico; esta é uma reconstrução
moderna reutilizando identidade, Elias, arte, história e mecânicas já criados.

## Jogar no Windows (sem instalar nada)
1. Baixe e extraia `CINZAS_NEXTGEN_WINDOWS.zip`.
2. Execute `CinzasDaCatedral.exe` (Windows 64 bits).
3. ENTER = novo jogo · C = continuar (se houver save).

## Abrir/editar o projeto
1. Instale o **Godot 4.8 estável** (godotengine.org).
2. Abra o Godot → Importar → selecione `project.godot` desta pasta.
3. F5 executa. Exportação Windows já configurada em `export_presets.cfg`
   (requer os export templates da mesma versão).

## Controles
| Ação | Teclado | Gamepad |
|---|---|---|
| Mover | A/D ou setas | Analógico/D-pad |
| Saltar | ESPAÇO ou W | A |
| Espada (combo de 3) | J | X |
| Chicote (longo alcance) | K | Y |
| Esquiva (i-frames) | L ou SHIFT | B |
| Magia (bola de fogo) | U | RB |
| Interagir (altar/NPC/segredo) | E | LB |
| Poção | R | — |
| Pausa/configurações | ESC ou P | START |

Na pausa: F tela cheia · Q qualidade das partículas · ←/→ volume · S salvar.
Controles são configuráveis no InputMap (`project.godot`).

## Objetivo da demonstração
Atravesse o Cemitério Real, fale com o Padre Matheus, descanse/salve no altar,
descubra o segredo da cripta e derrote o **Rei dos Sepulcros** no extremo leste.
O progresso salva em arquivo (`user://cinzas_save.json`).

## Estrutura
- `cenas/` cena principal · `scripts/` GDScript (main, player, enemy)
- `assets/sprites/` arte original limpa em alta resolução
- `assets/backgrounds/` camadas pintadas do Cemitério · `assets/props/`
- `assets/audio/` trilha e SFX originais sintetizados · `assets/shaders/` névoa
- Ferramenta de geração de assets: `../ferramentas/gerar_assets.py`

## Evolução (13/12/2026)
Cenário texturizado, bloqueio (I) + contra-ataque, crítico, inventário (TAB,
1/2/3 equipar), missão no HUD, chefe monumental com barra segmentada, corvos,
estandartes, velas, reflexo de piso molhado. Ver RELATORIO_NEXTGEN_EVOLUCAO.md.
