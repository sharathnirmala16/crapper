# Usage: sh run.sh [static|coverage|fuzz|all] [package ...]
#
# static    lines, complexity, and names against R itself; about a minute
# coverage  each package's tests under crapper's own command; up to an hour
# fuzz      broken code; about a minute
#
# Output goes to /out as well. Mount a directory there to keep it.
cd "$(dirname "$0")" || exit 1
what=${1:-all}
[ $# -gt 0 ] && shift
packages=${*:-ggplot2 shiny Matrix lme4 data.table dplyr knitr mlr3 Seurat survival}
out=${OUT:-/out}
source=${PACKAGES:-/packages}
python=${PYTHON:-/venv/bin/python}
jobs=${JOBS:-5}
mkdir -p "$out"
export out source python

static() {
  for p in $packages; do
    (
      Rscript static.R "$source/$p" > "$out/$p.static.tsv" &&
        $python static.py "$source/$p" "$out/$p.static.tsv" > "$out/$p.static.txt" 2>&1
      Rscript names.R "$p" > "$out/$p.names.tsv" 2> "$out/$p.names.err" &&
        $python names.py "$source/$p" "$out/$p.names.tsv" > "$out/$p.names.txt" 2>&1
    ) &
  done
  wait
  for p in $packages; do cat "$out/$p.static.txt"; done
  for p in $packages; do cat "$out/$p.names.txt"; done
}

coverage() {
  # Timings and random numbers vary, so the scores do too. The comparisons do not.
  export MAKEFLAGS=-j4 OMP_NUM_THREADS=2 TESTTHAT_CPUS=2
  echo "$packages" | tr ' ' '\n' | xargs -P "$jobs" -I{} sh -c '
    p=$1
    rm -rf "$source/$p/target" "$out/$p.rds"
    start=$(date +%s)
    KEEP_COV="$out/$p.rds" R_PROFILE_USER="$PWD/keep.R" timeout "${LIMIT:-5400}" \
      $python -m crapper --root "$source/$p" R > "$out/$p.crap.txt" 2> "$out/$p.log"
    {
      echo "$p: crapper exit $?, $(($(date +%s) - start))s"
      Rscript percent.R "$out/$p.rds" "$source/$p" > "$out/$p.percent.tsv" &&
        $python percent.py "$source/$p" "$out/$p.percent.tsv" &&
        $python ran.py "$source/$p"
    } > "$out/$p.coverage.txt" 2>&1
    cat "$out/$p.coverage.txt"
  ' sh {}
}

fuzz() {
  $python fuzz.py 40 7 "$source" &
  $python fuzz.py 40 99 "$source" &
  wait
}

case $what in
  static | coverage | fuzz) $what ;;
  all) static; fuzz; coverage ;;
  *) sed -n '2,8p' "$0"; exit 2 ;;
esac
