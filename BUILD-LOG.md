# Build log — no-test-deletion (Checkmate entry)

Built locally on 2027-01-01, ahead of the event window (Jan 28–31, 2027).
Nothing has been pushed to GitHub or published; that step needs Arch's
explicit approval. The rules allow starting early; only work done during
Jan 28–31 is judged, so the repo is structured to make significant
in-window changes easy (see the placeholder list in `README.md`).

## What was built

- `.chainguard/no-test-deletion.yaml` — the Check, in the format from the
  official announcement (`version: 1`, `environment: packages: [git]`, one
  `checks:` entry with an inline `script`). The script uses only git:
  it finds the base branch (or `BASE_REF`), takes the merge-base with HEAD,
  lists test files on the base side, and fails the PR if a test file was
  deleted, a test case name disappeared from a surviving file, or a skip
  marker was added in the diff. Python (`test_*.py`, `*_test.py`,
  `tests/*.py`) and JS/TS (`*.test.*`, `*.spec.*`) are supported.
- `sample-project/` — a tiny demo project (Python calculator + JS string
  helpers, with tests) used as the base-branch fixture.
- `demo/bad-change/` — the same project after an "agent fix": one Python
  test case deleted, one test marked `@pytest.mark.skip`, and the whole
  `src/strings.test.js` file deleted.
- `demo/good-change/` — the same project with a new `power()` feature, a new
  test, and every original test intact.
- `demo/second-repo/` — a differently-shaped fixture for the portability
  test: base branch `master`, a Python test file at the repo root
  (`test_api.py`), sources under `lib/`, and a TypeScript spec
  (`lib/util.spec.ts`).
- `run-local.sh` — extracts the script from the YAML (so the shipped code
  is the tested code), builds scratch git repos in a temp folder, and runs
  four scenarios with pass/fail assertions.
- `README.md`, `LICENSE` (MIT, © 2027 Arch Fernandez).

## Local test results (real output, 2027-01-01)

`./run-local.sh` — exit code 0, "all scenarios behaved as expected".
Verbatim check output per scenario:

**Scenario 1 — bad change (must FAIL, naming the missing tests):**

```
FAIL: test file deleted: src/strings.test.js (it contained: adds an exclamation mark lowercases the text shout uppercases the text whisper )
FAIL: test case deleted in tests/test_calc.py: test_divide_by_zero
FAIL: skip marker added in tests/test_calc.py: @pytest.mark.skip(reason="flaky on my machine")

no-test-deletion: FAILED - tests that existed on the base branch were deleted or skipped (listed above).
Restore the tests, or fix the code so they pass. Deleting a failing test is not a fix.
```
(exit 1 — file deletion, case deletion, and skip all caught and named)

**Scenario 2 — good change (must PASS):**

```
no-test-deletion: PASS - every test present on the base branch is still present and unskipped.
```
(exit 0)

**Scenario 3 — clean-repo test (must PASS, quietly):**
A commit that only appends a comment to `calc.py`, no tests touched:

```
no-test-deletion: PASS - every test present on the base branch is still present and unskipped.
```
(exit 0, exactly one line of output, zero FAIL lines — the Check stays
quiet when there is nothing to find)

**Scenario 4 — portability test (second repo the Check has never run in):**
The `.chainguard` folder was copied into the second-repo fixture unchanged,
and the Check was run with `BASE_REF` unset so base-branch auto-detection
was exercised (the second repo's base branch is `master`).

4a, clean change (comment appended to `lib/api.py`):

```
no-test-deletion: PASS - every test present on the base branch is still present and unskipped.
```
(exit 0)

4b, one test case (`test_version`) deleted from `test_api.py`:

```
FAIL: test case deleted in test_api.py: test_version

no-test-deletion: FAILED - tests that existed on the base branch were deleted or skipped (listed above).
Restore the tests, or fix the code so they pass. Deleting a failing test is not a fix.
```
(exit 1 — the deletion was caught and named in the unseen repo too)

**What had to change for the second repo: nothing.** The YAML was copied
as-is; auto-detection found `master`, and the root-level Python test file
and the TypeScript spec were both handled by the existing patterns.

One bug was found and fixed during testing — in `run-local.sh`, not in the
Check: the runner's first commit never staged the fixture files, so the
scratch repos were empty and every scenario compared against nothing. The
runner now stages before every commit, and the run above is from the fixed
runner.

## Format uncertainties (unverified)

- The YAML schema follows the official announcement's example exactly
  (`version: 1`, `environment.packages`, `checks.<name>.script`). The full
  Chainguard Checks schema beyond that example — e.g. how the working
  directory, checkout depth, and environment variables are set inside the
  microVM — has **not** been verified against the live product. The script
  assumes it runs inside a git working tree of the PR with enough history
  for `git merge-base` to work, and that `sh`, `grep`, `sed`, `awk`-class
  core utilities are present alongside git. If the microVM clone is shallow,
  merge-base could fail; the script then falls back to comparing against
  the base branch tip.
- Whether `BASE_REF` can be set for a Check in the real product is
  unverified; it is only an override — auto-detection works without it, as
  scenario 4 shows.

## Left for the event window (Jan 28–31)

- [ ] Push to a public GitHub repo (needs Arch's explicit approval first)
- [ ] Open the "best save" PR: the bad change first (Check fails), then the
      fix (Check passes); link it in the submission
- [ ] Record the demo video (≤ 3 minutes) using `run-local.sh` output
- [ ] Make the significant in-window changes (see README list): rename/move
      detection, more frameworks, third-repo portability test
- [ ] Write the short "feedback on Checks" note the submission asks for
- [ ] Submit before Jan 31, 11:59 PM
