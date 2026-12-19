# =============================================================================
# DietView course - setup check
# =============================================================================
# Run this before session 1. Open DietView-training-2026.Rproj in RStudio and
#   source("setup/check_setup.R")
# or, from a terminal in the project folder:
#   Rscript setup/check_setup.R
# (it also works from a subfolder of the project: it looks for the .Rproj
# upward from the working directory).
#
# It checks R and the packages, that DietView meets the selected version requirement, that
# the course data can be read, and runs a short offline smoke test. It ends
# with an OK / TODO list. It installs nothing and writes only to tempdir().

status <- data.frame(item = character(0), ok = logical(0), note = character(0),
                     stringsAsFactors = FALSE)
add <- function(item, ok, note = "") {
  status[nrow(status) + 1, ] <<- list(item, isTRUE(ok), note)
  cat(sprintf("[%s] %s%s\n", if (isTRUE(ok)) " OK " else "TODO", item,
              if (nzchar(note)) paste0(" - ", note) else ""))
}
has <- function(p) requireNamespace(p, quietly = TRUE)
ver <- function(p) as.character(utils::packageVersion(p))

# the project folder: the first folder upward that holds the .Rproj
course_root <- local({
  d <- normalizePath(getwd(), winslash = "/")
  repeat {
    if (file.exists(file.path(d, "DietView-training-2026.Rproj"))) break
    up <- dirname(d)
    if (identical(up, d)) { d <- getwd(); break }
    d <- up
  }
  d
})

cat("DietView course: checking your setup\n")
cat("Project folder:", course_root, "\n\n")

# ---- R -----------------------------------------------------------------------
add(paste("R version", getRversion()), getRversion() >= "4.1",
    if (getRversion() < "4.1") "R >= 4.1 is required" else "")

# ---- required packages -------------------------------------------------------
required <- c("DietView", "dplyr", "plotly", "htmltools", "jsonlite", "knitr", "testthat")
for (p in required)
  add(paste("required package", p), has(p),
      if (has(p)) ver(p) else
        if (p == "DietView") "pak::pak('SostheneA/DietView')"
        else sprintf("install.packages('%s')", p))

# ---- optional packages -------------------------------------------------------
optional <- c(worrms = "exercise 1.4: offline rehearsal (with testthat >= 3.1.7) and online WoRMS",
              shiny = "the Shiny explorer (exercise 4.3)",
              DT = "tables in the Shiny explorer",
              rmarkdown = "self-contained dashboards, the capstone report (4.4)",
              vegan = "NMDS and PERMANOVA (exercise 3.4; also needed to render the site)",
              callr = "renders the capstone in a clean R process (answers page 08; optional)",
              withr = "used by the package tests",
              here = "finding the project folder (R/course-setup.R has a fallback)",
              ragg = "sharper figures when rendering the course pages")
for (p in names(optional))
  add(paste("optional package", p), has(p),
      if (has(p)) ver(p) else sprintf("install.packages('%s') for %s", p, optional[[p]]))
if (has("rmarkdown"))
  add("pandoc (for self-contained HTML)", rmarkdown::pandoc_available(),
      if (rmarkdown::pandoc_available()) as.character(rmarkdown::pandoc_version())
      else "install pandoc or use RStudio, which bundles it")
quarto_bin <- Sys.which("quarto")
add("Quarto (optional: render the course website)", nzchar(quarto_bin),
    if (nzchar(quarto_bin)) tryCatch(system2(quarto_bin, "--version", stdout = TRUE)[1],
                                     error = function(e) "")
    else "https://quarto.org/docs/get-started/ (RStudio bundles it); not needed for the exercises")

# ---- DietView requirements ---------------------------------------
if (has("DietView")) {
  ns_exports <- getNamespaceExports("DietView")
  v <- utils::packageVersion("DietView")
  current <- v >= "0.1.0" &&
    all(c("dv_tree", "dv_palette", "dv_resolution", "dv_foodweb",
          "dv_overlap", "dv_size_diet") %in% ns_exports)
  add("DietView is version 0.1.0 or later", current,
      if (current) as.character(v)
      else paste(v, "- old version: reinstall with pak::pak('SostheneA/DietView')"))
  core <- c("dv_aggregate_rare_prey",
    "dv_build_tree",
    "dv_check_lineage",
    "dv_clear_cache",
    "dv_diet_matrix",
    "dv_digestion_diagnostic",
    "dv_export_dashboard",
    "dv_foodweb",
    "dv_overlap",
    "dv_palette",
    "dv_prepare",
    "dv_rank_table",
    "dv_resolution",
    "dv_size_diet",
    "dv_spec",
    "dv_species_card_assets",
    "dv_summary",
    "dv_sunburst",
    "dv_taxonomy_report",
    "dv_taxonomy_worms",
    "dv_tree",
    "dv_validate",
    "run_dietview")
  missing_core <- setdiff(core, ns_exports)
  add("Core exports", !length(missing_core), paste(missing_core, collapse = ", "))
  if (isTRUE(getOption("dietview.advanced", FALSE))) {
    needed <- c("dv_filter_reads","dv_compare_methods","dv_parse_lineage",
                "dv_wide_to_long","dv_taxonomy_gbif","dv_composition",
                "dv_diversity","dv_network_metrics","dv_turnover")
    missing_adv <- setdiff(needed, ns_exports)
    add("Sessions 5-7: DietView >= 0.2.0 and required exports",
        v >= "0.2.0" && !length(missing_adv), paste(missing_adv, collapse = ", "))
    samples <- c("gsl_redfish_lineage","gsl_redfish_sca","gsl_redfish_dna",
                 "salish_seal_dna","salish_seal_lineage")
    absent <- setdiff(samples, utils::data(package="DietView")$results[, "Item"])
    add("DNA datasets", !length(absent), paste(absent, collapse=", "))
    for (nm in c("qfasa-balanced.csv","Harbour_Seal_Hardparts_Diet_Data.csv"))
      add(nm, nzchar(system.file("extdata","case-studies",nm,package="DietView")))
  }
}

# ---- course data ---------------------------------------------------------------
data_dir <- file.path(course_root, "data")
files <- c("ices_prey.csv", "ices_stomachs.csv", "ices_lineage.csv")
data_ok <- all(file.exists(file.path(data_dir, files)))
add("course data found in data/", data_ok,
    if (!data_ok) paste("working directory is", getwd(),
                        "- open DietView-training-2026.Rproj or setwd() to the project folder") else "")
if (data_ok) {
  rd <- function(f) read.csv(file.path(data_dir, f), na.strings = c("NA", ""),
                             stringsAsFactors = FALSE)
  prey <- rd("ices_prey.csv"); stomachs <- rd("ices_stomachs.csv"); lineage <- rd("ices_lineage.csv")
  add("ices_prey.csv read", nrow(prey) == 10018,
      sprintf("%d records, %d stomachs, %d predators", nrow(prey),
              length(unique(prey$stomach_id)), length(unique(prey$predator_common))))
  add("ices_stomachs.csv read", nrow(stomachs) == 8886, sprintf("%d stomachs", nrow(stomachs)))
  add("ices_lineage.csv read", nrow(lineage) == 461, sprintf("%d taxa", nrow(lineage)))
}

# ---- smoke test (offline, ~10 s) -----------------------------------------------
if (has("DietView") && data_ok) {
  t0 <- Sys.time()
  smoke <- tryCatch({
    suppressPackageStartupMessages(library(DietView))
    cod  <- prey[prey$predator_common == "Atlantic cod", ]
    spec <- dv_spec(predator = "predator_common", predator_latin = "predator_latin",
                    stomach = "stomach_id", prey_id = "prey_aphia_id",
                    prey_name = "prey_name", weight = "prey_weight_g",
                    count = "prey_count", digestion = "digestion_label",
                    covariates = "region")
    prep <- dv_prepare(cod, spec, taxonomy = "table", lineage = lineage, verbose = FALSE)
    tree <- dv_tree(prep)
    stopifnot(all(abs(tapply(tree$pct_occ, tree$rank, sum) - 100) < 1e-8))
    invisible(dv_foodweb(prep, rank = "class"))
    invisible(dv_digestion_diagnostic(prep))
    p <- dv_sunburst(tree, mode = "occurrence")
    invisible(plotly::plotly_build(p))
    # a small dashboard from the package's bundled example
    ex  <- read.csv(system.file("extdata", "dietview_example.csv", package = "DietView"),
                    na.strings = c("NA", ""))
    exl <- read.csv(system.file("extdata", "dietview_example_lineage.csv", package = "DietView"),
                    na.strings = c("NA", ""))
    exs <- dv_spec(predator = "predator_species_common_name", stomach = "stomach_id",
                   prey_id = "aphia_id", prey_name = "verified_name", weight = "prey_weight")
    exp <- dv_prepare(ex, exs, taxonomy = "table", lineage = exl, verbose = FALSE)
    out <- file.path(tempdir(), "dietview_check.html")
    dv_export_dashboard(exp, output = out, self_contained = FALSE)
    ok <- file.exists(out); unlink(c(out, file.path(tempdir(), "dietview_check_files")),
                                   recursive = TRUE)
    stopifnot(ok)
    sprintf("cod: %d records, %d nodes in the tree", nrow(prep$data), nrow(tree))
  }, error = function(e) paste("failed:", conditionMessage(e)))
  add("smoke test (prepare, tree, food web, digestion, sunburst, dashboard)",
      !startsWith(smoke, "failed"),
      paste0(smoke, sprintf(" (%.1f s)", as.numeric(difftime(Sys.time(), t0, units = "secs")))))
}

# ---- summary -------------------------------------------------------------------
cat("\n================ Summary ================\n")
req_items <- !grepl("^optional|^pandoc|^Quarto", status$item)
todo_req <- status[req_items & !status$ok, ]
todo_opt <- status[!req_items & !status$ok, ]
if (nrow(todo_req) == 0) {
  cat(if (isTRUE(getOption("dietview.advanced", FALSE))) "Core and advanced package checks passed.\n" else "Core package checks passed. Sessions 5-7 were not checked.\n")
} else {
  cat("TODO before the course (required):\n")
  cat(sprintf("  - %s: %s\n", todo_req$item, todo_req$note), sep = "")
}
if (nrow(todo_opt)) {
  cat("Optional (some exercises or steps need them):\n")
  cat(sprintf("  - %s: %s\n", todo_opt$item, todo_opt$note), sep = "")
}
cat("No network is needed for the course; online steps are optional and off by default.\n")
invisible(status)
