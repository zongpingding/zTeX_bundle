#!/usr/bin/env bash
set -euo pipefail

ENGINE="${1:-xelatex}"
JOB="mwe_zbook_bib_index"

"$ENGINE" -interaction=nonstopmode -halt-on-error "${JOB}.tex"
biber "${JOB}"
makeindex "${JOB}.idx"
"$ENGINE" -interaction=nonstopmode -halt-on-error "${JOB}.tex"
"$ENGINE" -interaction=nonstopmode -halt-on-error "${JOB}.tex"
