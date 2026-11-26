# 💎 Aventura dos Cristais — Templo Perdido

![Godot](https://img.shields.io/badge/Godot-4.x-478CBF?logo=godotengine&logoColor=white) ![GDScript](https://img.shields.io/badge/Linguagem-GDScript-6E9ACF) ![UFRR](https://img.shields.io/badge/UFRR-2026.2-7759A6)

![Arte do menu do jogo](assets/interface/menu_principal_roxo.png)

Jogo 2D de exploração e enigmas desenvolvido para o trabalho final de Computação Gráfica (DCC703), Universidade Federal de Roraima (UFRR), semestre 2026.2.

**Autora:** Shelly da Costa Leal  
**Professor:** Dr. Luciano Ferreira Silva

## Sobre o jogo

Uma aventureira explora quatro capítulos de um templo perdido, coleta cristais, encontra chaves, abre portões e enfrenta pedras, serpentes, chamas e orbes animadas.

| Capítulo | Fase |
|---|---|
| 1 | Templo dos Enigmas |
| 2 | Galeria das Serpentes |
| 3 | Caverna das Chamas |
| 4 | Santuário dos Cristais |

## O jogo em execução

![Fase 4 com painel de recorte Cohen-Sutherland ativo](documentacao/imagens/recorte_fase4.jpg)

*Captura real da Fase 4: o painel destaca a parte do segmento contida na região visível da câmera.*

## Como executar

1. Baixe o projeto em **Code > Download ZIP** ou clone o repositório.
2. Extraia os arquivos, caso tenha baixado o ZIP.
3. Abra o gerenciador de projetos da Godot, preferencialmente na versão 4.7 indicada em `project.godot`.
4. Importe o arquivo `project.godot` e abra o editor.
5. Pressione **F5** para executar.

O projeto usa GDScript e o renderizador GL Compatibility. Não é necessário instalar Unity.

## Controles

| Tecla | Ação |
|---|---|
| Setas / WASD | Movimentação |
| E | Interagir com baús e portões |
| L | Alternar lanterna |
| R | Restaurar checkpoint |
| B | Exibir curvas de Bézier |
| O | Alternar sombras |
| V | Exibir linha de visão por Bresenham |
| C | Alternar zoom na fase 4 |
| K | Exibir recorte Cohen-Sutherland na fase 4 |
| F2 / F3 / F4 | Atalhos de demonstração para as fases correspondentes; podem substituir o checkpoint salvo |

## Computação Gráfica

- Coordenadas 2D: grade de 32 × 32 pixels, conversão de células para coordenadas do mundo.
- Transformações geométricas e interpolação: deslocamento, animação e zoom.
- Curvas cúbicas de Bézier: trajetórias das orbes, calculadas em GDScript.
- Bresenham: discretização da linha de visão das serpentes e verificação de obstáculos.
- Iluminação e sombras: CanvasModulate, PointLight2D e geração de oclusores retangulares a partir das paredes, com projeção de sombras pela Godot.
- Cohen-Sutherland: recorte de segmentos de reta em relação à região visível da câmera; visualização didática, sem substituir a renderização nativa.

## Documentação acadêmica

- [Relatório final (PDF)](documentacao/Relatorio_Final.pdf)
- [Apresentação (PDF)](documentacao/Apresentacao.pdf)
- [Apresentação editável (PowerPoint)](documentacao/Apresentacao.pptx)

## Estrutura

```text
assets/         Recursos gráficos e sonoros
cenas/          Cenas do Godot
scripts/        Código GDScript
dados/          Mapas JSON
documentacao/   Relatório, slides e captura do jogo
project.godot   Configuração do projeto
```

## Créditos e direitos de uso

Projeto acadêmico individual. Não foi declarada uma licença geral de redistribuição. Os recursos gráficos e sonoros estão sujeitos aos direitos de seus respectivos titulares; a disponibilização do repositório não concede autorização de reutilização de materiais de terceiros.
