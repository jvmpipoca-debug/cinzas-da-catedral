# Documentação técnica — Etapa Artes Autorizadas (img01–07)
Godot 4.8, GDScript, 1920×1080 referência escalável, Windows x86-64.
Estrutura: assets/{characters/elias,enemies,bosses,environments/cemetery,backgrounds,
backgrounds/cemetery,backgrounds/parallax,tilesets,tilesets/cemetery,tilesets/architecture,
tilesets/platforms,effects,interface,ui,portraits,props,architecture,audio,shaders};
cenas/{main,cena_teste_artes,cena_demo_cemiterio}.tscn; scripts/{main,player,enemy,
cena_teste_artes,cena_demo_cemiterio}.gd. Pastas scenes/ e scripts/{player,combat,
enemies,bosses,systems} reservadas/documentadas (código mantido nos caminhos atuais
para não quebrar referências). TileSet técnico 128×128 em
assets/tilesets/cemetery/tileset_cemiterio.tres (atlas + colisões piso/parede),
usado na cena demo com TileMapLayer. Geradores: gerar_artes_autorizadas.py (img01–06),
gerar_img07.py (quadriculado). Origem/método de cada recurso: assets/ARTES_AUTORIZADAS.md.
Animações: ANIMACOES.md. Performance: meta 60 FPS Windows; medição disponível é do
ambiente Xvfb/llvmpipe (software), NÃO equivale a Windows/GPU real — não declarado aprovado.
