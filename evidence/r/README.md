# Checking crapper's R support against R

crapper reads R with tree-sitter and its own rules. These scripts work out the same answers a second way, with R's own parser, the loaded packages, and covr's own data, and compare them on ten CRAN packages. They also rerun the checks crapper's other languages were held to.

Everything is pinned: R 4.4.1, a CRAN snapshot of 2026-12-15, and the mutator and dryer commits in `gates.sh`.

## Run it

From the repository root, with Docker:

```bash
docker build -f evidence/r/Dockerfile -t crapper-r-evidence .
docker run --rm --init crapper-r-evidence sh run.sh static     # 15 seconds
docker run --rm --init crapper-r-evidence sh run.sh fuzz       # 40 seconds
docker run --rm --init crapper-r-evidence sh gates.sh          # 5 minutes
docker run --rm --init -v "$PWD/out:/out" crapper-r-evidence sh run.sh coverage   # 30 minutes
docker run --rm --init crapper-r-evidence sh run.sh coverage knitr                # 1 minute
```

The times are from a 16-core machine. `run.sh` and `gates.sh` exit 1 when a comparison differs or a check fails, or when one does not run.

## Complexity and coverage

`static.R` counts complexity on R's own syntax tree, and `static.py` compares the first line, last line, and complexity of every function. `percent.R` works out each function's percentage from the coverage object of crapper's own run, without the LCOV report, and `percent.py` compares it with crapper's.

| Package | Functions in R | Scored | Wrong lines or complexity | Same coverage % | Covered above 0% |
| --- | ---: | ---: | ---: | ---: | ---: |
| ggplot2 4.0.5 | 1549 | 1547 | 0 | 1547 of 1547 | 1128 |
| shiny 1.16.0 | 1059 | 1050 | 0 | 1050 of 1050 | 722 |
| Matrix 1.7.8 | 1425 | 1401 | 0 | 1401 of 1401 | 425 |
| lme4 2.1.0 | 568 | 543 | 0 | 543 of 543 | 408 |
| data.table 1.18.6.1 | 409 | 409 | 0 | 409 of 409 | 380 |
| dplyr 1.2.1 | 855 | 855 | 0 | 855 of 855 | 700 |
| knitr 1.52 | 474 | 474 | 0 | 474 of 474 | 259 |
| mlr3 1.8.0 | 871 | 787 | 0 | 787 of 787 | 698 |
| Seurat 6.0.1 | 802 | 801 | 0 | 801 of 801 | 296 |
| survival 3.8.13 | 410 | 410 | 0 | 410 of 410 | 216 |
| **All** | **8422** | **8277** | **0** | **8277 of 8277** | **5232** |

The 145 functions that are not scored are left out on purpose, and `static.py` lists them: 51 choose a method and are not one (`setGeneric`, S7's `new_generic`), and 94 are only an argument of a call (mlr3's `mlr_measures$add("x", function() ...)`, shiny's `registerInputHandler`).

Both sides follow the same rules, so this shows that crapper applies its rules correctly. It does not show that they are the right rules. Counting `%||%` as a branch, for example, is a choice.

`ran.py` is a third check. covr counts how often each function was called, and a called function should have more than 0%. It lists 16 differences in 7791 functions. covr adds together the calls of functions that share a name in one file, so shiny's `isFrozen` method shows the calls of the other `isFrozen`; its own lines never ran, and 0% is right. The one in knitr, `raw_block`, was called and stopped inside the condition of its first `if`, before either branch.

`names.R` lists the functions in the loaded package, and `names.py` compares names and classes. It is for reading, not a pass or fail: a loaded package also holds functions that R6, ggproto, and S4 make, and names given to a function written elsewhere.

`fuzz.py` reads random cuts of real files: 110,965 inputs from seeds 7 and 99, no crash.

## Gates

`gates.sh`, on the Python files that R support changed:

| Check | Result |
| --- | --- |
| Test suite | 292 passed |
| crapper on itself, with coverage | worst CRAP 9.0 |
| dryer, threshold 0.8 | no duplicates |
| mutator, `--mutate-all`, whole suite for each mutant | 611 of 611 killed |

| File | Mutants killed |
| --- | ---: |
| `cli.py` | 55 of 55 |
| `coverage.py` | 240 of 240 |
| `discover.py` | 19 of 19 |
| `languages/r.py` | 65 of 65 |
| `languages/treesitter.py` | 22 of 22 |
| `runners.py` | 210 of 210 |

`languages/__init__.py` has no mutation sites. mutator exits 0 when it runs no mutant at all, so `gates.sh` fails when a site is not covered. dryer exits 0 when it finds duplicates, so `gates.sh` reads its answer.

## Windows and renv

Run by hand, not by the scripts, on Windows 11 with R 4.6.2 and covr 4.1.0:

- knitr 1.52, coverage included: 474 of 474 functions have the same lines, complexity, and percentage as R.
- A small package in a folder with a space in its name scored correctly.
- The same package under renv scored correctly with covr in the project's renv library. Without it crapper says so and scores 0%.

On Windows 6 of the 292 tests fail in Git Bash and 8 in PowerShell, none of them about R. They need babashka, a Unix shell, Unix paths, or, in PowerShell, the `true` command.

## Limits

- Coverage needs covr 4.1.0 or later. crapper does not install it, and in an renv project it has to be in the project's library.
- R code outside a package gets no automatic coverage. It needs `--coverage-command` or a report.
- R Markdown and Quarto documents are not read.
- Functions that exist only as an argument, R6's `$set()`, and a reference class's `$methods()` are not entries.
- covr loses the counts of a process that is killed. It reported this for 80 processes of mlr3's tests, so real coverage there may be a little higher.
- Some of the packages' own tests fail here (ggplot2, shiny, Matrix, lme4, knitr). crapper reports that and scores the lines that ran, so read the percentages as a check of crapper and not as the packages' real coverage.
- Windows was checked with knitr, which has no compiled code. A package with compiled code also needs Rtools there, and that was not tried. macOS was not tried.
