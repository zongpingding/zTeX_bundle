% This is file 'zbook.cls' of ztex bundle.
% The following code is experimental and will likely change.
% Copyright 2024, 2025, 2026 Zongping Ding.
%
% This work may be distributed and/or modified under the
% conditions of the LaTeX Project Public License, either
% version 1.3 of this license or any later version.
% The latest version of this license is in
%                    http://www.latex-project.org/lppl.txt
% and version 1.3 or later is part of all distributions of LaTeX
% version 2005/12/01 or later.
%
% This work has the LPPL maintenance status `maintained'.
%
% The Current Maintainer of this work is Zongping Ding.
\NeedsTeXFormat{LaTeX2e}
\ProvidesExplClass{zbook}{2026/12/02}{1.3}
  {Book concrete document class built on ztex}
\LoadClassWithOptions{ztex}
\ztex_declare_concrete_class:nn { zbook } { non-slide }
\ztex_class_input:n { ztex.class-lang-dicts.tex }
\ztex_class_input:n { ztex.class-font-presets.tex }
\ztex_class_input:n { ztex.class-page-defaults.tex }
\ztex_class_input:n { ztex.class-ref-types.tex }
\ztex_class_input:n { ztex.class-floats.tex }
\ztex_class_input:n { ztex.class-item-ltx.tex }
\ztex_class_input:n { ztex.class-thm-math.tex }
\ztex_class_input:n { ztex.class-palettes.tex }
\ztex_class_input:n { ztex.class-sect-book.tex }
\ztex_class_input:n { ztex.sect-style-tufte.tex }
\ztex_class_input:n { ztex.class-pagestyle-native.tex }
\ztex_class_input:n { ztex.class-book-matter.tex }
\ztex_class_input:n { ztex.class-title-vbar.tex }
\zsetuplayout
  {
    paper = a4, sides = twoside, open = right,
    inner = 3cm, outer = 3cm,
    bottom = 3.5cm, top = 3.2cm,
    head-height = 16pt, head-sep = 8mm, foot-skip = 1.5cm,
    margin-note-sep = 1em,
  }
\pagestyle{ztex-native}
\zsetuptitlestyle{vertical-bar}
