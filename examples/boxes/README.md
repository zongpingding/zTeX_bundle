# 盒子与 marks 独立示例

`box-operations.tex` 展示采集式边框的基线和直接 verbatim、横纵五种填充、固定容器、嵌套、
trim / viewport 与视觉裁切、放大与缩小，以及 frame / 分栏中的原生 marks 和独立 template module。
比例表示两侧空白的比例；不足尺寸报错，不压缩字形。

从仓库运行 `python3 scripts/check-box-sect.py --review-pdf`：运行三引擎行为核对，
以 LuaLaTeX 生成独立审阅 PDF，输出放在新的 `build/box-sect-check/` 子目录。
不改个人安装，不渲染 PDF。也可用已安装的当前运行文件直接编译本 TeX。
`--manual-excerpts` 额外核对五份真实手册导言区的标题、目录、function / keyval 和索引接口。
完整手册另行构建。
