# 引用、页面记录与 slide 计数独立示例

本目录提供统一引用与页面记录重构的独立样本：

- `reference-records.tex`：共享计数器、同类型与混合类型 `\zref`、排序压缩、公式 `tag` / `tag*`、无编号标题、证明、链接禁用与 `\zpageref` 去重。
- `slide-pages.tex`：非封面/全部/分组页码、多封面排除、原生 `DiscardShipoutBox` 丢页、`divider` 计数与统一页面目标。
- `page-records.tex`：前置空白页与实际封面边界、保存盒延迟页面记录、`NextLinkTarget` 保持及 M05 `\hidetext` 无痕断行。
- `counter-boundaries.tex`：同号序列在父级重置、手动重设及附录切换下的编号族隔离、`subequations` 与自定义图注类型。
- `reference-containers.tex`：常规 `frame`、内嵌微页、`export` 封闭容器、保存盒与带框定理（含 `.lom` 列表目标）中的标签与引用。
- `reference-cn.tex`：中文 `\zref` / `\zpageref`、无编号标题与重置页码下的实际页面记录。

从仓库根目录运行 `python3 scripts/check-reference-page.py`：在隔离运行树中执行 pdfLaTeX / XeLaTeX / LuaLaTeX 行为检查，并在新的 `build/reference-page/` 子目录生成合并的独立审阅 PDF（`reference-page-review.pdf`）。不修改个人安装，也不作自动版面测试；外观由人工审阅。
