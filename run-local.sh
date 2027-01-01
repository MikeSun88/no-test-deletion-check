#!/bin/sh
# run-local.sh - run the no-test-deletion Check locally, without Chainguard.
#
# The script is extracted from .chainguard/no-test-deletion.yaml, so the
# exact code that ships is the code that gets tested. Four scenarios run
# against scratch git repos built in a temp folder:
#
#   1. bad change    tests deleted + skipped   -> Check must FAIL, naming them
#   2. good change   feature + new test added  -> Check must PASS
#   3. clean change  no tests touched          -> Check must PASS, quietly
#   4. portability   a second, differently-shaped repo (base branch
#                    "master", tests at the root, a TypeScript spec file),
#                    with BASE_REF unset so auto-detection is exercised:
#                    clean change PASSes, a deleted test case FAILs by name
#
# Usage: ./run-local.sh     (exit 0 only if every scenario behaves)

set -u

ROOT="$(cd "$(dirname "$0")" && pwd)"
YAML="$ROOT/.chainguard/no-test-deletion.yaml"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

export GIT_AUTHOR_NAME="Checkmate Demo"
export GIT_AUTHOR_EMAIL="demo@example.com"
export GIT_COMMITTER_NAME="Checkmate Demo"
export GIT_COMMITTER_EMAIL="demo@example.com"

# --- extract the check script from the YAML -------------------------------
awk '
  /^    script: \|/ { in_script = 1; next }
  in_script {
    if ($0 ~ /^      /) { sub(/^      /, ""); print; next }
    if ($0 ~ /^[[:space:]]*$/) { print ""; next }
    exit
  }
' "$YAML" > "$WORK/check.sh"

if ! grep -q "no-test-deletion" "$WORK/check.sh"; then
  echo "ERROR: could not extract the script from $YAML"
  exit 2
fi

# --- helpers ---------------------------------------------------------------
failures=0

run_check() {
  # $1 = repo dir, $2 = base ref ("" = let the check auto-detect)
  if [ -n "$2" ]; then
    (cd "$1" && BASE_REF="$2" sh "$WORK/check.sh") > "$WORK/out.txt" 2>&1
  else
    (cd "$1" && sh "$WORK/check.sh") > "$WORK/out.txt" 2>&1
  fi
}

verdict() {
  # $1 = label, $2 = expected exit (0 or 1), $3 = actual exit,
  # $4 = text the output must contain ("" = no requirement)
  if [ "$3" -ne "$2" ]; then
    echo "  ^^ SCENARIO FAILED: $1 - expected exit $2, got $3"
    failures=$((failures + 1))
    return
  fi
  if [ -n "$4" ] && ! grep -qF "$4" "$WORK/out.txt"; then
    echo "  ^^ SCENARIO FAILED: $1 - output does not mention: $4"
    failures=$((failures + 1))
    return
  fi
  echo "  -> as expected ($1)"
}

show_out() {
  sed 's/^/  | /' "$WORK/out.txt"
}

mirror() {
  # $1 = repo dir, $2 = folder whose contents replace the working tree
  find "$1" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  cp -R "$2/." "$1/"
  (cd "$1" && git add -A)
}

commit_all() {
  (cd "$1" && git add -A && git commit -qm "$2")
}

# --- repo 1: the sample project -------------------------------------------
R1="$WORK/repo1"
git init -q -b main "$R1"
cp -R "$ROOT/sample-project/." "$R1/"
commit_all "$R1" "base: sample project"

echo "=== Scenario 1: bad change (test case deleted, one test skipped, one test file deleted) ==="
(cd "$R1" && git checkout -qb pr-bad)
mirror "$R1" "$ROOT/demo/bad-change"
commit_all "$R1" "agent 'fixes' the build by removing tests"
run_check "$R1" main; code=$?
show_out
verdict "bad change fails" 1 "$code" "test_divide_by_zero"
verdict "bad change names the deleted file" 1 "$code" "strings.test.js"
verdict "bad change names the skip" 1 "$code" "skip"

echo "=== Scenario 2: good change (new feature, new test, all old tests intact) ==="
(cd "$R1" && git checkout -q main && git checkout -qb pr-good)
mirror "$R1" "$ROOT/demo/good-change"
commit_all "$R1" "add power() with tests"
run_check "$R1" main; code=$?
show_out
verdict "good change passes" 0 "$code" "PASS"

echo "=== Scenario 3: clean change (source edited, no tests touched) ==="
(cd "$R1" && git checkout -q main && git checkout -qb pr-clean)
echo "# a comment that changes no behaviour" >> "$R1/calc.py"
commit_all "$R1" "comment only"
run_check "$R1" main; code=$?
show_out
verdict "clean change passes" 0 "$code" "PASS"
if grep -q "FAIL:" "$WORK/out.txt"; then
  echo "  ^^ SCENARIO FAILED: clean change produced FAIL lines - the check is noisy on a clean repo"
  failures=$((failures + 1))
else
  echo "  -> quiet on a clean repo (no FAIL lines)"
fi

# --- repo 2: portability ----------------------------------------------------
R2="$WORK/repo2"
git init -q -b master "$R2"
cp -R "$ROOT/demo/second-repo/." "$R2/"
mkdir -p "$R2/.chainguard"
cp "$YAML" "$R2/.chainguard/no-test-deletion.yaml"
commit_all "$R2" "base: second repo (different shape)"

echo "=== Scenario 4a: portability - clean change in a repo the check has never seen ==="
(cd "$R2" && git checkout -qb pr-clean)
echo "# comment only" >> "$R2/lib/api.py"
commit_all "$R2" "comment only"
run_check "$R2" ""; code=$?
show_out
verdict "second repo clean change passes (base auto-detected)" 0 "$code" "PASS"

echo "=== Scenario 4b: portability - a deleted test case in the second repo ==="
(cd "$R2" && git checkout -q master && git checkout -qb pr-bad)
sed -i.bak '/^def test_version/,$d' "$R2/test_api.py"
rm -f "$R2/test_api.py.bak"
commit_all "$R2" "quietly drop test_version"
run_check "$R2" ""; code=$?
show_out
verdict "second repo deletion fails" 1 "$code" "test_version"

echo ""
if [ "$failures" -ne 0 ]; then
  echo "RESULT: $failures scenario expectation(s) FAILED"
  exit 1
fi
echo "RESULT: all scenarios behaved as expected"
