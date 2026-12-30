# Cinzas da Catedral — Exportação completa (30/12/2026)

Projeto Godot 4.8 completo e editável, com arquivos originais preservados.
Nenhum recurso foi substituído por imagem demonstrativa.

## Conteúdo do ZIP
- project.godot, export_presets.cfg
- cenas/, scenes/, scripts/, tests/, tools/
- assets/ completos (inclui assets/audio/ e assets/shaders/)
- Documentação técnica e histórico de versões (*.md na raiz do projeto)

## Erros conhecidos (julgamento do Weverton, vídeo real de 30/12/2026 às 01:34)
1. Bonecos quase desaparecendo contra o fundo.
2. Elias sem mobilidade e sem efeito de correr, deslizando pelo chão.
3. Chefe como figura que se arrasta, sem movimento, ataque nem mobilidade próprios.
4. Fundo com realismo demais, roubando a cena.
5. Vilões não reagem; falta mobilidade e efeitos de ação.
6. Plataformas provisórias flutuando.
Revisão visual e técnica obrigatória em andamento; Weverton é o aprovador final.

## Testes
- Testes automatizados em tests/ (test_systems.gd, test_correcao.gd, medicao_correcao.gd).
- Gameplay real gravada da versão compilada; última em 30/12/2026 às 01:34.
- APK ainda NÃO testado em dispositivo Android pelo Weverton.
  Portanto a exportação NÃO é declarada concluída.

## Exportação Android ARM64
- APK gerado (assinatura debug, instalação direta, não Play Store).
- Pacote: com.cinzasdacatedral.jogo.
- Toolchain: Godot 4.8, JDK 17, Android SDK.

## Reproduzir a compilação
1. Abrir o projeto no Godot 4.8.
2. Configurar JDK 17 e Android SDK nos ajustes de exportação.
3. Usar o preset Android de export_presets.cfg (ARM64).
4. Exportar o APK e testar em dispositivo Android real.
