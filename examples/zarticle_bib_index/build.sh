#!/usr/bin/env bash
set -euo pipefail

ENGINE="${1:-xelatex}"
JOB="mwe_zarticle_bib_index"

"$ENGINE" -interaction=nonstopmode -halt-on-error "${JOB}.tex"
biber "${JOB}"
makeindex -s mwe-idx.ist main.idx
makeindex -s mwe-idx.ist sym.idx
"$ENGINE" -interaction=nonstopmode -halt-on-error "${JOB}.tex"
"$ENGINE" -interaction=nonstopmode -halt-on-error "${JOB}.tex"
