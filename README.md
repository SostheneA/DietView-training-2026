# DietView course 2026

A 10-hour hands-on course on the R package
[DietView](https://github.com/SostheneA/DietView) (reproducible,
resolution-aware analysis of predator stomach-content data), version 0.1.0
or later, built as one R + Quarto project:
slides (reveal.js), exercises, rendered answers, trainer notes and the course
data, rendered together as a local website.

Four half-days of 2 h 30 for advanced R users (fisheries and ecology
analysts), on a real extract of the ICES Stomach Content Database
(2020–2024, North Sea, Skagerrak-Kattegat, Baltic Sea).

## Quick start

1. Open `DietView-training-2026.Rproj` in RStudio.
2. Install the packages (see `00-install.qmd`) and check them:
   `source("setup/check_setup.R")`.
3. Do the exercises: `exercises/NN-exercise-*.qmd`, or the plain R versions
   in `scripts/`. Each one starts with `source("R/course-setup.R")`.
4. Build and browse the site: `source("make.R")` (or `Rscript make.R`), then
   open `_site/index.html`; or run `quarto preview`.

Render one file: `Rscript make.R slides/06-diet-tree.qmd` or
`quarto render slides/06-diet-tree.qmd`.

## Layout

```
DietView-training-2026/
  DietView-training-2026.Rproj
  _quarto.yml               website: navbar, theme, freeze: auto, execute-dir: project
  index.qmd                 home page: course, audience, objectives, schedule
  00-plan.qmd               course plan (sessions, blocks, timings, functions)
  00-install.qmd            setup instructions
  data.qmd                  the course data: provenance, attribution, columns, issues
  cheatsheet.qmd            the cheat sheet (PDF)
  custom.scss               site theme (cheat-sheet colours)
  R/course-setup.R          shared setup sourced by every deck and exercise
  setup/check_setup.R       run before session 1
  data/                     course data (+ data/raw/ sources and terms)
  data-raw/                 script that builds data/ from data/raw/
  slides/                   NN-topic.qmd decks (01-17), theme.scss, images/, make_figures.R
  exercises/                NN-exercise-topic.qmd + NN-exercise-topic-answers.qmd (01-08)
  trainer/                  trainer notes (not for participants)
  cheatsheet/               DietView_cheatsheet.pdf (+ .html source, render.sh)
  scripts/                  plain R versions of the exercises (written by make.R)
  make.R                    renders the site and writes scripts/
  CONTRIBUTING.md           conventions for slides, exercises, answers, notes
```

## Data attribution

> ICES Stomach Content Database, ICES, Copenhagen; extract distributed with the
> R package stomachr (Lindmark 2026).

The ICES data policy and terms of use apply
(`data/raw/ICES_data_terms_Disclaimer.txt`); stomachr and DietView are under
the MIT licence. See `data.qmd` for details.

The layout follows the
[sdmTMB DSAF 2026 workshop](https://github.com/sdmTMB/sdmTMB-DSAF-2026).

`extras/powerpoint/` holds the same course as four PowerPoint decks with speaker
notes, for rooms without a browser. The Quarto decks in `slides/` are the reference.

## Optional advanced track (development version)

The stable 0.1.0 core remains four sessions / 10 hours. Optional sessions 5–7 add 75 + 90 + 90 minutes. The entire site must be rendered using the updated development package with case-study files; individual core materials can still be used with 0.1.0.

- Session 5: DNA and paired-method comparisons.
- Session 6: quantitative predator–prey indicators.
- Session 7: hard-part detections and estimated diet contributions.

See the session pages for slides, exercises, answers and trainer notes. The original cheat sheet covers the stable core only.
