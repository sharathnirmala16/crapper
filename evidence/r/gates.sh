# Usage: sh gates.sh        (in the evidence image; about five minutes)
#
# The checks crapper's own languages were held to, on the files R changed:
# the test suite, crapper on itself, dryer, and mutator with the whole suite
# run against every mutant.
set -e

# Runs a check and prints its last line. A pipe to `tail` would hide a failure.
check() {
  if "$@" > /tmp/check.log 2>&1; then
    tail -1 /tmp/check.log
  else
    cat /tmp/check.log
    echo "FAILED: $*"
    exit 1
  fi
}

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq zsh >/dev/null
curl -LsSf https://raw.githubusercontent.com/babashka/babashka/master/install | bash >/dev/null 2>&1
git clone -q https://github.com/unclebob/mutator /gates/mutator
git clone -q https://github.com/unclebob/dryer /gates/dryer
git -C /gates/mutator checkout -q "${MUTATOR:-264dc965fa79b60942018143e7e323b517635a69}"
git -C /gates/dryer checkout -q "${DRYER:-ad371d460854b937039410d2c3889a4da94a753a}"
uv pip install -q -p /venv/bin/python -e /gates/mutator -e /gates/dryer pytest coverage
export PATH="/venv/bin:$PATH"
# Relative, so that a mutant's worker directory imports its own mutated copy.
export PYTHONPATH=src
cp -r /crapper /gates/crapper
cd /gates/crapper
git init -q .
check python -m pytest -q -p no:cacheprovider
check python -m crapper --threshold 9.99 src
echo "every CRAP score is under 10; the worst:"
python -m crapper --use-existing-coverage src 2>/dev/null | sed -n '/^Function/,+2p'
check python -m dryer --threshold 0.8 src
# dryer exits 0 when it finds duplicates too.
grep -q '^No duplicate candidates found' /tmp/check.log || { cat /tmp/check.log; exit 1; }
status=0
echo "file: mutants killed, survived, uncovered, total, score"
for file in cli coverage discover languages/r languages/treesitter runners; do
  python -m mutator --mutate-all --test-command "python -m pytest -q -x -p no:cacheprovider" \
    "src/crapper/$file.py" > /tmp/mutator.log 2>&1 || status=$?
  echo "$file: $(grep '^Total' /tmp/mutator.log | sed 's/^Total *//')"
  grep SURVIVED /tmp/mutator.log || true
  # Without coverage mutator runs nothing and still exits 0.
  grep '^Total' /tmp/mutator.log | awk '{ exit !($2 > 0 && $4 == 0) }' || status=1
done
exit $status
