# =============================================================================
# DietView course - shared setup (sourced by every slide deck and exercise)
# =============================================================================
#
# Usage (from any .qmd of the project; chunks run from the project root
# because _quarto.yml sets `execute-dir: project`):
#
#   source("R/course-setup.R")
#
# In a plain R session, open DietView-training-2026.Rproj first (or setwd() to
# the project folder), then run the same line. Sourcing the file again gives
# the same objects (it is idempotent) and takes a few seconds.
#
# What it creates in the calling environment
#
#   Paths
#     course_path(...)  absolute path inside the project (here::here() if the
#                       here package is installed, else finds the .Rproj upward)
#     course_root       absolute path of the project folder
#     data_dir          course_path("data")
#     out_dir           a folder in tempdir() for figures, HTML, reports
#                       (never write into the project)
#     read_course(f)    read.csv() of data/<f> with the course NA conventions
#
#   Raw data (as shipped, unit errors included: session 1 works on these)
#     prey              data/ices_prey.csv      10,018 prey records
#     stomachs          data/ices_stomachs.csv   8,886 stomachs (empty included)
#     lineage           data/ices_lineage.csv      461 taxa, frozen WoRMS lineage
#     main4             the four main predators (cod, mackerel, plaice, whiting)
#
#   Cleaned data = the decisions of exercise 1.6 (identical to the setup block
#   of the original session 2-4 scripts)
#     clean             8,523 records, 4,215 stomachs, 22 predators, with the
#                       covariates `period` and `length_class` added
#     length_breaks     the predator-specific length classes (others 0,20,40,150)
#     spec              dv_spec() with covariates region, quarter, period,
#                       length_class
#     prep              dv_prepare(clean, spec, taxonomy = "table", lineage)
#     prep4             prep restricted to main4
#     prep_cod, prep_whi  prep restricted to Atlantic cod / Whiting
#     pal_all           dv_palette() of every taxon of prep4: one flat colour
#                       per taxon, the same in every panel
#
#   Helpers
#     length_bins(x, breaks)   length classes "[a-b[" (base R cut())
#     subset_prep(prep, keep)  a prepared object restricted to some records
#                              (keeps spec, ranks, taxonomy source)
#     rank_share(tree, rank)   one row per taxon at a rank (NA rows added up)
#     threshold_sweep(prep, thresholds, ...)  categories and % coarser for each
#                              threshold (a loop over dv_aggregate_rare_prey())
#     %||%                     null default (base R only from 4.4)
#     ONLINE                   FALSE unless you set it to TRUE before sourcing
#
# Packages attached: DietView, dplyr.
#
# Data: ICES Stomach Content Database, ICES, Copenhagen; extract distributed
# with the R package stomachr (Lindmark 2026).
# =============================================================================

# ---- Paths -------------------------------------------------------------------

course_path <- function(...) {
  root <- getOption("dietview.course_root")
  if (is.null(root)) {
    if (requireNamespace("here", quietly = TRUE) &&
        file.exists(file.path(here::here(), "DietView-training-2026.Rproj"))) {
      root <- here::here()
    } else {
      d <- normalizePath(getwd(), winslash = "/")
      repeat {
        if (file.exists(file.path(d, "DietView-training-2026.Rproj")) ||
            file.exists(file.path(d, "_quarto.yml")) &&
            file.exists(file.path(d, "R", "course-setup.R"))) {
          root <- d
          break
        }
        up <- dirname(d)
        if (identical(up, d))
          stop("Cannot find the course project folder (DietView-training-2026/). ",
               "Open DietView-training-2026.Rproj or setwd() to that folder.")
        d <- up
      }
    }
    options(dietview.course_root = root)
  }
  file.path(root, ...)
}

course_root <- course_path()
data_dir    <- course_path("data")
if (!file.exists(file.path(data_dir, "ices_prey.csv")))
  stop("Cannot find data/ices_prey.csv under ", course_root)
out_dir <- file.path(tempdir(), "dietview_course")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# ---- Packages ----------------------------------------------------------------

suppressPackageStartupMessages({
  library(DietView)
  library(dplyr)
})

`%||%` <- function(a, b) if (is.null(a)) b else a   # in base R only from 4.4
if (!exists("ONLINE", inherits = FALSE)) ONLINE <- FALSE

# ---- Raw data ----------------------------------------------------------------

read_course <- function(f) read.csv(file.path(data_dir, f),
                                    na.strings = c("NA", ""), stringsAsFactors = FALSE)
prey     <- read_course("ices_prey.csv")       # one row per prey record
stomachs <- read_course("ices_stomachs.csv")   # one row per stomach, empty ones included
lineage  <- read_course("ices_lineage.csv")    # frozen WoRMS lineage, key prey_aphia_id
main4    <- c("Atlantic cod", "Atlantic mackerel", "European plaice", "Whiting")

# Length classes labelled "[20-30[" (lower bound included), in size order
length_bins <- function(length, breaks) {
  labs <- paste0("[", utils::head(breaks, -1), "-", utils::tail(breaks, -1), "[")
  cut(length, breaks = breaks, labels = labs, right = FALSE)
}

# ---- The cleaned data of session 1 (exercise 1.6) ----------------------------
# BE lengths are in mm, DK predator weights in kg; Nematoda are parasites;
# flagged-empty stomachs carry a placeholder row; non-food items and pooled
# samples are removed. The fixes are applied to a copy so that `prey` stays raw.
local({
  x <- prey
  x$length_cm[x$country %in% "BE"] <- x$length_cm[x$country %in% "BE"] / 10
  x$weight_g[x$country %in% "DK"]  <- x$weight_g[x$country %in% "DK"] * 1000
  phylum_of <- lineage$phylum[match(x$prey_aphia_id, lineage$prey_aphia_id)]
  drop <- phylum_of %in% "Nematoda" |
    x$stomach_id %in% stomachs$stomach_id[stomachs$stomach_empty %in% 1] |
    x$item_type == "non_food" |
    x$n_fish_pooled %in% 2
  x[!drop, ]
}) -> clean

# Covariates are ordinary columns: build them with base R before dv_spec()
clean$period <- cut(clean$year, breaks = c(2021.5, 2022, 2024),
                    labels = c("2022", "2023-2024"), include.lowest = TRUE)
length_breaks <- list("Atlantic cod"      = c(0, 20, 30, 40, 120),
                      "Whiting"           = c(0, 15, 20, 25, 60),
                      "European plaice"   = c(0, 20, 25, 30, 60),
                      "Atlantic mackerel" = c(0, 25, 30, 35, 50))
clean$length_class <- NA_character_
for (.p in unique(clean$predator_common)) {
  .i <- clean$predator_common == .p
  .b <- if (.p %in% names(length_breaks)) length_breaks[[.p]] else c(0, 20, 40, 150)
  clean$length_class[.i] <- as.character(length_bins(clean$length_cm[.i], .b))
}
rm(.p, .i, .b)

spec <- dv_spec(predator = "predator_common", predator_latin = "predator_latin",
                stomach = "stomach_id", prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count", digestion = "digestion_label",
                covariates = c("region", "quarter", "period", "length_class"))
prep <- dv_prepare(clean, spec, taxonomy = "table", lineage = lineage, verbose = FALSE)

# ---- Helpers -----------------------------------------------------------------

# A prepared object restricted to some records (keeps spec, ranks, source)
subset_prep <- function(prep, keep) { prep$data <- prep$data[keep, , drop = FALSE]; prep }

# dv_rank_table() keeps one "NA" row per parent (records named to phylum
# Arthropoda but not to class are not the same as records named to nothing).
# For a one-line-per-taxon summary at a rank, add the NA rows up.
rank_share <- function(tree, rank) {
  rt <- dv_rank_table(tree, rank)
  out <- aggregate(cbind(value_occ, pct_occ, value_w, pct_w) ~ label, data = rt, FUN = sum)
  out[order(-out$pct_occ), ]
}

# Number of categories and % of records reported coarser than species, for a
# series of thresholds: a loop over dv_aggregate_rare_prey() (sessions 3-4)
threshold_sweep <- function(prep, thresholds, ...) {
  finest <- utils::tail(prep$ranks, 1)
  do.call(rbind, lapply(thresholds, function(x) {
    a  <- dv_aggregate_rare_prey(prep, x, ...)
    pr <- a$data$prey_rank
    data.frame(threshold    = x,
               n_categories = attr(a, "aggregation")$n_categories,
               pct_coarser  = round(100 * mean(is.na(pr) | pr != finest), 2))
  }))
}

# ---- Subsets and the shared palette ------------------------------------------

prep4    <- subset_prep(prep, prep$data$predator_common %in% main4)
prep_cod <- subset_prep(prep, prep$data$predator_common == "Atlantic cod")
prep_whi <- subset_prep(prep, prep$data$predator_common == "Whiting")
pal_all  <- dv_palette(unique(dv_tree(prep4)$label))   # one colour per taxon, for every panel
