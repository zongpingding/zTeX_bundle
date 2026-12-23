# zfancy 中英文书籍示例

本目录提供基于 `zfancy` 文档类的完整中英文数学书籍样本与 `saying` 样例：

- `fancy-book-cn.tex` / `fancy-book-en.tex`（共用 `fancy-book-common.tex`、`fancy-book-par.tex`、`fancy-book-math.tex`、`fancy-book-references.bib`）
- `fancy-saying.tex`

统一编译命令（仓库根目录执行，自动运行 `biber`）：

```sh
python3 scripts/build/build-examples.py --clean fancy
```
