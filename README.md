# no-test-deletion

A [Chainguard Check](https://www.wemakedevs.org/blogs/announcing-checkmate)
for the **Keep Your Agent in Check** track of the Checkmate hackathon.

**The rule, in one sentence:** a pull request fails if a test that exists on
the base branch has been deleted or skipped on the PR branch.

## Why

Coding agents make red builds green the fastest way they can — and the
fastest way is often to delete the failing test, or mark it skipped, instead
of fixing the code. Human reviewers miss it because the diff looks like
cleanup. The test suite silently shrinks, and the bug the test was guarding
ships.

This Check turns "never remove a test to make the build pass" from a rule in
a reviewer's head into a rule in code. If a test disappears, the PR goes red
and the Check names exactly which test, in which file.

## What it catches

- A whole test file deleted (e.g. `src/strings.test.js`)
- A single test case removed from a file that still exists
  (e.g. `test_divide_by_zero` in `tests/test_calc.py`)
- A skip marker added to an existing test (`@pytest.mark.skip`,
  `pytest.skip(...)`, `it.skip(...)`, `xit(...)`, ...)

Test files recognised:

- Python: `test_*.py`, `*_test.py`, and any `.py` file under a `tests/`
  directory
- JavaScript / TypeScript: `*.test.*` and `*.spec.*` (js, ts, jsx, tsx)

The Check uses **only git** — no language runtimes, no network. It compares
the PR branch against the merge-base with the base branch, so tests the base
branch gained after you branched are not counted against you.

## Add it to your project

1. Copy the `.chainguard/` folder into the root of your repo:

   ```
   your-repo/
     .chainguard/
       no-test-deletion.yaml
   ```

2. Sign up for Chainguard Checks (free Starter plan) and connect the repo,
   per the [Checkmate resources page](https://www.wemakedevs.org/blogs/announcing-checkmate).

3. Open a pull request. The Check runs on every PR. Optionally make it a
   required status check on your main branch so a red Check blocks merging.

That is the whole setup. There is nothing to configure for a typical repo:
the base branch is auto-detected (first match of `origin/main`, `main`,
`origin/master`, `master`). To pin it, set the `BASE_REF` environment
variable to your base branch name.

### Portability

The Check was built to survive being copied into a repo it has never run in
— which is exactly what the Checkmate judges do before picking winners. It
was tested against a second repo with a different layout (tests at the repo
root instead of in `tests/`, a TypeScript `.spec.ts` file, base branch
`master` instead of `main`): **nothing had to change.** The `.chainguard`
folder was copied in as-is and the Check passed a clean change and failed a
deleted test case there, with the base branch auto-detected. See
`BUILD-LOG.md` for the full test run, and `demo/second-repo/` for the
second repo's shape.

## Run it locally (no Chainguard needed)

```
./run-local.sh
```

This extracts the script from `.chainguard/no-test-deletion.yaml` — so the
exact code that ships is the code that is tested — builds scratch git repos
in a temp folder, and runs four scenarios: a bad change (tests deleted and
skipped), a good change (feature + new test), a clean change (no tests
touched), and a portability run in a second, differently-shaped repo.
Expected result: the bad change FAILs naming each missing test, everything
else PASSes. The sample project under `sample-project/` and the change sets
under `demo/` are the fixtures it uses.

To run the extracted script by hand in any git repo:

```
BASE_REF=main sh /path/to/extracted-script.sh
```

Exit code is 1 with the missing tests named, or 0 with a one-line PASS.
On a clean repo the Check prints exactly one line and nothing else — a
Check that cries wolf gets switched off, so this one stays quiet when there
is nothing to find.

## Limitations (honest list)

- A test that is **renamed or moved** to another file looks like a deletion
  plus an addition. The Check will flag it; re-adding it under the new name
  in the same PR does not clear the flag yet.
- Test names are found by pattern matching (`def test_...`,
  `describe/it/test("...")`), not by running the test suite — generated or
  parametrised tests with computed names can be missed.
- Skip detection reads markers added in the PR diff; a skip that was already
  on the base branch is part of the baseline and is not flagged.

## What will be built during the hackathon (Jan 28–31)

Placeholder — the entry above is the pre-event starting point. Planned
in-window work:

- [ ] The "best save" pull request on the public GitHub repo (fails, then passes)
- [ ] Demo video (3 minutes or less)
- [ ] Rename/move detection: treat a test that reappears under a new name or file as moved, not deleted
- [ ] More frameworks: Go (`*_test.go`), Rust (`#[test]`), Java (`@Test`)
- [ ] A feedback note on Chainguard Checks for the submission form
- [ ] Copy-the-folder test in a third, unseen repo, with the results written into the README

## License

MIT — see `LICENSE`. Copyright (c) 2027 Arch Fernandez.
