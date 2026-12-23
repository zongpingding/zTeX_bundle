# frames 边界样例

本目录包含 17 份原生分页框（`zframed`、`zframecolumns` / `zframecolumns*`）边界样例，覆盖单栏/多栏、分片与通栏页面脚注、延期交接、锚点装饰及定理/slide 适配。其中 `frame-references.tex` 默认使用 LuaLaTeX（规避 XeTeX split-marks 原语缺陷），其余默认 XeLaTeX，均需四遍收敛。

统一编译命令（仓库根目录执行）：

```sh
# 单独编译全部 17 份 PDF（输出在当前目录）
python3 scripts/build/build-examples.py --clean frames

# 编译并合并为合集 PDF（输出在 build/frame-examples/）
python3 scripts/build/build-frame-examples.py --all
```
