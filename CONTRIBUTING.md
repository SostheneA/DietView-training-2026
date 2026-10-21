# Contributing: conventions for the course materials

Everything is Quarto (`.qmd`), rendered as one website (`_quarto.yml`). The
reference for content and timings is `00-plan.qmd`; the reference for numbers
is the rendered answers (they run on the data) and the known issues in
`data.qmd`. The original material this course was built from (R scripts,
EXPECTED_RESULTS.md, trainer guide) lives in `../DietView_training/`.

Language: English. Tone: short sentences, no hype. Attribution of the data
must be visible wherever the data are shown (the deck footer and site footer
already carry it; add the full text on figure-heavy handouts).

## File names (fixed: the navbar already links to them)

| Kind | Path | Numbers |
|:--|:--|:--|
| Slides | `slides/NN-topic.qmd` | `01`–`17`, one deck per block (see the table below) |
| Exercises | `exercises/NN-exercise-topic.qmd` | `01`–`08`, one per pair of blocks |
| Answers | `exercises/NN-exercise-topic-answers.qmd` | same `NN-exercise-topic` + `-answers` |
| Trainer notes | `trainer/NN-*.qmd` | `00-before-the-course`, `01-session-notes` … `04-session-notes`, `05-faq-troubleshooting`, `06-quiz-and-feedback` |
| Templates | `slides/00-template.qmd`, `exercises/00-template.qmd`, `exercises/00-template-answers.qmd` | not linked from the navbar |

Slides: `01-why-dietview`, `02-input-contract`, `03-taxonomy`,
`04-prepared-object`, `05-data-quality` (session 1); `06-diet-tree`,
`07-frequency-of-occurrence`, `08-sunbursts`, `09-digestion` (session 2);
`10-covariates`, `11-sampling-sufficiency`, `12-aggregation`,
`13-multivariate` (session 3); `14-dashboard`, `15-species-cards`,
`16-shiny-and-extending`, `17-wrap-up` (session 4).

Exercises: `01-exercise-input-and-taxonomy` (1.1–1.4),
`02-exercise-covariates-and-quality` (1.5–1.6), `03-exercise-trees-and-fo`
(2.1–2.3), `04-exercise-sunbursts-and-digestion` (2.4–2.6),
`05-exercise-strata-and-sufficiency` (3.1–3.2),
`06-exercise-aggregation-and-multivariate` (3.3–3.4),
`07-exercise-dashboard-and-cards` (4.1–4.3), `08-exercise-capstone` (4.4).
The capstone report template is `exercises/capstone-template.Rmd` (copied as
is from the original course; it is a resource, not a page).

Do not rename or add pages without updating the navbar in `_quarto.yml` and
the schedule in `index.qmd`. Every page you add must be matched by
`project: render:` in `_quarto.yml` (root `.qmd` files are listed by name).

## Shared setup: `R/course-setup.R`

Every deck, exercise and answers file that runs R code starts with:

````
```{r}
#| label: setup
#| include: false
source("R/course-setup.R")
```
````

Chunks run from the **project root** (`execute-dir: project` in
`_quarto.yml`), so this line is the same in every folder. Do not use
`setwd()`, `here::here()` calls of your own, or `../` paths in R code; use
`course_path("data", ...)` if you need a path.

Sourcing takes well under a second (about 0.3 s) and is idempotent. It
attaches DietView and dplyr and creates:

| Object | What |
|:--|:--|
| `course_path(...)` | absolute path inside the project (`here::here()` if installed, else looks for the `.Rproj` upward) |
| `course_root`, `data_dir` | project folder; `data/` |
| `out_dir` | `tempdir()/dietview_course`: write every figure, HTML, report here, never into the project |
| `read_course(f)` | `read.csv()` of `data/<f>` with `na.strings = c("NA", "")` |
| `prey`, `stomachs`, `lineage` | the three CSVs **as shipped (raw, unit errors included)** |
| `main4` | `c("Atlantic cod", "Atlantic mackerel", "European plaice", "Whiting")` |
| `clean` | the cleaned records of exercise 1.6 (8,523 records, 4,215 stomachs), with `period` and `length_class` |
| `length_breaks` | predator-specific length breaks (others `c(0, 20, 40, 150)`) |
| `spec` | `dv_spec()` with covariates `region`, `quarter`, `period`, `length_class` |
| `prep` | `dv_prepare(clean, spec, taxonomy = "table", lineage = lineage)` |
| `prep4`, `prep_cod`, `prep_whi` | `prep` restricted to `main4`, cod, whiting |
| `pal_all` | `dv_palette_tree(dv_tree(prep4), base_rank = 3)`: one palette for every panel |
| `subset_prep(prep, keep)` | a prepared object restricted to some records |
| `rank_share(tree, rank)` | one row per taxon at a rank (the per-parent NA rows added up) |
| `%||%` | null default |
| `ONLINE` | `FALSE` unless set before sourcing; guard every network call with `if (ONLINE)` |

These are exactly the objects of the setup blocks of the original
`session2..4_exercises.R`, with one difference: `prey` stays raw (the BE/DK
unit fixes are applied only inside `clean`). Session 1 materials work on
`prey`, `stomachs` and `lineage` and build their own spec/prep in the
exercise; sessions 2–4 use `prep`, `prep4`, etc. directly. Do not redefine
these objects with other meanings; if an exercise modifies one, use a new
name (`prep_x`, `clean2`).

## Slides (`slides/NN-topic.qmd`, reveal.js)

Defaults are in `slides/_metadata.yml` (theme `slides/theme.scss`, 1280×720,
slide numbers, footer with the data attribution, `echo: true`,
`warning/message: false`, `fig-align: center`). A deck's YAML needs only:

```yaml
---
title: "The diet tree"
subtitle: "DietView course · Session 2"
---
```

- One deck per block, 15–40 min of talk: about one slide per 1–2 minutes.
- `## Title` starts a slide; `#` is a section slide (use sparingly).
- Images: pre-rendered PNGs in `slides/images/` (made by
  `slides/make_figures.R`), referenced **relative to the deck**:
  `![](images/s2_cod_currencies.png){fig-alt="..."}`. Always give `fig-alt`.
  New pre-rendered figures go in `slides/images/` with the prefix `sN_`;
  add their code to `slides/make_figures.R`.
- Live code: keep it short (≤ 10 lines visible) and fast; the decks reuse
  `prep`, `prep4`, `pal_all`. Use `#| output-location: column` or
  `.columns` for code next to output; `#| echo: false` for figures only.
- Speaker notes: `::: notes` … `:::` at the end of a slide (press `S`).
- Columns: `:::: {.columns}` with `::: {.column width="40%"}` blocks.
- Theme classes: `{.exercise-slide}` on the slide that sends people to an
  exercise (amber), `::: {.key}` for the one key message, `.small` / `.muted`
  / `.accent` for text.
- The exercise slide links to the exercise page:
  `[03-exercise-trees-and-fo](../exercises/03-exercise-trees-and-fo.qmd)`
  inside a `::: {.callout-note}` with the time.
- Plotly widgets work in reveal.js, but prefer a PNG if a widget is heavy.
- See `slides/00-template.qmd`.

## Exercises (`exercises/NN-exercise-topic.qmd`)

Defaults in `exercises/_metadata.yml` (HTML, toc, code-tools, code-copy, no
section numbers, warnings and messages hidden).

- YAML: `title: "Exercises 2.1–2.3: Diet trees and frequency of occurrence"`,
  `subtitle: "Session 2"`.
- First chunk: the setup chunk above (`#| include: false`), then a short
  "How to use this page" callout-note with the link to the answers page.
- One `#` heading per exercise: `# Exercise 2.1 · Verify the tree invariants (~20 min)`,
  then **Goal**, **Task** (numbered list), then skeleton chunks.
- Skeleton chunks use `___` blanks and carry `#| eval: false` (`___` is not
  valid R). Give each chunk a label `ex-2-1`, `ex-2-1b`, ….
- Chunks that must run for the page to make sense (e.g. a helper the next
  exercise uses) are evaluated normally; keep them fast.
- Online steps: `if (ONLINE) { ... }` with `#| eval: false`.
- Write files to `out_dir` only.
- Each exercise page is also turned into `scripts/NN-exercise-topic.R` by
  `make.R` (text → comments, every chunk → code). Write so that this plain
  script reads well: no essential information only in a callout title.

## Answers (`exercises/NN-exercise-topic-answers.qmd`)

- Same headings as the exercise file, same labels with `ans-` instead of
  `ex-`; every chunk is **evaluated** (the rendered page is the reference for
  the numbers).
- After each answer, a `::: {.callout-tip}` with `## Expected result` giving
  the key numbers, preferably as inline R (`` `r round(x, 1)` ``) so they
  never drift from the data; static numbers must match
  `../DietView_training/exercises/EXPECTED_RESULTS.md`.
- Interpretation in prose; pitfalls in `::: {.callout-important}`;
  optional/online material in `::: {.callout-note collapse="true"}`.
- Random steps use the seeds of the original course (accumulation `seed = 42`,
  bootstrap `seed = 1`, NMDS/PERMANOVA `set.seed(2026)`).
- Keep each answers page under ~1 minute to render; heavy steps (dashboards,
  rmarkdown renders) write to `out_dir` and show a link or a screenshot from
  `slides/images/`, not the full dashboard inline.

## Trainer notes (`trainer/NN-*.qmd`)

Defaults in `trainer/_metadata.yml` add the banner "Trainer notes — not for
participants" at the top. Source: `../DietView_training/trainer_guide/DietView_trainer_guide.md`.
Session notes follow the run sheet of each session (timings, what to say,
expected questions, common errors, the numbers to quote). R code is optional;
if used, start with the setup chunk.

## Callouts used across the site

| Callout | Use |
|:--|:--|
| `.callout-note` | how to use a page; exercise statement on slides; optional material |
| `.callout-tip` with `## Expected result` | answers: the numbers to check against |
| `.callout-important` | pitfalls and common mistakes |
| `.callout-warning` | caveats about the data (e.g. the inferred digestion labels) |

## Rendering and freeze

- `execute: freeze: auto`: a page is re-executed only when its source changes;
  the results are stored in `_freeze/`, which is **tracked in git** (commit it
  with your page). `_site/` is not tracked.
- Render one file: `quarto render slides/06-diet-tree.qmd` or
  `Rscript make.R slides/06-diet-tree.qmd`. Whole site: `Rscript make.R`
  (also rewrites `scripts/`). Live preview: `quarto preview`.
- Freeze applies to whole-project renders only: rendering a single file
  always executes it (and updates its `_freeze/` entry).
- If `R/course-setup.R` or the data change, frozen pages do not notice:
  re-render the affected files one by one, or delete `_freeze/` and render the
  whole site.
- Run from a shell with the packages available (`R_LIBS` if they live in a
  non-default library) and a UTF-8 locale.
- A page must render without network access and without errors or warnings
  from Quarto (broken links included).
