% This is file 'zelegantbook.cls' of ztex bundle.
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
\ProvidesExplClass{zelegantbook}{2026/12/02}{1.3}
  {ElegantBook-style concrete document class built on native zTeX interfaces}

\tl_new:N   \l__zeb_color_tl
\tl_new:N   \l__zeb_mode_tl
\tl_new:N   \l__zeb_device_tl
\tl_new:N   \l__zeb_toc_tl
\tl_new:N   \l__zeb_titlestyle_tl
\tl_new:N   \l__zeb_thmcnt_tl
\bool_new:N \l__zeb_marginpar_bool
\bool_new:N \l__zeb_usesamecnt_bool
\bool_new:N \l__zeb_noanswer_bool

\tl_set:Nn \l__zeb_color_tl      { blue }
\tl_set:Nn \l__zeb_mode_tl       { fancy }
\tl_set:Nn \l__zeb_device_tl     { normal }
\tl_set:Nn \l__zeb_toc_tl        { onecol }
\tl_set:Nn \l__zeb_titlestyle_tl { hang }
\tl_set:Nn \l__zeb_thmcnt_tl     { chapter }

\DeclareKeys [ zelegantbook ]
  {
    blue       .code:n = { \tl_set:Nn \l__zeb_color_tl { blue } },
    blue       .value_forbidden:n = true,
    green      .code:n = { \tl_set:Nn \l__zeb_color_tl { green } },
    green      .value_forbidden:n = true,
    cyan       .code:n = { \tl_set:Nn \l__zeb_color_tl { cyan } },
    cyan       .value_forbidden:n = true,
    gray       .code:n = { \tl_set:Nn \l__zeb_color_tl { gray } },
    gray       .value_forbidden:n = true,
    black      .code:n = { \tl_set:Nn \l__zeb_color_tl { black } },
    black      .value_forbidden:n = true,
    fancy      .code:n = { \tl_set:Nn \l__zeb_mode_tl { fancy } },
    fancy      .value_forbidden:n = true,
    simple     .code:n = { \tl_set:Nn \l__zeb_mode_tl { simple } },
    simple     .value_forbidden:n = true,
    normal     .code:n = { \tl_set:Nn \l__zeb_device_tl { normal } },
    normal     .value_forbidden:n = true,
    pad        .code:n = { \tl_set:Nn \l__zeb_device_tl { pad } },
    pad        .value_forbidden:n = true,
    onecol     .code:n = { \tl_set:Nn \l__zeb_toc_tl { onecol } },
    onecol     .value_forbidden:n = true,
    twocol     .code:n = { \tl_set:Nn \l__zeb_toc_tl { twocol } },
    twocol     .value_forbidden:n = true,
    hang       .code:n = { \tl_set:Nn \l__zeb_titlestyle_tl { hang } },
    hang       .value_forbidden:n = true,
    display    .code:n = { \tl_set:Nn \l__zeb_titlestyle_tl { display } },
    display    .value_forbidden:n = true,
    chapter    .code:n = { \tl_set:Nn \l__zeb_thmcnt_tl { chapter } },
    chapter    .value_forbidden:n = true,
    section    .code:n = { \tl_set:Nn \l__zeb_thmcnt_tl { section } },
    section    .value_forbidden:n = true,
    marginpar  .bool_set:N = \l__zeb_marginpar_bool,
    usesamecnt .bool_set:N = \l__zeb_usesamecnt_bool,
    noanswer   .bool_set:N = \l__zeb_noanswer_bool,
    unknown    .code:n = { \PassOptionsToClass { \CurrentOption } { ztex } },
  }
\ProcessKeyOptions [ zelegantbook ]

\LoadClass{ztex}
\ztex_declare_concrete_class:nn { zelegantbook } { non-slide }

\ztex_class_input:n { ztex.class-lang-dicts.tex }
\ztex_class_input:n { ztex.class-font-presets.tex }
\ztex_class_input:n { ztex.class-page-defaults.tex }
\ztex_class_input:n { ztex.class-ref-types.tex }
\ztex_class_input:n { ztex.class-floats.tex }
\ztex_class_input:n { ztex.class-item-ltx.tex }
\ztex_class_input:n { ztex.class-thm-math.tex }
\ztex_class_input:n { ztex.class-palettes.tex }
\ztex_class_input:n { ztex.class-sect-book.tex }
\ztex_class_input:n { ztex.class-book-matter.tex }

\ztexloadlib{thm}
\RequirePackage{tikz}
\usetikzlibrary{shadows}
\RequirePackage{manfnt}

\ProvideDocumentCommand \appendix { } { \appmatter }

% Five ElegantBook color themes via native ztex color slots.
\definecolor{winered}{rgb}{0.5,0,0}
\definecolor{ebdark}{RGB}{18,29,57}
\cs_new_protected:Npn \__zeb_apply_color:n #1
  {
    \str_case:enF { #1 }
      {
        { green }
          {
            \definecolor{structurecolor}{RGB}{0,120,2}
            \definecolor{main}{RGB}{0,120,2}
            \definecolor{second}{RGB}{230,90,7}
            \definecolor{third}{RGB}{0,160,152}
          }
        { cyan }
          {
            \definecolor{structurecolor}{RGB}{31,186,190}
            \definecolor{main}{RGB}{59,180,5}
            \definecolor{second}{RGB}{175,153,8}
            \definecolor{third}{RGB}{244,105,102}
          }
        { blue }
          {
            \definecolor{structurecolor}{RGB}{60,113,183}
            \definecolor{main}{RGB}{0,166,82}
            \definecolor{second}{RGB}{255,134,24}
            \definecolor{third}{RGB}{0,174,247}
          }
        { gray }
          {
            \definecolor{structurecolor}{RGB}{150,150,150}
            \definecolor{main}{RGB}{150,150,150}
            \definecolor{second}{RGB}{150,150,150}
            \definecolor{third}{RGB}{150,150,150}
          }
        { black }
          {
            \definecolor{structurecolor}{RGB}{0,0,0}
            \definecolor{main}{RGB}{0,0,0}
            \definecolor{second}{RGB}{0,0,0}
            \definecolor{third}{RGB}{0,0,0}
          }
      }
      {
        \definecolor{structurecolor}{RGB}{60,113,183}
        \definecolor{main}{RGB}{0,166,82}
        \definecolor{second}{RGB}{255,134,24}
        \definecolor{third}{RGB}{0,174,247}
      }
    \colorlet{coverlinecolor}{second}
    \zsetupcolor
      {
        ref/link        = winered,
        thm/definition  = main,
        thm/theorem     = second,
        thm/lemma       = second,
        thm/corollary   = second,
        thm/axiom       = second,
        thm/postulate   = second,
        thm/proposition = third,
        thm/remark      = second,
        thm/proof       = second,
        thm/example     = main,
        thm/exercise    = main,
        thm/problem     = main,
        thm/solution    = main,
      }
  }

% Device & page layout via native ztex layout module.
\cs_new_protected:Npn \__zeb_apply_layout:
  {
    \str_if_eq:VnTF \l__zeb_device_tl { pad }
      {
        \zsetuplayout
          {
            paper-width = 7.5in, paper-height = 10in,
            sides = twoside, open = any,
            margin = 16mm, head-height = 15pt, head-sep = 6mm, foot-skip = 4mm,
          }
      }
      {
        \bool_if:NTF \l__zeb_marginpar_bool
          {
            \zsetuplayout
              {
                paper = a4, sides = twoside, open = any,
                top = 25.4mm, bottom = 25.4mm, inner = 20mm, outer = 70mm,
                margin-note-width = 50mm, margin-note-sep = 5mm,
                head-height = 15pt, head-sep = 8mm, foot-skip = 12mm,
              }
          }
          {
            \zsetuplayout
              {
                paper = a4, sides = twoside, open = any,
                top = 25.4mm, bottom = 25.4mm, inner = 20mm, outer = 20mm,
                head-height = 15pt, head-sep = 8mm, foot-skip = 12mm,
              }
          }
      }
  }

% Localized labels (en / cn / fr) synced with active ztex lang.
\cs_new:Npn \__zeb_label:nnn #1#2#3
  {
    \str_case:VnF \g__ztex_lang_str
      {
        { cn } { #2 }
        { fr } { #3 }
      }
      { #1 }
  }
\NewExpandableDocumentCommand \zebnotename { }
  { \__zeb_label:nnn { Note } { 笔记 } { Remarque } }
\NewExpandableDocumentCommand \zebassumptionname { }
  { \__zeb_label:nnn { Assumption } { 假设 } { Hypoth\`ese } }
\NewExpandableDocumentCommand \zebconclusionname { }
  { \__zeb_label:nnn { Conclusion } { 结论 } { Conclusion } }
\NewExpandableDocumentCommand \zebpropertyname { }
  { \__zeb_label:nnn { Property } { 性质 } { Propri\'et\'e } }
\NewExpandableDocumentCommand \zebintroductionname { }
  { \__zeb_label:nnn { In~This~Chapter } { 内容提要 } { Dans~ce~chapitre } }
\NewExpandableDocumentCommand \zebproblemsetname { }
  { \__zeb_label:nnn { Exercises } { 习题 } { Exercices } }
\NewExpandableDocumentCommand \zebversionname { }
  { \__zeb_label:nnn { Version:~ } { 版本： } { Version~:~ } }
\NewExpandableDocumentCommand \zebauthorlabel { }
  { \__zeb_label:nnn { Author:~ } { 作者： } { Auteur~:~ } }
\NewExpandableDocumentCommand \zebinstitutelabel { }
  { \__zeb_label:nnn { Institute:~ } { 组织： } { Institut~:~ } }
\NewExpandableDocumentCommand \zebdatelabel { }
  { \__zeb_label:nnn { Date:~ } { 时间： } { Date~:~ } }
\NewExpandableDocumentCommand \zebchapterprefix { }
  {
    \zbookifappendixTF
      { \__zeb_label:nnn { Appendix~\thechapter } { 附录~\thechapter } { Annexe~\thechapter } }
      { \__zeb_label:nnn { Chapter~\thechapter } { 第~\thechapter{}~章 } { Chapitre~\thechapter } }
  }

% Native page style (zero fancyhdr).
\cs_new_protected:Npn \__zeb_running_head:
  {
    \if@twoside
      \int_if_odd:nTF { \c@page } { \ztexrightmark } { \ztexleftmark }
    \else
      \ztexrightmark
    \fi
  }
\zdefinepagestyle { zelegantbook }
  {
    head-format = { \color{structurecolor}\small },
    foot-format = { \color{structurecolor}\small },
    inner-head = { },
    outer-head = { \__zeb_running_head: },
    center-foot = { \thepage },
    head-outer-width = fill,
    head-rule-width = 0.4pt,
    head-rule-gap = 4pt,
    head-rule-color = structurecolor,
  }
\DeclareDocumentCommand { \chaptermark } { m }
  { \zsect_mark_insert:nn { chapter } { \zebchapterprefix \, #1 } }
\DeclareDocumentCommand { \sectionmark } { m }
  { \zsect_mark_insert:nn { section } { \thesection \, #1 } }
\zsetuppagestyle { plain.zelegantbook }
  {
    inner-head = { }, outer-head = { },
    inner-foot = { }, center-foot = { }, outer-foot = { },
    head-rule-width = 0pt, foot-rule-width = 0pt,
  }
\tl_gset:Nn \g_zbook_front_pagestyle_tl { zelegantbook }
\tl_gset:Nn \g_zbook_main_pagestyle_tl  { zelegantbook }
\tl_gset:Nn \g_zbook_back_pagestyle_tl  { zelegantbook }
\tl_gset:Nn \g_zbook_app_pagestyle_tl   { zelegantbook }
\pagestyle{zelegantbook}

% Native sectioning styles (zero titlesec).
\cs_new_protected:Npn \__zeb_apply_sect_styles:
  {
    \setcounter{secnumdepth}{5}
    \str_if_eq:VnTF \l__zeb_titlestyle_tl { display }
      {
        \zsetupsectformat \chapter
          {
            explicit = false, type = top, pagestyle = plain.zelegantbook,
            space.before = 0pt, space.after = 1.3\baselineskip, space.left = 0pt,
            title.format = \centering\LARGE\bfseries\color{structurecolor},
            num = \zebchapterprefix,
            num.before = { },
            num.format = \centering\LARGE\bfseries\color{structurecolor},
            num.after = \par\nobreak\vskip .4\baselineskip,
            num.sep = 0pt, hang = false, afterindent = false,
          }
      }
      {
        \zsetupsectformat \chapter
          {
            explicit = false, type = top, pagestyle = plain.zelegantbook,
            space.before = 0pt, space.after = 1.3\baselineskip, space.left = 0pt,
            title.format = \centering\LARGE\bfseries\color{structurecolor},
            num = \zebchapterprefix,
            num.before = { },
            num.format = \LARGE\bfseries\color{structurecolor},
            num.sep = .75em, hang = false, afterindent = false,
          }
      }
    \zsetupsectformat* \chapter
      {
        explicit = false, type = top, pagestyle = plain.zelegantbook,
        space.before = 0pt, space.after = 1.3\baselineskip, space.left = 0pt,
        title.format = \centering\LARGE\bfseries\color{structurecolor},
        afterindent = false,
      }
    \zsetupsectformat \section
      {
        explicit = false, type = normal, hang = true, space.left = 0pt,
        space.before = 1.6\baselineskip, space.after = .6\baselineskip,
        title.format = \Large\bfseries\color{structurecolor},
        num.format = \Large\bfseries\color{structurecolor},
        num.sep = .5em, afterindent = false,
      }
    \zsetupsectformat* \section
      {
        explicit = false, type = normal, space.left = 0pt,
        space.before = 1.6\baselineskip, space.after = .6\baselineskip,
        title.format = \Large\bfseries\color{structurecolor},
        afterindent = false,
      }
    \zsetupsectformat \subsection
      {
        explicit = false, type = normal, hang = true, space.left = 0pt,
        space.before = 1.2\baselineskip, space.after = .4\baselineskip,
        title.format = \large\bfseries\color{structurecolor},
        num.format = \large\bfseries\color{structurecolor},
        num.sep = .5em, afterindent = false,
      }
    \zsetupsectformat \subsubsection
      {
        explicit = false, type = normal, hang = true, space.left = 0pt,
        space.before = \baselineskip, space.after = .3\baselineskip,
        title.format = \normalsize\bfseries\color{structurecolor},
        num.format = \normalsize\bfseries\color{structurecolor},
        num.sep = .5em, afterindent = false,
      }
  }

% Native theorem environments (style=elegant via zframed + TikZ, zero tcolorbox).
\zdefinethmenv[theorem]{postulate}
\zsetupthmname{en}{postulate=Postulate}
\zsetupthmname{cn}{postulate=公设}
\zsetupthmname{fr}{postulate=Postulat}

\cs_new_protected:Npn \__zeb_apply_thm:
  {
    \exp_args:Ne \zsetupthm
      {
        parent = \l__zeb_thmcnt_tl,
        sharecnt = \bool_if:NTF \l__zeb_usesamecnt_bool { true } { false },
      }
    \str_if_eq:VnTF \l__zeb_mode_tl { simple }
      { \zsetupthm { style = plain } }
      {
        \zsetupthm
          {
            style = elegant,
            icons =
              {
                definition  = $\clubsuit$,
                theorem     = $\heartsuit$,
                lemma       = $\heartsuit$,
                corollary   = $\heartsuit$,
                axiom       = $\heartsuit$,
                postulate   = $\heartsuit$,
                proposition = $\spadesuit$,
              },
          }
      }
  }

% TikZ visual icons replicating official ElegantBook details.
\NewDocumentCommand \zebitemi { }
  { \tikz [ baseline = -0.55ex ] \draw [ ball~color = structurecolor, draw = none ] circle~(2pt); }
\NewDocumentCommand \zebitemii { }
  { \tikz [ baseline = -0.55ex ] \draw [ fill = structurecolor, draw = none, circular~drop~shadow ] circle~(2pt); }
\NewDocumentCommand \zebitemiii { }
  { \tikz [ baseline = -0.55ex ] \draw [ fill = structurecolor, draw = none ] circle~(2pt); }
\NewDocumentCommand \zebintroitem { }
  {
    \tikz [ baseline = 0pt ]
      {
        \fill [ structurecolor ] (0.26ex, -0.14ex) rectangle~(1.41ex, 1.01ex);
        \draw [ draw = structurecolor, fill = white, line~width = 0.5pt ]
          (0pt, 0.12ex) rectangle~(1.15ex, 1.27ex);
      }
  }

% Lightweight semantic callout environments.
\NewDocumentEnvironment { note } { }
  {
    \par\noindent\makebox[-3pt][r]{\scriptsize\color{red!90}\textdbend\quad}%
    \textcolor{second}{\textbf{\zebnotename}\;}\itshape
  }
  { \par }
\NewDocumentEnvironment { assumption } { }
  { \par\noindent\textcolor{third}{\textbf{\zebassumptionname}\;} \itshape }
  { \par }
\NewDocumentEnvironment { conclusion } { }
  { \par\noindent\textcolor{third}{\textbf{\zebconclusionname}\;} \itshape }
  { \par }
\NewDocumentEnvironment { property } { }
  { \par\noindent\textcolor{third}{\textbf{\zebpropertyname}\;} \itshape }
  { \par }
\NewDocumentEnvironment { custom } { m }
  { \par\noindent\textcolor{third}{\textbf{#1}\;} \itshape }
  { \par }

% Native breakable introduction box (top/bottom rules only, no left/right border).
\cs_new_protected:Npn \__zeb_intro_decor:n #1
  {
    \exp_args:Nne \str_if_in:nnT { ,whole,first, } { ,\zframestate, }
      {
        \zframeput [ anchor = north-west ] { frame/north-west }
          { \textcolor{structurecolor}{\rule{\zframewidth}{0.5pt}} }
        \zframeput [ anchor = center ] { frame/north }
          { \colorbox{structurecolor}{\color{white}\bfseries\small\ #1\ } }
      }
    \exp_args:Nne \str_if_in:nnT { ,whole,last, } { ,\zframestate, }
      {
        \zframeput [ anchor = south-west ] { frame/south-west }
          { \textcolor{structurecolor}{\rule{\zframewidth}{0.5pt}} }
      }
  }
\NewDocumentEnvironment { introduction } { O{\zebintroductionname} }
  {
    \par\addvspace{8pt}
    \begin{zframecolumns}
      [
        style = background,
        background = structurecolor!10,
        padding = { 12pt, 10pt, 8pt, 10pt },
        whole/extra-top = 8pt,
        first/extra-top = 8pt,
        decoration = { \__zeb_intro_decor:n { #1 } },
      ]{2}
      \cs_if_exist:NTF \kaishu { \kaishu } { \itshape }
      \zsetupitemize [ itemize ] [ 1 ] { symbol = \zebintroitem }
      \begin{itemize}
  }
  {
      \end{itemize}
    \end{zframecolumns}
    \par\addvspace{6pt}
  }

% Native problemset environment (no adforn required).
\NewDocumentEnvironment { problemset }
  { O{\texorpdfstring{\zebchapterprefix\;\zebproblemsetname}{\zebchapterprefix\space\zebproblemsetname}} }
  {
    \par\vspace*{10pt}
    \begin{center}
      \addcontentsline{toc}{section}{#1}
      \zsectmarkinsert{section}{#1}
      \textcolor{structurecolor}{\Large\bfseries\ensuremath{\star\;\star}\;#1\;\ensuremath{\star\;\star}}
    \end{center}
    \begin{enumerate}
  }
  {
    \end{enumerate}
  }

% Native list & caption defaults (zero enumitem / caption.sty).
\zsetupitemize { packed = true }
\zsetupitemize [ itemize ] [ 1 ] { symbol = \zebitemi }
\zsetupitemize [ itemize ] [ 2 ] { symbol = \zebitemii }
\zsetupitemize [ itemize ] [ 3 ] { symbol = \zebitemiii }
\abovecaptionskip = 3pt
\zcaptionformat { figure, table }
  { \centering{\bfseries\color{structurecolor}#1}\IfBlankF{#2}{\enspace #2} }

% Cover metadata & native title style via \zdefinetitlestyle.
\tl_new:N \g__zeb_subtitle_tl
\tl_new:N \g__zeb_institute_tl
\tl_new:N \g__zeb_version_tl
\tl_new:N \g__zeb_bioinfo_tl
\tl_new:N \g__zeb_extrainfo_tl
\tl_new:N \g__zeb_cover_tl
\tl_new:N \g__zeb_logo_tl

\NewDocumentCommand \subtitle  { m } { \tl_gset:Nn \g__zeb_subtitle_tl  { #1 } }
\NewDocumentCommand \institute { m } { \tl_gset:Nn \g__zeb_institute_tl { #1 } }
\NewDocumentCommand \version   { m } { \tl_gset:Nn \g__zeb_version_tl   { #1 } }
\NewDocumentCommand \bioinfo   { m m } { \tl_gset:Nn \g__zeb_bioinfo_tl { #1:~#2 } }
\NewDocumentCommand \extrainfo { m } { \tl_gset:Nn \g__zeb_extrainfo_tl { #1 } }
\NewDocumentCommand \cover     { m } { \tl_gset:Nn \g__zeb_cover_tl     { #1 } }
\NewDocumentCommand \logo      { m } { \tl_gset:Nn \g__zeb_logo_tl      { #1 } }

\zdefinelayer { zelegantbook/cover-logo }
  {
    region = paper, phase = page-foreground,
    at = south-east, anchor = south-east,
    xshift = -0.8in, yshift = -1.5in,
    contents =
      {
        \tl_if_empty:NF \g__zeb_logo_tl
          { \includegraphics [ width = 4.2cm ] { \tl_use:N \g__zeb_logo_tl } }
      },
  }

\box_new:N \l__zeb_cover_img_box
\zdefinetitlestyle { zelegantbook }
  {
    \zlayoutchange { margin = 0pt }
    \zpage_cover_page:n
      {
        \setlength{\parindent}{0pt}
      \tl_if_empty:NTF \g__zeb_cover_tl
        { \textcolor{structurecolor!18}{\rule{\linewidth}{0.54\paperheight}} }
        {
          \hbox_set:Nn \l__zeb_cover_img_box
            { \includegraphics [ height = 0.54\paperheight ] { \tl_use:N \g__zeb_cover_tl } }
          \dim_compare:nNnTF { \box_wd:N \l__zeb_cover_img_box } < { \linewidth }
            {
              \vbox_to_ht:nn { 0.54\paperheight }
                {
                  \vss
                  \hbox_to_wd:nn { \linewidth }
                    {
                      \hss
                      \includegraphics [ width = \linewidth, height = 0.54\paperheight, keepaspectratio ]
                        { \tl_use:N \g__zeb_cover_tl }
                      \hss
                    }
                  \vss
                }
            }
            {
              \hbox_to_wd:nn { \linewidth }
                { \hss \box_use_drop:N \l__zeb_cover_img_box \hss }
            }
        }
      \par\nointerlineskip
      {\color{coverlinecolor}\rule{\linewidth}{0.48in}}
      \par\vspace{3.5ex}
      \hspace*{2.4em}%
      \parbox{0.84\textwidth}{\bfseries\Huge \@title\par}
      \tl_if_empty:NF \g__zeb_subtitle_tl
        {
          \par\vspace{1.6ex}
          \hspace*{2.4em}%
          \parbox{0.84\textwidth}{\color{darkgray}\bfseries\Large \tl_use:N \g__zeb_subtitle_tl\par}
        }
      \par\vspace{2.4ex}
      \noindent\hspace*{2.4em}%
      \begin{minipage}[c]{0.56\linewidth}
        \color{gray}\small
        \renewcommand{\arraystretch}{1.28}
        \begin{tabular}{@{}p{\linewidth}@{}}
          \ifx\@author\@empty\else \zebauthorlabel \@author \\ \fi
          \tl_if_empty:NF \g__zeb_institute_tl { \zebinstitutelabel \tl_use:N \g__zeb_institute_tl \\ }
          \ifx\@date\@empty\else \zebdatelabel \@date \\ \fi
          \tl_if_empty:NF \g__zeb_version_tl   { \zebversionname \tl_use:N \g__zeb_version_tl \\ }
          \tl_if_empty:NF \g__zeb_bioinfo_tl   { \tl_use:N \g__zeb_bioinfo_tl \\ }
        \end{tabular}
      \end{minipage}\hfill
      \begin{minipage}[c]{0.26\linewidth}
        \centering
        \tl_if_empty:NF \g__zeb_logo_tl
          { \includegraphics [ width = \linewidth, height = 3.6cm, keepaspectratio ] { \tl_use:N \g__zeb_logo_tl } }
      \end{minipage}\hspace*{2.4em}%
      \par\vfill
      \tl_if_empty:NF \g__zeb_extrainfo_tl
        {
          \hbox_to_wd:nn { \linewidth }
            {
              \hss
              \parbox{0.78\textwidth}{\centering\small\cs_if_exist:NTF \kaishu { \kaishu } { \itshape } \tl_use:N \g__zeb_extrainfo_tl}
              \hss
            }
          \par\vspace*{0.05\paperheight}
        }
      }
    \zlayoutreset
  }
\zsetuptitlestyle { zelegantbook }

% Public preamble configuration interface via \ztex_keys_define:nn.
\ztex_keys_define:nn { elegantbook }
  {
    color      .tl_set:N   = \l__zeb_color_tl,
    mode       .tl_set:N   = \l__zeb_mode_tl,
    device     .tl_set:N   = \l__zeb_device_tl,
    toc        .tl_set:N   = \l__zeb_toc_tl,
    titlestyle .tl_set:N   = \l__zeb_titlestyle_tl,
    thmcnt     .tl_set:N   = \l__zeb_thmcnt_tl,
    marginpar  .bool_set:N = \l__zeb_marginpar_bool,
    usesamecnt .bool_set:N = \l__zeb_usesamecnt_bool,
    noanswer   .bool_set:N = \l__zeb_noanswer_bool,
  }
\NewDocumentCommand \zsetupelegantbook { m }
  {
    \ztex_keys_set:nn { elegantbook } { #1 }
    \__zeb_apply_all:
  }

\cs_new_protected:Npn \__zeb_apply_all:
  {
    \__zeb_apply_color:n { \l__zeb_color_tl }
    \__zeb_apply_layout:
    \__zeb_apply_sect_styles:
    \__zeb_apply_thm:
  }

\__zeb_apply_all:

\cs_new_eq:NN \__zeb_orig_tableofcontents: \tableofcontents
\hook_gput_code:nnn { begindocument/before } { ztex/zelegantbook }
  {
    \str_if_eq:VnTF \l__zeb_toc_tl { twocol }
      {
        \cs_set_protected:Npn \tableofcontents
          {
            \thispagestyle{plain.zelegantbook}
            \multicolcontents{2}
          }
      }
      {
        \cs_set_protected:Npn \tableofcontents
          {
            \thispagestyle{plain.zelegantbook}
            \__zeb_orig_tableofcontents:
          }
      }
    \bool_if:NT \l__zeb_noanswer_bool
      {
        \cs_if_exist:NTF \excludecomment
          {
            \excludecomment{solution}
            \excludecomment{proof}
          }
          {
            \RenewDocumentEnvironment { solution } { +b } { } { }
            \RenewDocumentEnvironment { proof } { +b } { } { }
          }
      }
  }
