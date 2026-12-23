% This is file 'zbeamer.cls' of ztex bundle.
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
\ProvidesExplClass{zbeamer}{2026/12/02}{1.3}
  {Presentation concrete document class built on ztex and slide library}
\bool_new:N \l__zbeamer_opt_book_bool
\DeclareKeys [ zbeamer ]
  {
    article .code:n = { \bool_set_false:N \l__zbeamer_opt_book_bool },
    article .value_forbidden:n = true,
    book    .code:n = { \bool_set_true:N \l__zbeamer_opt_book_bool },
    book    .value_forbidden:n = true,
    unknown .code:n = { \PassOptionsToClass { \CurrentOption } { ztex } },
  }
\ProcessKeyOptions [ zbeamer ]
\LoadClass{ztex}
\ztex_declare_concrete_class:nn { zbeamer } { slide }
\ztex_class_input:n { ztex.class-lang-dicts.tex }
\ztex_class_input:n { ztex.class-font-presets.tex }
\ztex_class_input:n { ztex.class-page-defaults.tex }
\ztex_class_input:n { ztex.class-ref-types.tex }
\ztex_class_input:n { ztex.class-floats.tex }
\ztex_class_input:n { ztex.class-item-ltx.tex }
\ztex_class_input:n { ztex.class-thm-math.tex }
\bool_if:NTF \l__zbeamer_opt_book_bool
  { \ztex_class_input:n { ztex.class-sect-book.tex } }
  { \ztex_class_input:n { ztex.class-sect-article.tex } }
\ztex_class_input:n { ztex.sect-style-tufte.tex }
\zsetuplayout
  {
    head-height = 15pt, head-sep = .3cm, margin-note-sep = 1em,
  }
\ztexloadlib{slide}
\zslidepatch
