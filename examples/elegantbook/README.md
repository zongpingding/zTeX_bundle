# ElegantBook 原生 zTeX 复刻示例

本目录展示基于 `zTeX/zlatex/code/class/zelegantbook.cls` 的原生复刻示例（完全使用 `zTeX` 原生接口，不依赖 `tcolorbox`、`fancyhdr`、`titlesec`、`enumitem`、`caption`、`tocloft`、`apptools`、`adforn`、`ctex`）：

- `elegantbook-cn.tex`：中文综合示例（封面、目录、`introduction`、`definition`/`theorem`/`proposition`/`postulate`/`proof`/`note`/`problemset`、`\appmatter` 附录与 `\zref` 引用）。

编译方式（TeX Live 2026，先通过 `l3build install` 安装运行宏集或配置 `TEXINPUTS`）：

```sh
xelatex -interaction=nonstopmode -halt-on-error elegantbook-cn.tex
xelatex -interaction=nonstopmode -halt-on-error elegantbook-cn.tex
```
