# Usage: sh run.sh [static|coverage|fuzz|all] [package ...]
#
# static    lines, complexity, and names against R itself; about a minute
# coverage  each package's tests under crapper's own command; up to an hour
# fuzz      broken code; about a minute
#
# Exits 1 when a comparison differs or does not run. names.py and ran.py list
# differences for reading, and those do not count.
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

# `wait` alone forgets how a background job ended.
wait_each() {
  failed=0
  for pid in "$@"; do wait "$pid" || failed=1; done
  return $failed
}

static_one() {
  bad=0
  { Rscript static.R "$source/$1" > "$out/$1.static.tsv" &&
    $python static.py "$source/$1" "$out/$1.static.tsv"; } > "$out/$1.static.txt" 2>&1 || bad=1
  { Rscript names.R "$1" > "$out/$1.names.tsv" &&
    $python names.py "$source/$1" "$out/$1.names.tsv"; } > "$out/$1.names.txt" 2>&1 || bad=1
  return $bad
}

static() {
  pids=
  for p in $packages; do
    static_one "$p" &
    pids="$pids $!"
  done
  wait_each $pids
  result=$?
  for p in $packages; do cat "$out/$p.static.txt"; done
  for p in $packages; do cat "$out/$p.names.txt"; done
  return $result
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
    status=$?
    {
      echo "$p: crapper exit $status, $(($(date +%s) - start))s"
      Rscript percent.R "$out/$p.rds" "$source/$p" > "$out/$p.percent.tsv" &&
        $python percent.py "$source/$p" "$out/$p.percent.tsv" &&
        $python ran.py "$source/$p" || status=1
    } > "$out/$p.coverage.txt" 2>&1
    cat "$out/$p.coverage.txt"
    exit $status
  ' sh {}
}

fuzz() {
  $python fuzz.py 40 7 "$source" &
  first=$!
  $python fuzz.py 40 99 "$source" &
  wait_each $first $!
}

status=0
case $what in
  static | coverage | fuzz) $what || status=1 ;;
  all) for part in static fuzz coverage; do $part || status=1; done ;;
  *) sed -n '2,10p' "$0"; exit 2 ;;
esac
[ $status -eq 0 ] || echo "FAILED: a comparison above differs or did not run" >&2
exit $status
