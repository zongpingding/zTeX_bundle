% ztex.cls
% Copyright 2024, 2025, 2026 Zongping Ding.
%
% This work may be distributed and/or modified under the conditions of the
% LaTeX Project Public License, either version 1.3 of this license or any
% later version.
% The latest version of this license is in
%                    http://www.latex-project.org/lppl.txt
% and version 1.3 or later is part of all distributions of LaTeX
% version 2005/12/01 or later.
%
% This work has the LPPL maintenance status `maintained'.
%
% The Current Maintainer of this work is Zongping Ding.
%
% This work consists of the files ztex.cls, ztex-base.cls,
% the modules:       ztex.module.box.tex,
%                    ztex.module.cmd.tex,
%                    ztex.module.color.tex,
%                    ztex.module.counter.tex,
%                    ztex.module.float.tex,
%                    ztex.module.font.tex,
%                    ztex.module.graphics.tex,
%                    ztex.module.item.tex,
%                    ztex.module.lang.tex,
%                    ztex.module.layer.tex,
%                    ztex.module.layout.tex,
%                    ztex.module.log.tex,
%                    ztex.module.page.tex,
%                    ztex.module.par.tex,
%                    ztex.module.pdfmanage.tex,
%                    ztex.module.ref.tex,
%                    ztex.module.sect.tex,
%                    ztex.module.shipout.tex,
%                    ztex.module.template.tex,
%                    ztex.module.thm.tex,
% and the libraries: ztex.library.alias.tex,
%                    ztex.library.cmd.tex,
%                    ztex.library.doc.tex,
%                    ztex.library.fancy.tex,
%                    ztex.library.pratt.tex,
%                    ztex.library.primitive.tex,
%                    ztex.library.slide.tex,
%                    ztex.library.thm.tex.
\ExplSyntaxOn
\NeedsTeXFormat{LaTeX2e}
\RequirePackage{expl3}
\gdef\ztex@d@te{2026/02/16}
\gdef\ztex@versi@n{1.3}
\tl_const:Nn   \c__ztex_class_name_tl    {ztex}
\tl_const:Nn   \c__ztex_class_version_tl {\ztex@versi@n}
\tl_const:Nn   \c__ztex_class_date_tl    {\ztex@d@te}
\tl_const:Nn \c__ztex_class_description_tl
  { Abstract~interface~layer~for~the~zTeX~document~class~family }
\ProvidesExplClass { ztex }
                   { \c__ztex_class_date_tl }
                   { \c__ztex_class_version_tl }
                   { \c__ztex_class_description_tl }
\prop_gput:Nnn \g_msg_module_type_prop { ztex } { Class }

% Early ztool bootstrap and strict DAG module/library loader.
\RequirePackage[box]{ztool}

\seq_new:N   \g__ztex_unit_loading_seq
\clist_new:N \g__ztex_unit_loaded_clist
\seq_new:N   \g__ztex_unit_order_seq
\prop_new:N  \g__ztex_unit_desc_prop
\prop_new:N  \g__ztex_subunit_prop
\prop_new:N  \g__ztex_unit_deps_prop
\prop_new:N  \g__ztex_unit_disable_prop
\tl_new:N    \g__ztex_current_unit_tl
\tl_new:N    \l__ztex_unit_pop_tl
\tl_new:N    \l__ztex_cycle_chain_tl

\clist_new:N \l__ztex_deps_ztool_clist
\clist_new:N \l__ztex_deps_pkg_clist
\clist_new:N \l__ztex_deps_mod_clist
\clist_new:N \l__ztex_deps_lib_clist
\clist_new:N \l__ztex_deps_disable_clist

\cs_new_protected:Npn \__ztex_boot_fatal:nnn #1#2#3
  {
    \cs_if_exist:NTF \zlog_fatal:nne
      { \zlog_fatal:nne { dag } { #1 } { #2 } }
      {
        \msg_new:nnn { ztex } { boot-#1 } { #3 }
        \msg_fatal:nn { ztex } { boot-#1 }
      }
  }

\cs_new_protected:Npn \__ztex_trace_unit:Nnn #1#2#3
  {
    \bool_if_exist:NT \g__zlog_trace_load_bool
      {
        \bool_if:NT \g__zlog_trace_load_bool
          { #1 { dag } { #2 } { #3 } }
      }
  }

\int_new:N \g__ztex_code_input_int
\seq_new:N \g__ztex_code_input_seq
\tl_new:N  \l__ztex_code_input_id_tl

\cs_new_protected:Npn \ztex_code_input:n #1
  {
    \bool_if:NTF \l__kernel_expl_bool
      { \__ztex_code_input:nn { #1 } { \c_true_bool } }
      { \__ztex_code_input:nn { #1 } { \c_false_bool } }
  }

\cs_new_protected:Npn \__ztex_code_input:nn #1#2
  {
    \int_gincr:N \g__ztex_code_input_int
    \seq_gpush:Ne \g__ztex_code_input_seq
      { \int_use:N \g__ztex_code_input_int }
    \cs_gset_eq:cN
      { __ztex_saved_syntax_\int_use:N \g__ztex_code_input_int : }
      \ExplSyntaxOff
    \cctab_begin:N \c_document_cctab
    \char_set_catcode_letter:n { 64 }
    \bool_set_false:N \l__kernel_expl_bool
    \ExplSyntaxOn
    \file_input:n { #1 }
    \ExplSyntaxOff
    \cctab_end:
    \seq_gpop:NN \g__ztex_code_input_seq \l__ztex_code_input_id_tl
    \cs_set_eq:Nc \ExplSyntaxOff
      { __ztex_saved_syntax_\l__ztex_code_input_id_tl : }
    \cs_undefine:c { __ztex_saved_syntax_\l__ztex_code_input_id_tl : }
    \bool_set:Nn \l__kernel_expl_bool { #2 }
  }

\cs_new_protected:Npn \__ztex_load_unit_file:nn #1#2
  {
    \file_if_exist:nTF { #1 / ztex.#1.#2.tex }
      {
        \__ztex_trace_unit:Nnn \zlog_info:nnn { loading } { #1:#2 }
        \seq_gput_right:Nn \g__ztex_unit_loading_seq { #1:#2 }
        \tl_gset:Nn \g__ztex_current_unit_tl { #1:#2 }
        \ztex_code_input:n { #1 / ztex.#1.#2.tex }
        \seq_gpop_right:NN \g__ztex_unit_loading_seq \l__ztex_unit_pop_tl
        \clist_gput_right:Nn \g__ztex_unit_loaded_clist { #1:#2 }
        \cs_gset_eq:cN { __ztex_loaded_#1:#2 } \c_empty_tl
        \seq_gput_right:Nn \g__ztex_unit_order_seq { #1:#2 }
      }
      {
        \__ztex_boot_fatal:nnn { not-found } { #1:#2 }
          { Unit~`#1:#2'~(#1/ztex.#1.#2.tex)~not~found. }
      }
  }

\cs_new_protected:Npn \__ztex_load_unit_one:nn #1#2
  {
    \clist_if_in:NnTF \g__ztex_unit_loaded_clist { #1:#2 }
      { \__ztex_trace_unit:Nnn \zlog_debug:nnn { skip-loaded } { #1:#2 } }
      {
        \seq_if_in:NnTF \g__ztex_unit_loading_seq { #1:#2 }
          {
            \tl_set:Ne \l__ztex_cycle_chain_tl
              { \seq_use:Nn \g__ztex_unit_loading_seq { ~->~ } ~->~ #1:#2 }
            \__ztex_boot_fatal:nnn { cycle }
              { \exp_not:V \l__ztex_cycle_chain_tl }
              { Circular~dependency~detected:~\l__ztex_cycle_chain_tl }
          }
          { \__ztex_load_unit_file:nn { #1 } { #2 } }
      }
  }

\cs_new_protected:Npn \__ztex_load_unit:nn #1#2
  { \clist_map_inline:nn { #2 } { \__ztex_load_unit_one:nn { #1 } { ##1 } } }

\cs_new_protected:Npn \__ztex_provide_unit:nnnn #1#2#3#4
  {
    \ProvidesExplFile { ztex.#1.#2.tex } { #3 } { \ztex@versi@n } { #4 }
    \tl_gset:Nn \g__ztex_current_unit_tl { #1:#2 }
    \prop_gput:Nnn \g__ztex_unit_desc_prop { #1:#2 } { #4 }
  }
\cs_new_protected:Npn \ztex_provide_module:nnn #1#2#3
  { \__ztex_provide_unit:nnnn { module } { #1 } { #2 } { #3 } }
\cs_new_protected:Npn \ztex_provide_library:nnn #1#2#3
  { \__ztex_provide_unit:nnnn { library } { #1 } { #2 } { #3 } }

\cs_new_protected:Npn \__ztex_provide_subunit:nnnnn #1#2#3#4#5
  {
    \ProvidesExplFile { ztex.#2-#3.tex } { #4 } { \ztex@versi@n } { #5 }
    \seq_if_in:NnF \g__ztex_unit_loading_seq { #1:#2 }
      {
        \clist_if_in:NnF \g__ztex_unit_loaded_clist { #1:#2 }
          {
            \__ztex_boot_fatal:nnn { orphan-subunit } { #1:#2:#3 }
              { Subunit~`#1:#2:#3'~loaded~without~parent~unit~`#1:#2'. }
          }
      }
    \prop_gput:Nnn \g__ztex_subunit_prop { #1:#2:#3 } { #5 }
  }
\cs_new_protected:Npn \ztex_provide_submodule:nnnn #1#2#3#4
  { \__ztex_provide_subunit:nnnnn { module } { #1 } { #2 } { #3 } { #4 } }
\cs_new_protected:Npn \ztex_provide_sublibrary:nnnn #1#2#3#4
  { \__ztex_provide_subunit:nnnnn { library } { #1 } { #2 } { #3 } { #4 } }

\keys_define:nn { ztex / deps }
  {
    ztool   .clist_set:N = \l__ztex_deps_ztool_clist,
    package .clist_set:N = \l__ztex_deps_pkg_clist,
    module  .clist_set:N = \l__ztex_deps_mod_clist,
    library .clist_set:N = \l__ztex_deps_lib_clist,
    disable .clist_set:N = \l__ztex_deps_disable_clist,
  }

\cs_new_protected:Npn \__ztex_register_disable:nn #1#2
  {
    \clist_map_inline:nn { #2 }
      {
        \prop_gput:Nnn \g__ztex_unit_disable_prop { ##1 } { #1 }
        \IfPackageLoadedTF { ##1 }
          { \zlog_fatal:nnnn { dag } { disabled-pkg } { ##1 } { #1 } }
          {
            \hook_gput_code:nnn { package / ##1 / before }
              { ztex / disable / #1 / ##1 }
              { \zlog_fatal:nnnn { dag } { disabled-pkg } { ##1 } { #1 } }
          }
      }
  }

\cs_new_protected:Npn \__ztex_apply_deps:nnnnnn #1#2#3#4#5#6
  {
    \prop_gput:Nnn \g__ztex_unit_deps_prop { #1 / ztool   } { #2 }
    \prop_gput:Nnn \g__ztex_unit_deps_prop { #1 / package } { #3 }
    \prop_gput:Nnn \g__ztex_unit_deps_prop { #1 / module  } { #4 }
    \prop_gput:Nnn \g__ztex_unit_deps_prop { #1 / library } { #5 }
    \prop_gput:Nnn \g__ztex_unit_deps_prop { #1 / disable } { #6 }
    \clist_if_empty:nF { #6 } { \__ztex_register_disable:nn { #1 } { #6 } }
    \clist_if_empty:nF { #2 } { \ztool_library_load:n { #2 } }
    \clist_if_empty:nF { #3 }
      { \clist_map_inline:nn { #3 } { \RequirePackage { ##1 } } }
    \clist_if_empty:nF { #4 } { \__ztex_load_unit:nn { module  } { #4 } }
    \clist_if_empty:nF { #5 } { \__ztex_load_unit:nn { library } { #5 } }
    \tl_gset:Nn \g__ztex_current_unit_tl { #1 }
  }
\cs_generate_variant:Nn \__ztex_apply_deps:nnnnnn { VVVVVV }

\cs_new_protected:Npn \ztex_require_deps:n #1
  {
    \clist_clear:N \l__ztex_deps_ztool_clist
    \clist_clear:N \l__ztex_deps_pkg_clist
    \clist_clear:N \l__ztex_deps_mod_clist
    \clist_clear:N \l__ztex_deps_lib_clist
    \clist_clear:N \l__ztex_deps_disable_clist
    \keys_set:nn { ztex / deps } { #1 }
    \__ztex_apply_deps:VVVVVV
      \g__ztex_current_unit_tl
      \l__ztex_deps_ztool_clist
      \l__ztex_deps_pkg_clist
      \l__ztex_deps_mod_clist
      \l__ztex_deps_lib_clist
      \l__ztex_deps_disable_clist
  }

\NewDocumentCommand \ztexloadmod { m }
  { \__ztex_load_unit:nn { module } { #1 } }
\NewDocumentCommand \ztexloadlib { m }
  { \__ztex_load_unit:nn { library } { #1 } }

\prg_new_conditional:Npnn \ztex_if_module_loaded:n #1 { p, T, F, TF }
  {
    \cs_if_exist:cTF { __ztex_loaded_module:#1 }
      { \prg_return_true: }
      { \prg_return_false: }
  }
\prg_new_conditional:Npnn \ztex_if_library_loaded:n #1 { p, T, F, TF }
  {
    \cs_if_exist:cTF { __ztex_loaded_library:#1 }
      { \prg_return_true: }
      { \prg_return_false: }
  }
\NewExpandableDocumentCommand \ztexifmodloadedTF { m m m }
  { \ztex_if_module_loaded:nTF { #1 } { #2 } { #3 } }
\NewExpandableDocumentCommand \ztexiflibloadedTF { m m m }
  { \ztex_if_library_loaded:nTF { #1 } { #2 } { #3 } }

% Four-stage deterministic preamble commit pipeline at env/document/before.
\hook_gput_code:nnn { env/document/before } { ztex/commit/stage/0 } { }
\hook_gput_code:nnn { env/document/before } { ztex/commit/stage/1 } { }
\hook_gput_code:nnn { env/document/before } { ztex/commit/stage/2 } { }
\hook_gput_code:nnn { env/document/before } { ztex/commit/stage/3 } { }
\hook_gput_code:nnn { env/document/before } { ztex/commit/stage/4 } { }
\DeclareHookRule { env/document/before }
  { ztex/commit/stage/0 } { < } { ztex/commit/stage/1 }
\DeclareHookRule { env/document/before }
  { ztex/commit/stage/1 } { < } { ztex/commit/stage/2 }
\DeclareHookRule { env/document/before }
  { ztex/commit/stage/2 } { < } { ztex/commit/stage/3 }
\DeclareHookRule { env/document/before }
  { ztex/commit/stage/3 } { < } { ztex/commit/stage/4 }

\cs_new_protected:Npn \__ztex_hook_rule:nnnn #1#2#3#4
  { \DeclareHookRule { #1 } { #2 } { #3 } { #4 } }
\cs_generate_variant:Nn \__ztex_hook_rule:nnnn { nnnV }

\prop_new:N \g__ztex_commit_bound_prop
\tl_new:N   \l__ztex_stage_start_tl
\tl_new:N   \l__ztex_stage_end_tl

\cs_new_protected:Npn \__ztex_set_stage_bounds:nn #1#2
  {
    \tl_set:Nn \l__ztex_stage_start_tl { ztex/commit/stage/#1 }
    \tl_set:Nn \l__ztex_stage_end_tl   { ztex/commit/stage/#2 }
  }

\cs_new_protected:Npn \__ztex_commit_stage_bounds:n #1
  {
    \str_case:nnF { #1 }
      {
        { lang-font }   { \__ztex_set_stage_bounds:nn { 0 } { 1 } }
        { layout-page } { \__ztex_set_stage_bounds:nn { 1 } { 2 } }
        { structure }   { \__ztex_set_stage_bounds:nn { 2 } { 3 } }
        { ref-hyper }   { \__ztex_set_stage_bounds:nn { 3 } { 4 } }
      }
      {
        \tl_clear:N \l__ztex_stage_start_tl
        \zlog_error:nnn { core } { invalid-commit-stage } { #1 }
      }
  }

\cs_new_protected:Npn \ztex_commit_hook_gput:nnn #1#2#3
  {
    \__ztex_commit_stage_bounds:n { #1 }
    \tl_if_empty:NF \l__ztex_stage_start_tl
      {
        \hook_gput_code:nnn { env/document/before } { #2 } { #3 }
        \prop_if_in:NnF \g__ztex_commit_bound_prop { #2 }
          {
            \prop_gput:Nnn \g__ztex_commit_bound_prop { #2 } { #1 }
            \__ztex_hook_rule:nnnV
              { env/document/before } { #2 } { > } \l__ztex_stage_start_tl
            \__ztex_hook_rule:nnnV
              { env/document/before } { #2 } { < } \l__ztex_stage_end_tl
          }
      }
  }
\cs_new_protected:Npn \ztex_commit_hook_gput:nn #1#2
  { \ztex_commit_hook_gput:nnn { #1 } { ztex/commit/#1 } { #2 } }

\cs_new_protected:Npn \ztex_hook_doc_begin:n #1
  { \hook_gput_code:nnn { begindocument } { ztex/doc/begin } { #1 } }
\cs_new_protected:Npn \ztex_hook_doc_end:n #1
  { \hook_gput_code:nnn { enddocument } { ztex/doc/end } { #1 } }

% Bootstrap root module log and register core diagnostics.
\__ztex_load_unit:nn { module } { log }

\cs_new_protected:Npn \ztex_keys_set:nn #1
  { \keys_set:nn { ztex / #1 } }

\zlog_define:nnn { dag } { cycle }
  {
    Circular~dependency~detected~while~loading~units:~#1.~
    Break~the~dependency~cycle~before~continuing.~\msg_line_context:
  }
\zlog_define:nnn { dag } { orphan-subunit }
  {
    Subunit~'#1'~was~loaded~without~its~parent~unit.~
    Load~the~parent~module~or~library~first.~\msg_line_context:
  }
\zlog_define:nnn { dag } { not-found }
  {
    Requested~unit~'#1'~cannot~be~found.~
    Check~spelling~and~installation~manifest.~\msg_line_context:
  }
\zlog_define:nnn { dag } { loading }
  { Loading~unit~'#1'.~\msg_line_context: }
\zlog_define:nnn { dag } { skip-loaded }
  {
    Unit~'#1'~already~loaded;~
    skipping~duplicate~request.~\msg_line_context:
  }
\zlog_define:nnn { dag } { disabled-pkg }
  {
    Package~'#1'~conflicts~with~unit~'#2'~and~cannot~be~loaded.~
    Remove~\string\usepackage{#1}.~\msg_line_context:
  }
\zlog_define:nnn { core } { invalid-commit-stage }
  {
    Unknown~commit~pipeline~stage~'#1'.~
    Valid~stages:~lang-font,~layout-page,~structure,~ref-hyper.~
    \msg_line_context:
  }
\zlog_define:nnn { core } { option-unknown }
  {
    Unknown~class~option~'\l_keys_key_str'.~
    Valid~class~switches:~draft,~final,~leqno,~fleqn.~
    Option~ignored.~\msg_line_context:
  }

\bool_new:N \l__ztex_opt_draft_bool
\bool_new:N \l__ztex_opt_leqno_bool
\bool_new:N \l__ztex_opt_fleqn_bool
\bool_new:N \g__ztex_concrete_class_bool
\bool_new:N \g__ztex_class_forbids_slide_bool
\str_new:N  \g__ztex_concrete_class_str

\zlog_define:nnn { core } { abstract-class-direct-use }
  {
    'ztex.cls'~is~an~abstract~interface~layer~and~cannot~be~used~directly.~
    Load~a~concrete~class~such~as~'zminimal',~'zarticle',~'zbook',~
    'zfancy',~or~'zbeamer'~instead.
  }

\cs_new_protected:Npn \ztex_declare_concrete_class:nn #1#2
  {
    \bool_gset_true:N \g__ztex_concrete_class_bool
    \str_gset:Nn \g__ztex_concrete_class_str { #1 }
    \str_if_eq:nnT { #2 } { non-slide }
      { \bool_gset_true:N \g__ztex_class_forbids_slide_bool }
  }

\cs_new_protected:Npn \ztex_class_input:n #1
  { \ztex_code_input:n { class/shared/#1 } }

\hook_gput_code:nnn { env/document/before } { ztex/core/abstract-guard }
  {
    \bool_if:NF \g__ztex_concrete_class_bool
      { \zlog_fatal:nn { core } { abstract-class-direct-use } }
  }
\DeclareHookRule { env/document/before }
  { ztex/core/abstract-guard } { < } { ztex/commit/stage/0 }

% Class switch definitions (strictly draft, final, leqno, fleqn).
\keys_define:nn { ztex }
  {
    draft   .code:n = { \bool_set_true:N \l__ztex_opt_draft_bool },
    draft   .value_forbidden:n = true,
    final   .code:n = { \bool_set_false:N \l__ztex_opt_draft_bool },
    final   .value_forbidden:n = true,
    leqno   .code:n = { \bool_set_true:N \l__ztex_opt_leqno_bool },
    leqno   .value_forbidden:n = true,
    fleqn   .code:n = { \bool_set_true:N \l__ztex_opt_fleqn_bool },
    fleqn   .value_forbidden:n = true,
    unknown .code:n = { \zlog_warn:nn { core } { option-unknown } },
  }

\ProcessKeyOptions [ ztex ]

% Self-contained kernel bootstrap and engine-appropriate font encoding.
\ExplSyntaxOff
\makeatletter
\input{ztex-bootstrap.tex}
\makeatother
\ExplSyntaxOn
\bool_if:NT \l__ztex_opt_draft_bool { \dim_set:Nn \overfullrule { 5pt } }
\bool_if:NT \l__ztex_opt_leqno_bool { \ExplSyntaxOff\makeatletter\input{leqno.clo}\makeatother\ExplSyntaxOn }
\bool_if:NT \l__ztex_opt_fleqn_bool { \ExplSyntaxOff\makeatletter\input{fleqn.clo}\makeatother\ExplSyntaxOn }
\sys_if_engine_pdftex:T
  { \RequirePackage [ T1 ] { fontenc } }

% Initial language state updated immediately by \zsetuplang.
\str_new:N \g__ztex_lang_str
\str_gset:Nn \g__ztex_lang_str { en }

% Core modules in DAG topological order.
\__ztex_load_unit:nn { module }
  {
    template, cmd, pdfmanage, color, counter,
    font, lang, item, graphics, box, columns,
    layout, shipout, layer, ref,
    sect, float, page, par, thm
  }

% Document logos and hologo integration.
\NewDocumentCommand\zTeX{s}
  {
    \IfBooleanTF{#1}
      {
        \__ztool_leave_vmode:
        \raise0.0894ex\hbox{z}
        \kern-0.4645ex\hbox{\TeX}
      }{
        \ztool_shrink_to_wd_and_ht_plus_dp:nnn
          {.9ex}{1.3ex}
          {
            \ztool_rotate:nn {89}{\(\aleph\)}
          } \kern-0.3423ex\hbox{\TeX}
      }
  }
\NewDocumentCommand\zLaTeX{s}
  {
    \IfBooleanTF{#1}
    {
      \__ztool_leave_vmode:
      \raise0.1ex\hbox{z}
      \kern-0.3ex\hbox{\LaTeX}
    }{
      L\kern -.375em
        {
          \lower-.4ex \hbox {
            \ztool_shrink_to_wd_and_ht_plus_dp:nnn
              {.9ex}{1.3ex}
              {
                \ztool_rotate:nn {88}{\(\aleph\)}
              }
          }
        } \kern -.05em\TeX
    }
  }
\let\ztex\zTeX
\let\zlatex\zLaTeX
\cs_new_protected:cpn { HoLogo@zTeX } #1 { \zTeX }
\cs_new_protected:cpn { HoLogo@ztex } #1 { \zTeX }
\cs_new_protected:cpn { HoLogo@zLaTeX } #1 { \zLaTeX }
\cs_new_protected:cpn { HoLogo@zlatex } #1 { \zLaTeX }
\cs_new:cpn { HoLogoBkm@zTeX } #1 { zTeX }
\cs_new:cpn { HoLogoBkm@ztex } #1 { zTeX }
\cs_new:cpn { HoLogoBkm@zLaTeX } #1 { zLaTeX }
\cs_new:cpn { HoLogoBkm@zlatex } #1 { zLaTeX }
