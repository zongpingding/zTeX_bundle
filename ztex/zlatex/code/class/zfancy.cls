% This is file 'zfancy.cls' of ztex bundle.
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
\ProvidesExplClass{zfancy}{2026/12/02}{1.3}
  {Editorial book and article concrete document class built on ztex}
\bool_new:N \l__zfancy_opt_book_bool
\DeclareKeys [ zfancy ]
  {
    article .code:n = { \bool_set_false:N \l__zfancy_opt_book_bool },
    article .value_forbidden:n = true,
    book    .code:n = { \bool_set_true:N \l__zfancy_opt_book_bool },
    book    .value_forbidden:n = true,
    unknown .code:n = { \PassOptionsToClass { \CurrentOption } { ztex } },
  }
\ProcessKeyOptions [ zfancy ]
\LoadClass{ztex}
\ztex_declare_concrete_class:nn { zfancy } { non-slide }
\ztex_class_input:n { ztex.class-lang-dicts.tex }
\ztex_class_input:n { ztex.class-font-presets.tex }
\ztex_class_input:n { ztex.class-page-defaults.tex }
\ztex_class_input:n { ztex.class-ref-types.tex }
\ztex_class_input:n { ztex.class-floats.tex }
\ztex_class_input:n { ztex.class-item-ltx.tex }
\ztex_class_input:n { ztex.class-thm-math.tex }
\RequirePackage{anyfontsize}
\RequirePackage{tcolorbox}
\RequirePackage{tikz}
\RequirePackage{microtype}
\ztex_class_input:n { ztex.class-palettes.tex }
\bool_if:NTF \l__zfancy_opt_book_bool
  {
    \ztex_class_input:n { ztex.class-sect-book.tex }
    \ztex_class_input:n { ztex.class-book-matter.tex }
    \tl_gset:Nn \g_zbook_front_pagestyle_tl { zfancy }
    \tl_gset:Nn \g_zbook_main_pagestyle_tl  { zfancy }
    \tl_gset:Nn \g_zbook_back_pagestyle_tl  { zfancy }
    \tl_gset:Nn \g_zbook_app_pagestyle_tl   { zfancy }
    \zsetuplayout
      {
        paper = a4, sides = twoside, open = right,
        inner = 3cm, outer = 3cm,
        bottom = 3.5cm, top = 3.2cm,
        head-height = 16pt, head-sep = 8mm, foot-skip = 1.5cm,
        margin-note-sep = 1em,
      }
  }
  {
    \ztex_class_input:n { ztex.class-sect-article.tex }
    \zsetuplayout
      {
        paper = a4, sides = oneside, open = any,
        inner = 3cm, outer = 3cm,
        bottom = 3.5cm, top = 3.2cm,
        head-height = 16pt, head-sep = 8mm, foot-skip = 1.5cm,
        margin-note-sep = 1em,
      }
  }
\ExplSyntaxOff
\tcbuselibrary{many}
\usetikzlibrary{calc}
\ExplSyntaxOn

% Semantic colours and a small, shared typographic scale.  Font declarations
% stay as tokens, so changing the document families also changes this design.
\definecolor{zfancyInk}{HTML}{242629}
\definecolor{zfancyMuted}{HTML}{62676B}
\zcolor_register_slot:nnn { fancy } { chap } { {HTML}{7f8184} }
\tl_new:N \l__zfancy_body_font_tl
\tl_set:Nn \l__zfancy_body_font_tl {\rmfamily}
\tl_new:N \l__zfancy_heading_font_tl
\tl_set:Nn \l__zfancy_heading_font_tl {\rmfamily}
\tl_new:N \l__zfancy_label_font_tl
\tl_set:Nn \l__zfancy_label_font_tl {\sffamily}
\tl_new:N \l__zfancy_chapter_font_tl
\tl_set:Nn \l__zfancy_chapter_font_tl {\l__zfancy_heading_font_tl}
\dim_new:N \l__zfancy_body_size_dim
\dim_set:Nn \l__zfancy_body_size_dim {11pt}
\dim_new:N \l__zfancy_leading_dim
\dim_set:Nn \l__zfancy_leading_dim {16pt}
\dim_new:N \l__zfancy_unit_dim
\dim_set:Nn \l__zfancy_unit_dim {8pt}
\dim_new:N \l__zfancy_indent_dim
\dim_zero:N \l__zfancy_indent_dim
\skip_new:N \l__zfancy_parskip_skip
\skip_set:Nn \l__zfancy_parskip_skip {8pt plus 1pt}
\dim_new:N \l__zfancy_section_size_dim
\dim_set:Nn \l__zfancy_section_size_dim {22pt}
\dim_new:N \l__zfancy_subsection_size_dim
\dim_set:Nn \l__zfancy_subsection_size_dim {13pt}
\tl_new:N \l__zfancy_running_title_tl
\tl_new:N \l__zfancy_subtitle_tl
\tl_new:N \l__zfancy_publisher_tl
\bool_new:N \l__zfancy_lists_bool
\bool_new:N \l__zfancy_captions_bool
\bool_new:N \l__zfancy_toc_bool
\bool_new:N \l__zfancy_theorems_bool
\bool_set_true:N \l__zfancy_lists_bool
\bool_set_true:N \l__zfancy_captions_bool
\bool_set_true:N \l__zfancy_toc_bool
\bool_set_true:N \l__zfancy_theorems_bool
\tl_new:N \l__zfancy_chap_subtitle_tl
\tl_new:N \l__zfancy_chap_saying_tl
\tl_new:N \l__zfancy_chap_sayauthor_tl
\tl_new:N \l__zfancy_chap_lcontent_tl
\tl_new:N \l__zfancy_chap_rcontent_tl

\ztex_keys_define:nn {fancy/chap/text}
  {
    subtitle .tl_set:N = \l__zfancy_chap_subtitle_tl,
    saying   .tl_set:N = \l__zfancy_chap_saying_tl,
    sayauthor .tl_set:N = \l__zfancy_chap_sayauthor_tl,
    lcontent .tl_set:N = \l__zfancy_chap_lcontent_tl,
    rcontent .tl_set:N = \l__zfancy_chap_rcontent_tl,
  }
\NewDocumentCommand \zsetupfancychap { +m }
  { \ztex_keys_set:nn { fancy/chap/text } { #1 } }
\ztex_keys_define:nn {fancy/style}
  {
    accent .code:n = {\zsetupcolor{fancy/chap={#1}}},
    ink .code:n = {\colorlet{zfancyInk}{#1}},
    muted .code:n = {\colorlet{zfancyMuted}{#1}},
    body-font .tl_set:N = \l__zfancy_body_font_tl,
    heading-font .tl_set:N = \l__zfancy_heading_font_tl,
    label-font .tl_set:N = \l__zfancy_label_font_tl,
    chapter-font .tl_set:N = \l__zfancy_chapter_font_tl,
    body-size .dim_set:N = \l__zfancy_body_size_dim,
    body-leading .dim_set:N = \l__zfancy_leading_dim,
    unit .dim_set:N = \l__zfancy_unit_dim,
    parindent .dim_set:N = \l__zfancy_indent_dim,
    parskip .skip_set:N = \l__zfancy_parskip_skip,
    section-size .dim_set:N = \l__zfancy_section_size_dim,
    subsection-size .dim_set:N = \l__zfancy_subsection_size_dim,
    running-title .tl_set:N = \l__zfancy_running_title_tl,
    subtitle .tl_set:N = \l__zfancy_subtitle_tl,
    publisher .tl_set:N = \l__zfancy_publisher_tl,
    layout .code:n = {\zlayout_setup:n {#1}},
    paper .code:n = {\zlayout_setup:n {paper={#1}}\__zfancy_default_layout:},
    chapter .code:n = { \zsetupfancychap { #1 } },
    chapter-style .code:n = { \ztex_keys_set:nn { fancy/chap/style } { #1 } },
    lists .bool_set:N = \l__zfancy_lists_bool,
    captions .bool_set:N = \l__zfancy_captions_bool,
    toc .bool_set:N = \l__zfancy_toc_bool,
    theorems .bool_set:N = \l__zfancy_theorems_bool,
  }
\NewDocumentCommand \zsetupfancy { m }
  { \ztex_keys_set:nn { fancy/style } { #1 } }

% Only style dimensions use physical units.  The live area follows the actual
% paper; the same defaults work on A4, A5, and custom book formats.
\cs_new_protected:Npn \__zfancy_default_layout:
  {\zlayout_setup:n
  {
    inner=.125\paperwidth,outer=.21\paperwidth,
    top=.09\paperheight,bottom=.09\paperheight,
    margin-note-width=.15\paperwidth,margin-note-sep=.025\paperwidth,
    include-head-foot,head-height=18pt,head-sep=12pt,foot-skip=25pt
  }}
\__zfancy_default_layout:
\normalmarginpar
\NewHook{ztex/fancy/chapter/decoration}
\NewHook{ztex/fancy/chapter/text/before}
\NewHook{ztex/fancy/chapter/text/after}
\NewHook{ztex/fancy/page/decoration}
\NewHook{ztex/fancy/note/before}
\NewHook{ztex/fancy/note/after}

\cs_new_protected:Npn \__zfancy_label:
  {\normalfont\l__zfancy_label_font_tl\fontsize{8.5pt}{11pt}\selectfont}
\cs_new_protected:Npn \__zfancy_section_font:
  {\normalfont\l__zfancy_heading_font_tl
   \fontsize{\l__zfancy_section_size_dim}{1.35\l__zfancy_section_size_dim}
   \selectfont\color{zfancyInk}\raggedright}
\cs_new_protected:Npn \__zfancy_subsection_font:
  {\normalfont\l__zfancy_label_font_tl\bfseries
   \fontsize{\l__zfancy_subsection_size_dim}{1.35\l__zfancy_subsection_size_dim}
   \selectfont\color{zfancyInk}\raggedright}
\cs_new_protected:Npn \__zfancy_heading_pair:Nn #1#2
  { \zsetupsectformat #1 { #2 } \zsetupsectformat* #1 { #2 } }
\__zfancy_heading_pair:Nn \section
  {explicit=false,type=normal,hang=true,space.left=0pt,
   space.before=3\l__zfancy_unit_dim,space.after=1.5\l__zfancy_unit_dim,
   title.format=\__zfancy_section_font:,title.before={},title.after=\par,
   name.before={},name.format=\color{zfancyInk},num={},num.before={},num.after={},num.sep=.6em,
   num.format=\color{\zcolor_use:n { fancy/chap }},afterindent=false}
\__zfancy_heading_pair:Nn \subsection
  {explicit=false,type=normal,hang=true,space.left=0pt,
   space.before=2\l__zfancy_unit_dim,space.after=\l__zfancy_unit_dim,
   title.format=\__zfancy_subsection_font:,name.format=\color{zfancyInk},num.before={},num.after={},num={},
   num.sep=.6em,num.format=\color{\zcolor_use:n { fancy/chap }},afterindent=false}
\__zfancy_heading_pair:Nn \subsubsection
  {explicit=false,type=normal,space.left=0pt,
   space.before=1.5\l__zfancy_unit_dim,space.after=.75\l__zfancy_unit_dim,
   title.format=\normalfont\l__zfancy_heading_font_tl\itshape\color{zfancyInk},
   name.format=\color{zfancyInk},num={},num.sep=.6em,num.format=\color{zfancyMuted},afterindent=false}
\__zfancy_heading_pair:Nn \paragraph
  {explicit=false,type=normal,title.inline=true,title.after={},
   space.left=0pt,space.before=\l__zfancy_unit_dim,space.after=.75em,
   title.format=\normalfont\l__zfancy_label_font_tl\bfseries\color{zfancyInk},
   num.show=false,name.sep=0pt}
\__zfancy_heading_pair:Nn \subparagraph
  {explicit=false,type=normal,title.inline=true,title.after={},
   space.left=0pt,space.before=\l__zfancy_unit_dim,space.after=.75em,
   title.format=\normalfont\l__zfancy_heading_font_tl\itshape\color{zfancyInk},
   num.show=false,name.sep=0pt}
\__zfancy_heading_pair:Nn \part
  {explicit=false,type=page,pagestyle=empty,hang=false,
   space.before=0pt plus 1fill,space.after=0pt plus 2fill,
   title.format=\__zfancy_section_font:,num=\Roman{part},num.before={},
   num.after=\par\nobreak\vskip\l__zfancy_unit_dim,num.sep=0pt}

% Ordinal suffixes are text helpers, independent of a chapter's display form.
\NewDocumentCommand \thmark {m}
  {
    \int_case:nnF {\int_mod:nn {\int_abs:n {#1}}{100}}
      {{11}{th}{12}{th}{13}{th}}
      {\int_case:nnF {\int_mod:nn {\int_abs:n {#1}}{10}}
        {{1}{st}{2}{nd}{3}{rd}}{th}}
  }

% Retain the author's strip/rules/two-column/saying composition.  Measure the
% title ONCE and use the same box when drawing, so long titles can wrap without
% replaying user code.  The sect normal pipeline owns page breaks and metadata.
\box_new:N \l__zfancy_chapter_title_box
\box_new:N \l__zfancy_chapter_number_box
\box_new:N \l__zfancy_chapter_subtitle_box
\box_new:N \l__zfancy_chapter_saying_box
\dim_new:N \l__zfancy_chapter_saying_extent_dim
\dim_new:N \l__zfancy_chapter_saying_raise_dim
\dim_new:N \l__zfancy_strip_bottom_dim
\dim_new:N \l__zfancy_strip_width_dim
\dim_new:N \l__zfancy_chapter_text_width_dim
\dim_new:N \l__zfancy_chapter_gap_dim
\dim_new:N \l__zfancy_chapter_rule_gap_dim
\dim_new:N \l__zfancy_chapter_subtitle_gap_dim
\dim_new:N \l__zfancy_chapter_title_bottom_dim
\tl_new:N \l__zfancy_chapter_strip_width_tl
\tl_set:Nn \l__zfancy_chapter_strip_width_tl {5em}
\tl_new:N \l__zfancy_chapter_saying_raise_tl
\tl_set:Nn \l__zfancy_chapter_saying_raise_tl {0pt}
\tl_new:N \l__zfancy_chapter_subtitle_font_tl
\tl_set:Nn \l__zfancy_chapter_subtitle_font_tl {\l__zfancy_heading_font_tl}
\tl_new:N \l__zfancy_chapter_number_font_tl
\tl_set:Nn \l__zfancy_chapter_number_font_tl {\l__zfancy_heading_font_tl}
\dim_new:N \l__zfancy_chapter_size_dim
\dim_set:Nn \l__zfancy_chapter_size_dim {28pt}
\dim_new:N \l__zfancy_chapter_leading_dim
\dim_set:Nn \l__zfancy_chapter_leading_dim {38pt}
\dim_new:N \l__zfancy_chapter_subtitle_size_dim
\dim_set:Nn \l__zfancy_chapter_subtitle_size_dim {9pt}
\dim_new:N \l__zfancy_chapter_number_size_dim
\dim_set:Nn \l__zfancy_chapter_number_size_dim {34pt}
\int_new:N \l__zfancy_chapter_tracking_int
\int_set:Nn \l__zfancy_chapter_tracking_int {120}
\tl_new:N \l__zfancy_chapter_pagestyle_tl
\tl_set:Nn \l__zfancy_chapter_pagestyle_tl {zfancychapter}
\ztex_keys_define:nn {fancy/chap/style}
  {
    title-font .tl_set:N = \l__zfancy_chapter_font_tl,
    title-size .dim_set:N = \l__zfancy_chapter_size_dim,
    title-leading .dim_set:N = \l__zfancy_chapter_leading_dim,
    subtitle-font .tl_set:N = \l__zfancy_chapter_subtitle_font_tl,
    subtitle-size .dim_set:N = \l__zfancy_chapter_subtitle_size_dim,
    subtitle-tracking .int_set:N = \l__zfancy_chapter_tracking_int,
    number-font .tl_set:N = \l__zfancy_chapter_number_font_tl,
    number-size .dim_set:N = \l__zfancy_chapter_number_size_dim,
    strip-width .tl_set:N = \l__zfancy_chapter_strip_width_tl,
    saying-raise .tl_set:N = \l__zfancy_chapter_saying_raise_tl,
    pagestyle .tl_set:N = \l__zfancy_chapter_pagestyle_tl,
  }
\cs_new_protected:Npn \__zfancy_chapter:n #1
  {
    \UseHook{ztex/fancy/chapter/text/before}
    % Resolve every font-relative length BEFORE TikZ enters nullfont.  The
    % common frame, not a node's local font, controls rules and label padding.
    \dim_set:Nn \l__zfancy_strip_width_dim {\l__zfancy_chapter_strip_width_tl}
    \dim_set:Nn \l__zfancy_chapter_gap_dim {.75\l__zfancy_unit_dim}
    \dim_set:Nn \l__zfancy_chapter_rule_gap_dim {.75\l__zfancy_unit_dim}
    \dim_set:Nn \l__zfancy_chapter_subtitle_gap_dim {\l__zfancy_unit_dim}
    \dim_set:Nn \l__zfancy_chapter_title_bottom_dim
      {2pt+\l__zfancy_chapter_rule_gap_dim}
    \dim_set:Nn \l__zfancy_chapter_text_width_dim
      {.75\paperwidth-\l__zfancy_strip_width_dim-\l__zfancy_chapter_gap_dim}
    \vbox_set:Nn \l__zfancy_chapter_title_box
      {
        \hsize=\l__zfancy_chapter_text_width_dim
        \linewidth=\hsize
        \parindent=0pt\parskip=0pt
        \normalfont\l__zfancy_chapter_font_tl
        \fontsize{\l__zfancy_chapter_size_dim}{\l__zfancy_chapter_leading_dim}
        \selectfont\raggedright
        \color{\zcolor_use:n { fancy/chap }}#1\par
      }
    \vbox_set:Nn \l__zfancy_chapter_subtitle_box
      {\tl_if_blank:VF \l__zfancy_chap_subtitle_tl
        {\hsize=\l__zfancy_chapter_text_width_dim\linewidth=\hsize
         \parindent=0pt\parskip=0pt
         \normalfont\l__zfancy_chapter_subtitle_font_tl
         \fontsize{\l__zfancy_chapter_subtitle_size_dim}
           {1.4\l__zfancy_chapter_subtitle_size_dim}\selectfont\raggedright
         \color{\zcolor_use:n { fancy/chap }}
         \textls[\l__zfancy_chapter_tracking_int]{\l__zfancy_chap_subtitle_tl}\par}}
    \dim_set:Nn \l__zfancy_strip_bottom_dim
      {\dim_max:nn {.25\paperheight}
        {.07\paperheight
         +\box_ht:N \l__zfancy_chapter_title_box+\box_dp:N \l__zfancy_chapter_title_box
         +\box_ht:N \l__zfancy_chapter_subtitle_box+\box_dp:N \l__zfancy_chapter_subtitle_box
         +\l__zfancy_chapter_title_bottom_dim+\l__zfancy_chapter_rule_gap_dim
         +\l__zfancy_chapter_subtitle_gap_dim}}
    % TikZ uses nullfont outside node text.  Prepare the number before entering
    % the picture too; a normal NFSS font declaration there is not sufficient.
    \hbox_set:Nn \l__zfancy_chapter_number_box
      {\tl_if_blank:eF {\zsecnum}
        {\normalfont\l__zfancy_chapter_number_font_tl
         \fontsize{\l__zfancy_chapter_number_size_dim}
           {1.15\l__zfancy_chapter_number_size_dim}\selectfont\color{white}\zsecnum
         \str_if_eq:eeT {\zsecnum}{\arabic{chapter}}
           {\fontsize{10pt}{12pt}\selectfont\thmark{\value{chapter}}}}}
    % Prepare the actual content once, before TikZ selects nullfont.  Keep
    % delayed writes inside this box: measuring must not replay the contents.
    \dim_set:Nn \l__zfancy_chapter_saying_raise_dim
      {\l__zfancy_chapter_saying_raise_tl}
    \tl_if_blank:VF \l__zfancy_chap_saying_tl
      {
        \vbox_set:Nn \l__zfancy_chapter_saying_box
          {
            \hsize=.75\paperwidth
            \@parboxrestore
            \normalfont\l__zfancy_heading_font_tl
            \fontsize{15pt}{21pt}\selectfont\raggedright
            \l__zfancy_chap_saying_tl\par
            \tl_if_blank:VF \l__zfancy_chap_sayauthor_tl
              {\smallskip{\__zfancy_label:\raggedleft
                \l__zfancy_chap_sayauthor_tl\par}}
          }
        \dim_set:Nn \l__zfancy_chapter_saying_extent_dim
          {\box_ht:N \l__zfancy_chapter_saying_box
           +\box_dp:N \l__zfancy_chapter_saying_box
           +2\l__zfancy_unit_dim}
      }
    \begin{tikzpicture}[overlay,remember~picture]
      \coordinate (A) at ($(current~page.north~west)+(.125\paperwidth,0pt)$);
      \coordinate (stripES) at ($(A)+(\l__zfancy_strip_width_dim,-\l__zfancy_strip_bottom_dim)$);
      \begin{scope}
        \fill[\zcolor_use:n { fancy/chap }] (A) rectangle (stripES);
        \UseHook{ztex/fancy/chapter/decoration}
      \end{scope}
      \node[anchor=south~west,inner~sep=0pt,outer~sep=0pt,
        xshift=\l__zfancy_chapter_gap_dim,yshift=\l__zfancy_chapter_title_bottom_dim]
        (fancytitle) at (stripES) {\box_use_drop:N \l__zfancy_chapter_title_box};
      \coordinate (titleRuleNW) at
        ($(fancytitle.north~west)+(0pt,\l__zfancy_chapter_rule_gap_dim)$);
      \tl_if_blank:VF \l__zfancy_chap_subtitle_tl
        {\node[anchor=south~west,inner~sep=0pt,outer~sep=0pt]
          at ($(titleRuleNW)+(0pt,\l__zfancy_chapter_subtitle_gap_dim)$)
          {\box_use_drop:N \l__zfancy_chapter_subtitle_box};}
      \draw[\zcolor_use:n { fancy/chap }]
        (titleRuleNW)--++(\l__zfancy_chapter_text_width_dim,0pt);
      \draw[\zcolor_use:n { fancy/chap }]
        (stripES)++(\l__zfancy_chapter_gap_dim,2pt)--++(\l__zfancy_chapter_text_width_dim,0pt);
      \draw[\zcolor_use:n { fancy/chap }]
        (stripES)++(\l__zfancy_chapter_gap_dim,0pt)--++(\l__zfancy_chapter_text_width_dim,0pt);
      \tl_if_blank:eF {\zsecnum}
        {
          \node[anchor=south,inner~sep=0pt,outer~sep=0pt]
            at ($(stripES)+(-.5\l__zfancy_strip_width_dim,\l__zfancy_chapter_title_bottom_dim)$)
            {\dim_compare:nNnTF {\box_wd:N \l__zfancy_chapter_number_box}
                > {.85\l__zfancy_strip_width_dim}
              {\resizebox{.85\l__zfancy_strip_width_dim}{!}
                {\box_use_drop:N \l__zfancy_chapter_number_box}}
              {\box_use_drop:N \l__zfancy_chapter_number_box}};
        }
      \node[anchor=north~west,inner~sep=0pt]
        at ($(stripES)+(-\l__zfancy_strip_width_dim,-1.5\l__zfancy_unit_dim)$)
        {\parbox[t]{.28\paperwidth}
          {\normalfont\fontsize{10pt}{15pt}\selectfont\raggedright
           \itshape\l__zfancy_chap_lcontent_tl\par}};
      \node[anchor=north~west,inner~sep=0pt]
        at ($(stripES)+(-\l__zfancy_strip_width_dim+.31\paperwidth,-1.5\l__zfancy_unit_dim)$)
        {\parbox[t]{.44\paperwidth}
          {\normalfont\fontsize{10pt}{15pt}\selectfont\raggedright
           \l__zfancy_chap_rcontent_tl\par}};
      \tl_if_blank:VF \l__zfancy_chap_saying_tl
        {
          \coordinate (sayingWN) at
            ($(current~page.south~west)+(0pt,.3\paperheight+\l__zfancy_chapter_saying_raise_dim)$);
          \coordinate (sayingWS) at
            ($(sayingWN)+(0pt,-\l__zfancy_chapter_saying_extent_dim)$);
          \shade[top~color=white,bottom~color=\zcolor_use:n { fancy/chap }!18]
            (sayingWN) rectangle ++(\paperwidth,4pt);
          \shade[top~color=\zcolor_use:n { fancy/chap }!18,bottom~color=white]
            (sayingWS) rectangle ++(\paperwidth,-4pt);
          \node[anchor=north,inner~sep=0pt,outer~sep=0pt]
            at ($(sayingWN)+(.5\paperwidth,-\l__zfancy_unit_dim)$)
            (fancysaying) {\box_use_drop:N \l__zfancy_chapter_saying_box};
        }
    \end{tikzpicture}
    \UseHook{ztex/fancy/chapter/text/after}
  }
\cs_new_protected:Npn \__zfancy_setup_chapter:
  {
    \zsetupsectformat \chapter
      {
        explicit = false, type = page,
        pagestyle = \l__zfancy_chapter_pagestyle_tl, space.before = 0pt,
        space.after = 0pt, space.left = 0pt, title.format = \normalfont,
        num = \thechapter, num.show = false, name.before = \__zfancy_chapter:n,
        title.before = {}, title.after = \par
      }
    \zsetupsectformat* \chapter
      {
        explicit = false, type = top, pagestyle = zfancy,
        space.before = 2\l__zfancy_unit_dim,
        space.after = 2\l__zfancy_unit_dim,
        title.format = \__zfancy_section_font:,
        name.before = {}, num.show = false, afterindent = false
      }
    \AddToHook { cmd/chapter/before } [ ztex/fancy ]
      {
        \clearpage
        \cs_if_exist:NT \if@openright
          {
            \legacy_if:nT { @openright }
              { \group_begin: \pagestyle { empty } \cleardoublepage \group_end: }
          }
      }
  }
\bool_if:NT \l__zfancy_opt_book_bool { \__zfancy_setup_chapter: }

% A single outer running head, inner book title and outer folio. Extents
% follow each page's layout; the decoration hook stays local to its layer.
\zlayer_new:nn {ztex/fancy/foot-decoration}
  {region=footer,phase=footer,at=baseline-west,anchor=baseline-west,
   contents={\color{\zcolor_use:n { fancy/chap }}
     \UseHook{ztex/fancy/page/decoration}}}
\zdefinepagestyle{zfancy}
  {head-format={\__zfancy_label:\color{zfancyMuted}},
   foot-format={\__zfancy_label:\color{zfancyMuted}},
   inner-head={},outer-head={\__zfancy_running_head:},
   inner-foot={\l__zfancy_running_title_tl},outer-foot={\color{zfancyInk}\thepage},
   head-outer-width=fill,foot-inner-width=fill,foot-outer-width=auto,
   foot-rule-width=.3pt,foot-rule-gap=4pt,
   foot-rule-color=\zcolor_use:n { fancy/chap },
   layers={ztex/fancy/foot-decoration}}
\cs_new_protected:Npn \__zfancy_running_head:
  {\if@twoside
     \int_if_odd:nTF {\c@page}{\ztexrightmark}{\ztexleftmark}
   \else\raggedright\ztexleftmark\fi}
\zsetuppagestyle{plain.zfancy}
  {inner-foot={\l__zfancy_running_title_tl},outer-foot={\color{zfancyInk}\thepage},
   foot-inner-width=fill,foot-outer-width=auto,foot-rule-width=.3pt,
   foot-rule-gap=4pt,foot-rule-color=\zcolor_use:n { fancy/chap },
   layers={ztex/fancy/foot-decoration}}
\zpagestylecopy{zfancychapter}{zfancy}
\zsetuppagestyle{zfancychapter}{inner-head={},outer-head={}}
\clist_map_inline:nn {frontmatter,mainmatter,backmatter,appmatter}
  {\cs_if_exist:cT {#1}
    {\hook_gput_code:nnn {cmd/#1/after}{ztex/fancy}{\pagestyle{zfancy}}}}

% Reuse ztex's public maketitle dispatcher: starred/original and optional-margin
% forms retain their established meaning.  The ordinary cover is laid out once.
\int_new:N \l__zfancy_saved_footnote_int
\cs_set_protected:Npn \ztex@maketitle
  {
    \zpage_cover_page:n
      {
        \int_set_eq:NN \l__zfancy_saved_footnote_int \c@footnote
        \setcounter{footnote}{0}
        \cs_set:Npn \thefootnote {\fnsymbol{footnote}}
        \parindent=0pt\raggedright
        \cs_set:Npn \and {\par\smallskip}
        \vspace*{.12\textheight}
        {\color{\zcolor_use:n { fancy/chap }}\rule{3em}{2pt}\par}
        \vskip3\l__zfancy_unit_dim
        {\normalfont\l__zfancy_heading_font_tl
         \fontsize{32pt}{39pt}\selectfont\color{zfancyInk}\@title\par}
        \tl_if_blank:VF \l__zfancy_subtitle_tl
          {\vskip2\l__zfancy_unit_dim
           {\normalfont\l__zfancy_label_font_tl\large\color{zfancyMuted}
            \l__zfancy_subtitle_tl\par}}
        \vskip4\l__zfancy_unit_dim
        {\normalfont\l__zfancy_body_font_tl\large\@author\par}
        \vfill
        {\__zfancy_label:\color{zfancyMuted}\@date\par
         \l__zfancy_publisher_tl\par}
        \@thanks\par
        \setcounter{footnote}{\l__zfancy_saved_footnote_int}
        \global\let\@thanks\@empty
      }
  }
\zdefinetitlestyle { zfancy } { \ztex@maketitle }
\zsetuptitlestyle { zfancy }

\NewDocumentEnvironment{zfancyintro}{}
  {\par\addvspace{\l__zfancy_unit_dim}\normalfont\l__zfancy_body_font_tl
   \fontsize{13pt}{19pt}\selectfont\color{zfancyInk}\ignorespaces}
  {\par\addvspace{2\l__zfancy_unit_dim}}
\NewDocumentEnvironment{zfancyquote}{O{}}
  {\list{}{\rightmargin\leftmargin}\item\relax
   \color{zfancyMuted}\normalfont\l__zfancy_heading_font_tl\large\itshape\ignorespaces}
  {\par\tl_if_blank:nF {#1}
    {\smallskip{\__zfancy_label:\upshape\raggedleft #1\par}}\endlist}
\NewDocumentCommand \zfancynote {O{} +m}
  {
    \zparnote
      {\group_begin:\UseHook{ztex/fancy/note/before}
       \__zfancy_label:\color{zfancyMuted}
       \tl_if_blank:nF {#1}{{\bfseries\color{zfancyInk}#1\par\smallskip}}
       #2\par\UseHook{ztex/fancy/note/after}\group_end:}
  }

% Wide media are short, indivisible blocks.  Read logical parity from a delayed
% label IN the block; the page count during paragraph building can be stale.
\int_new:N \g__zfancy_wide_int
\int_new:N \l__zfancy_wide_page_int
\tl_new:N \l__zfancy_wide_label_tl
\box_new:N \l__zfancy_wide_box
\NewDocumentEnvironment{zfancywide}{+b}
  {
    \par\addvspace{2\l__zfancy_unit_dim}
    \int_gincr:N \g__zfancy_wide_int
    \tl_set:Ne \l__zfancy_wide_label_tl {zfancy-wide-\int_use:N \g__zfancy_wide_int}
    \int_set:Nn \l__zfancy_wide_page_int
      {\zpagevalue[0]{\l__zfancy_wide_label_tl}{page-number}}
    \zpageifrecordedTF{\l__zfancy_wide_label_tl}{}
      {\int_set_eq:NN \l__zfancy_wide_page_int \c@page}
    \hbox_set:Nn \l__zfancy_wide_box
      {\zpage_record:n {\l__zfancy_wide_label_tl}
       \begin{minipage}{\dim_eval:n {\linewidth+\marginparsep+\marginparwidth}}
         #1
       \end{minipage}}
    \hbox_to_wd:nn {\linewidth}
      {\if@twoside\int_if_even:nT {\l__zfancy_wide_page_int}{\hss}\fi
       \box_use_drop:N \l__zfancy_wide_box
       \if@twoside\int_if_odd:nT {\l__zfancy_wide_page_int}{\hss}\else\hss\fi}
    \par\addvspace{2\l__zfancy_unit_dim}
  }{}
% A rectangular illustration can occupy the outer column and part of the
% paragraph.  The par module owns geometry; fancy only supplies spacing.
\NewDocumentEnvironment{zfancywrap}{O{}+m+b}
  {\begin{zparwrap}
     [overhang=\dim_eval:n{\marginparwidth+\marginparsep},
      gap=\l__zfancy_unit_dim,#1]{#2}#3\end{zparwrap}}{}
\cs_new_protected:Npn \__zfancy_contents:
  {
    \clist_map_inline:nn {\part,\chapter,\section,\subsection,\subsubsection}
      {\cs_if_exist:NT ##1 {\zsetuptocformat {##1}
        {format=\normalfont\l__zfancy_body_font_tl\color{zfancyInk},
         name.format=\l__zfancy_label_font_tl\color{zfancyMuted},
         page.format=\__zfancy_label:\color{zfancyMuted},
         leader.content={},leader.fill=\fill,space.before=.5\l__zfancy_unit_dim}}}
    \clist_map_inline:nn {\part,\chapter}
      {\cs_if_exist:NT ##1 {\zsetuptocformat {##1}
        {format=\normalfont\l__zfancy_label_font_tl\bfseries\color{zfancyInk},
         space.before=1.5\l__zfancy_unit_dim}}}
  }
\cs_new_protected:Npn \__zfancy_body_setup:
  {
    \cs_set_protected:Npn \normalsize
      {\@setfontsize\normalsize{\l__zfancy_body_size_dim}{\l__zfancy_leading_dim}
       \abovedisplayskip=\l__zfancy_unit_dim plus 2pt
       \belowdisplayskip=\abovedisplayskip
       \abovedisplayshortskip=.5\l__zfancy_unit_dim plus 2pt
       \belowdisplayshortskip=\abovedisplayskip}
    \normalsize\l__zfancy_body_font_tl\color{zfancyInk}
    \parindent=\l__zfancy_indent_dim\parskip=\l__zfancy_parskip_skip
    \emergencystretch=1em\clubpenalty=3000\widowpenalty=3000\raggedbottom
    \microtypesetup{protrusion=true}
    \bool_if:NT \l__zfancy_lists_bool
      {
        \zsetupitemize [ each ] [ each ]
          {
            before    = \l__zfancy_unit_dim,
            after     = \l__zfancy_unit_dim,
            inbetween = .5\l__zfancy_unit_dim,
            margin    = 2em,
          }
        \zsetupitemize [ itemize ] [ 1 ]
          {
            symbol    = \textbullet,
            headcolor = \zcolor_use:n { fancy/chap },
          }
        \zsetupitemize [ enumerate ] [ 1 ]
          {
            symbol    = n,
            stopper   = .,
            headstyle = \l__zfancy_label_font_tl,
            headcolor = zfancyMuted,
          }
        \zsetupitemize [ description ] [ each ]
          {
            align      = nextline,
            margin     = 0pt,
            width      = 0pt,
            distance   = 0pt,
            itemindent = 0pt,
            headstyle  = \l__zfancy_label_font_tl\bfseries,
            headcolor  = zfancyInk,
          }
      }
    \bool_if:NT \l__zfancy_captions_bool
      {\abovecaptionskip=\l__zfancy_unit_dim
       \zcaptionformat{figure,table}
         {\__zfancy_label:\color{zfancyMuted}\raggedright\noindent
          {\bfseries ##1}\IfBlankF{##2}{.\enspace ##2}}}
    \bool_if:NT \l__zfancy_toc_bool {\__zfancy_contents:}
    \renewcommand\footnoterule
      {\kern-3pt{\color{\zcolor_use:n { fancy/chap }}
       \hrule width.15\columnwidth height.3pt}\kern2.7pt}
    \pagestyle{zfancy}
  }
\AddToHook{begindocument/end}[ztex/fancy]{\__zfancy_body_setup:}
\AddToHook{env/quote/begin}[ztex/fancy]{\color{zfancyMuted}}
\AddToHook{env/quote/end}[ztex/fancy]{\par}
\AddToHook{env/quotation/begin}[ztex/fancy]{\color{zfancyMuted}}
\AddToHook{env/quotation/end}[ztex/fancy]{\par}
\cs_new_protected:Npn \__zfancy_apply_palette:
  {
    \bool_if:NT \l__zfancy_theorems_bool
      {
        \clist_map_inline:nn
          {
            axiom, definition, theorem, lemma, corollary, proposition,
            remark, proof, exercise, example, solution, problem
          }
          { \zcolor_set_default:nn { thm/##1 } { fancy/chap } }
      }
    \clist_map_inline:nn { ref/link, ref/cite, ref/url }
      { \zcolor_set_default:nn { ##1 } { fancy/chap } }
  }
\ztex_commit_hook_gput:nnn { structure } { ztex/fancy/palette }
  { \__zfancy_apply_palette: }
