# Ferramentas avaliadas (Master 08 Fase D)
Nada instalado nesta etapa além do já presente; itens pagos/com credencial = recomendação aguardando autorização.

| Ferramenta | Problema / utilidade | Disponível | Custo/licença | Compatível | Alternativa |
|---|---|---|---|---|---|
| Godot 4.8 + templates oficiais | engine/export Windows | sim (`~/workspace/tools/godot`) | grátis MIT | sim | — |
| GDScript tipado | lógica do jogo | sim | grátis | sim | C# (sem vantagem demonstrada) |
| Git 2.43 | versão/backup/histórico | sim, repo iniciado | grátis GPL | sim | ZIPs de backup (mantidos) |
| GitHub + Actions | remoto/CI | workflow criado, sem remoto/credenciais | grátis (público) | sim | CI local (auditoria+testes headless) |
| Git LFS | assets grandes (94 MB) | não verificado | grátis | sim | ZIP por etapa |
| VS Code / Rider | edição/debug | não verificado | grátis / pago (Rider) | sim | editor Godot |
| Blender/Krita | arte 3D/2D | não verificado | grátis GPL | sim | geradores Python+PIL atuais |
| Aseprite | pixel art/animação | não | pago | sim | LibreSprite/Pixelorama (grátis) |
| TexturePacker | atlas/spritesheets | não | pago | sim | folhas geradas por script |
| Audacity/Reaper/LMMS | áudio | não verificado | grátis/pago/grátis | sim | síntese atual no projeto |
| GUT / GdUnit4 | testes Godot | não instalado | grátis MIT | sim | `tests/test_systems.gd` headless (em uso) |
| Profiling Godot | gargalos | sim (monitor/fps) | grátis | sim | medição no teste automatizado |
| Python 3 + PIL, ffmpeg | automação de assets/vídeo | sim | grátis | sim | — |

Automação interna criada: `tools/auditoria.py` (refs/duplicados/acoplamento),
testes headless, CI configurada (não executada remotamente), geradores de
artes já existentes (`gerar_*.py`).
