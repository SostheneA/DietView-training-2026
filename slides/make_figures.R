# =============================================================================
# DietView course - figures for the slide decks
# =============================================================================
#
# Regenerates every PNG in slides/images/ (used by the decks slides/NN-*.qmd).
# Run from the project folder (DietView-training-2026/):
#
#   Rscript --vanilla slides/make_figures.R
#
# Needs: DietView, dplyr, ggplot2, plotly, htmlwidgets, vegan, jsonlite,
# rmarkdown (+ pandoc, for the self-contained dashboard). Sunbursts and the
# dashboard are screenshotted with headless Chromium through Playwright
# (slides/screenshot.js); set NODE_PATH to the folder holding the
# 'playwright' Node module and PLAYWRIGHT_BROWSERS_PATH to its browsers
# (or CHROME_PATH to an installed Chrome). If
# that is not available, those PNGs are skipped with a message and the
# others are still made.
#
# All numbers come from the same cleaning as R/course-setup.R (exercise 1.6),
# so the figures agree with the rendered answers in exercises/.
#
# Data: ICES Stomach Content Database, ICES, Copenhagen; extract distributed
# with the R package stomachr (Lindmark 2026).

course_root <- local({   # the first folder upward that holds the .Rproj
  d <- normalizePath(getwd(), winslash = "/")
  repeat {
    if (file.exists(file.path(d, "DietView-training-2026.Rproj"))) break
    up <- dirname(d)
    if (identical(up, d)) stop("Run this script from the DietView-training-2026 project folder.")
    d <- up
  }
  d
})
fig_dir     <- file.path(course_root, "slides", "images")
data_dir    <- file.path(course_root, "data")
stopifnot(file.exists(file.path(data_dir, "ices_prey.csv")))
work_dir <- file.path(tempdir(), "dv_slide_figs")
dir.create(work_dir, showWarnings = FALSE, recursive = TRUE)

suppressPackageStartupMessages({
  library(DietView)
  library(dplyr)
  library(ggplot2)
})

# ---- Look: colors of the course cheat sheet ---------------------------------
teal  <- "#0F5C66"; amber <- "#A8521A"; ink <- "#1D2327"; muted <- "#55606A"
teal_tint <- "#E9F2F3"; line_col <- "#B9C4C8"
pred_cols <- c("Atlantic cod" = "#0F5C66", "Atlantic mackerel" = "#A8521A",
               "European plaice" = "#6E9A3C", "Whiting" = "#5A6FA8")
theme_dv <- function(base = 13) {
  theme_minimal(base_size = base) +
    theme(text = element_text(colour = ink),
          axis.text = element_text(colour = muted),
          plot.title = element_text(face = "bold", colour = teal, size = base + 2),
          plot.subtitle = element_text(colour = muted),
          plot.caption = element_text(colour = muted, size = base - 4, hjust = 0),
          panel.grid.minor = element_blank(),
          panel.grid.major = element_line(colour = "#E3E8EA"),
          strip.text = element_text(face = "bold", colour = teal, size = base),
          legend.position = "bottom")
}
caption_ices <- "Data: ICES Stomach Content Database, ICES, Copenhagen; extract from the R package stomachr (Lindmark 2026)."
save_fig <- function(p, name, w = 8, h = 4.5) {
  ggsave(file.path(fig_dir, name), p, width = w, height = h, dpi = 200, bg = "white")
  message("wrote ", name)
}

# ---- Screenshot helper (headless Chromium via Playwright) -------------------
shot_js <- normalizePath(file.path(course_root, "slides", "screenshot.js"))
can_shoot <- nzchar(Sys.which("node")) &&
  system2("node", c("-e", shQuote("require('playwright')")), stdout = FALSE, stderr = FALSE) == 0
if (!can_shoot) message("Playwright not found: sunburst and dashboard screenshots are skipped.")
shoot <- function(html, png, w, h, js = "-", sel = "-", wait = 2500) {
  if (!can_shoot) return(invisible(FALSE))
  src <- if (grepl("^http", html)) html else normalizePath(html)
  st <- system2("node", c(shot_js, shQuote(src), shQuote(png), w, h,
                          shQuote(js), shQuote(sel), wait))
  if (st == 0) message("wrote ", basename(png))
  invisible(st == 0)
}
save_sunburst <- function(fig, name, size = 640) {
  fig <- plotly::layout(fig, width = size, height = size,
                        font = list(family = "Arial", size = 13),
                        margin = list(t = 60, l = 5, r = 5, b = 5))
  fig <- plotly::config(fig, displayModeBar = FALSE)
  html <- file.path(work_dir, sub("png$", "html", name))
  htmlwidgets::saveWidget(fig, html, selfcontained = FALSE, libdir = "lib")
  shoot(html, file.path(normalizePath(fig_dir), name), size + 20, size + 20,
        sel = ".plotly", wait = 3000)
}

# ---- Data and the cleaning of exercise 1.6 ----------------------------------
read_course <- function(f) read.csv(file.path(data_dir, f), na.strings = c("NA", ""),
                                    stringsAsFactors = FALSE)
prey     <- read_course("ices_prey.csv")
stomachs <- read_course("ices_stomachs.csv")
lineage  <- read_course("ices_lineage.csv")
main4    <- c("Atlantic cod", "Atlantic mackerel", "European plaice", "Whiting")
raw <- prey

prey$length_cm[prey$country %in% "BE"] <- prey$length_cm[prey$country %in% "BE"] / 10
prey$weight_g[prey$country %in% "DK"]  <- prey$weight_g[prey$country %in% "DK"] * 1000
phylum_of <- lineage$phylum[match(prey$prey_aphia_id, lineage$prey_aphia_id)]
steps <- list(
  "Nematoda (parasites)"          = phylum_of %in% "Nematoda",
  "Placeholders in empty stomachs" = prey$stomach_id %in% stomachs$stomach_id[stomachs$stomach_empty %in% 1],
  "Non-food items"                = prey$item_type == "non_food",
  "Pooled samples"                = prey$n_fish_pooled %in% 2)
clean <- prey[!Reduce(`|`, steps), ]
clean$period <- cut(clean$year, breaks = c(2021.5, 2022, 2024),
                    labels = c("2022", "2023-2024"), include.lowest = TRUE)
length_breaks <- list("Atlantic cod"      = c(0, 20, 30, 40, 120),
                      "Whiting"           = c(0, 15, 20, 25, 60),
                      "European plaice"   = c(0, 20, 25, 30, 60),
                      "Atlantic mackerel" = c(0, 25, 30, 35, 50))
clean$length_class <- NA_character_
for (p in unique(clean$predator_common)) {
  i <- clean$predator_common == p
  b <- if (p %in% names(length_breaks)) length_breaks[[p]] else c(0, 20, 40, 150)
  clean$length_class[i] <- as.character(cut(clean$length_cm[i], breaks = b, right = FALSE,
    labels = paste0("[", head(b, -1), "-", tail(b, -1), "[")))
}
spec <- dv_spec(predator = "predator_common", predator_latin = "predator_latin",
                stomach = "stomach_id", prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count", digestion = "digestion_label",
                covariates = c("region", "quarter", "period", "length_class"))
prep <- dv_prepare(clean, spec, taxonomy = "table", lineage = lineage, verbose = FALSE)
subset_prep <- function(prep, keep) { prep$data <- prep$data[keep, , drop = FALSE]; prep }
rank_share <- function(tree, rank) {
  rt <- dv_rank_table(tree, rank)
  out <- aggregate(cbind(value_occ, pct_occ, value_w, pct_w) ~ label, data = rt, FUN = sum)
  out[order(-out$pct_occ), ]
}
prep_cod <- subset_prep(prep, prep$data$predator_common == "Atlantic cod")
prep_whi <- subset_prep(prep, prep$data$predator_common == "Whiting")
prep4    <- subset_prep(prep, prep$data$predator_common %in% main4)

# =============================================================================
# Session 1
# =============================================================================

# S1-a. Course data: records and stomachs per predator (raw table) -----------
top <- raw %>% group_by(predator_common) %>%
  summarise(records = n(), stomachs = n_distinct(stomach_id), .groups = "drop") %>%
  arrange(desc(records)) %>% slice(1:10)
top$predator_common <- factor(top$predator_common, levels = rev(top$predator_common))
top_long <- rbind(
  data.frame(predator = top$predator_common, what = "prey records", n = top$records),
  data.frame(predator = top$predator_common, what = "stomachs with records", n = top$stomachs))
p <- ggplot(top_long, aes(n, predator, fill = what)) +
  geom_col(position = position_dodge(width = 0.75), width = 0.7) +
  scale_fill_manual(values = c("prey records" = teal, "stomachs with records" = "#7FB2B8"), name = NULL) +
  scale_x_continuous(labels = scales::comma) +
  labs(x = NULL, y = NULL, title = "Ten most sampled predators (raw ices_prey.csv)",
       subtitle = "10,018 records, 4,610 stomachs with records, 22 predators", caption = caption_ices) +
  theme_dv(12)
save_fig(p, "s1_predators.png", 8, 4.6)

# S1-b. Finest resolved rank of each record (raw table) -----------------------
prep_raw <- dv_prepare(raw, dv_spec(predator = "predator_common", stomach = "stomach_id",
                                                prey_id = "prey_aphia_id", prey_name = "prey_name"),
                       taxonomy = "table", lineage = lineage, verbose = FALSE)
finest <- rep("Unresolved", nrow(prep_raw$data))
for (r in prep_raw$ranks) finest[!is.na(prep_raw$data[[r]])] <- r
fr <- as.data.frame(prop.table(table(factor(finest, levels = c(prep_raw$ranks, "Unresolved")))) * 100)
names(fr) <- c("rank", "pct")
fr$rank <- factor(tools::toTitleCase(as.character(fr$rank)),
                  levels = tools::toTitleCase(c(prep_raw$ranks, "Unresolved")))
p <- ggplot(fr, aes(rank, pct, fill = rank %in% c("Unresolved"))) +
  geom_col(width = 0.7) +
  geom_text(aes(label = sprintf("%.1f%%", pct)), vjust = -0.4, colour = ink, size = 4.2) +
  scale_fill_manual(values = c(`FALSE` = teal, `TRUE` = amber), guide = "none") +
  scale_y_continuous(limits = c(0, 29), expand = c(0, 0)) +
  labs(x = "Finest rank with a name", y = "% of prey records",
       title = "Where identification stops (frozen WoRMS lineage)",
       subtitle = "Unresolved = the 1,932 unidentified + 67 non-food rows", caption = caption_ices) +
  theme_dv(12)
save_fig(p, "s1_finest_rank.png", 8, 4.4)

# S1-c. Fulton's K by country: two unit errors ---------------------------------
k_df <- rbind(
  data.frame(stage = "as delivered", country = stomachs$country,
             K = 100 * stomachs$weight_g / stomachs$length_cm^3),
  data.frame(stage = "after fix (BE length / 10, DK weight x 1000)", country = stomachs$country,
             K = 100 * ifelse(stomachs$country %in% "DK", stomachs$weight_g * 1000, stomachs$weight_g) /
               ifelse(stomachs$country %in% "BE", stomachs$length_cm / 10, stomachs$length_cm)^3))
k_df <- k_df[is.finite(k_df$K) & k_df$K > 0, ]
k_df$stage <- factor(k_df$stage, levels = unique(k_df$stage))
p <- ggplot(k_df, aes(country, K)) +
  geom_boxplot(outlier.size = 0.4, fill = teal_tint, colour = teal, width = 0.6) +
  scale_y_log10(breaks = c(1e-6, 1e-4, 1e-2, 1), labels = c("0.000001", "0.0001", "0.01", "1")) +
  facet_wrap(~stage) +
  labs(x = NULL, y = "Fulton's K = 100 W / L³ (log scale)",
       title = "Fulton's condition factor exposes two unit errors",
       subtitle = "BE lengths in mm (K ~1000x too small); DK weights in kg (K ~1000x too small)",
       caption = caption_ices) +
  theme_dv(12)
save_fig(p, "s1_fulton_k.png", 8.5, 4.4)

# S1-d. Cleaning log: records removed per step --------------------------------
log <- data.frame(step = c("Nematoda (parasites)", "Placeholder rows\n(flagged empty)",
                           "Non-food items", "Pooled samples"),
                  removed = c(1042, 379, 67, 7), stomachs_left = c(4602, 4223, 4222, 4215))
# recompute from the data to be sure the figure matches the code
rm_n <- c(sum(steps[[1]]), sum(steps[[2]] & !steps[[1]]),
          sum(steps[[3]] & !steps[[1]] & !steps[[2]]),
          sum(steps[[4]] & !steps[[1]] & !steps[[2]] & !steps[[3]]))
log$removed <- rm_n
log$step <- factor(log$step, levels = log$step)
p <- ggplot(log, aes(step, removed)) +
  geom_col(fill = amber, width = 0.6) +
  geom_text(aes(label = paste0(scales::comma(removed), " records\n", scales::comma(stomachs_left), " stomachs left")),
            vjust = -0.25, size = 3.9, colour = ink, lineheight = 0.9) +
  scale_y_continuous(limits = c(0, 1350), expand = c(0, 0)) +
  labs(x = NULL, y = "Records removed",
       title = "Exclusions, in order: 10,018 -> 8,523 records",
       subtitle = "Fixes, not exclusions: BE lengths / 10 (242 stomachs), DK weights x 1000",
       caption = caption_ices) +
  theme_dv(12)
save_fig(p, "s1_cleaning.png", 8, 4.4)

# =============================================================================
# Session 2
# =============================================================================

# S2-a. Explicit-NA tree schematic (toy numbers, as on the cheat sheet) -------
nodes <- data.frame(
  rank  = rep(c("Phylum", "Class", "Order"), c(3, 5, 7)),
  label = c("Arthropoda", "Chordata", "NA",
            "Malacostraca", "NA", "Teleostei", "NA", "NA",
            "Decapoda", "Amphipoda", "NA", "NA", "Gadiformes", "NA", "NA"),
  value = c(60, 30, 10,  50, 10, 30, 0, 10,  30, 20, 0, 10, 30, 0, 10))
nodes <- nodes[nodes$value > 0, ]
nodes$rank <- factor(nodes$rank, levels = c("Phylum", "Class", "Order"))
nodes <- nodes %>% group_by(rank) %>% mutate(x1 = cumsum(value), x0 = x1 - value) %>% ungroup()
nodes$is_na <- nodes$label == "NA"
nodes$y <- 4 - as.integer(nodes$rank)
p <- ggplot(nodes) +
  geom_rect(aes(xmin = x0 + 0.4, xmax = x1 - 0.4, ymin = y - 0.42, ymax = y + 0.42,
                fill = is_na), colour = ifelse(nodes$is_na, "#9AA5AA", teal), linewidth = 0.6) +
  geom_text(aes(x = (x0 + x1) / 2, y = y, label = paste0(label, "\n", value, "%"),
                colour = is_na), size = 4.3, lineheight = 0.9, fontface = "bold") +
  annotate("text", x = -2, y = 3:1, label = c("Phylum", "Class", "Order"), hjust = 1,
           colour = muted, size = 4.5, fontface = "bold") +
  annotate("text", x = 102, y = 3:1, label = "= 100%", hjust = 0, colour = amber,
           size = 4.5, fontface = "bold") +
  scale_fill_manual(values = c(`FALSE` = teal, `TRUE` = "white"), guide = "none") +
  scale_colour_manual(values = c(`FALSE` = "white", `TRUE` = muted), guide = "none") +
  coord_cartesian(xlim = c(-14, 114), clip = "off") +
  theme_void()
save_fig(p, "s2_na_tree.png", 9, 3.2)

# S2-b. Cod sunbursts: records vs weight; whiting with the same palette -------
tree_cod <- dv_tree(prep_cod)
tree_whi <- dv_tree(prep_whi)
tree_pool <- dv_tree(subset_prep(prep, prep$data$predator_common %in% c("Atlantic cod", "Whiting")))
pal <- dv_palette(unique(tree_pool$label))
save_sunburst(dv_sunburst(tree_cod, mode = "occurrence", colors = pal, title = "Atlantic cod",
                          subtitle = "share of prey records (2,304)"), "s2_sunburst_cod_records.png")
save_sunburst(dv_sunburst(tree_cod, mode = "weight", colors = pal, title = "Atlantic cod",
                          subtitle = "share of prey weight"), "s2_sunburst_cod_weight.png")
save_sunburst(dv_sunburst(tree_whi, mode = "occurrence", colors = pal, title = "Whiting",
                          subtitle = "share of prey records (1,605)"), "s2_sunburst_whiting_records.png")

# S2-c. Cod at class rank: records vs numbers vs weight -----------------------
tree_cod_n <- suppressWarnings(dv_tree(prep_cod, currency = "numbers"))
r <- rank_share(tree_cod, "Class"); n <- rank_share(tree_cod_n, "Class")
cls <- c("Malacostraca", "Teleostei", "NA", "Polychaeta", "Ophiuroidea")
cur <- rbind(data.frame(class = cls, currency = "% records", pct = r$pct_occ[match(cls, r$label)]),
             data.frame(class = cls, currency = "% numbers", pct = n$pct_occ[match(cls, n$label)]),
             data.frame(class = cls, currency = "% weight",  pct = r$pct_w[match(cls, r$label)]))
cur$class[cur$class == "NA"] <- "NA (not to class)"
cur$class <- factor(cur$class, levels = c("Malacostraca", "Teleostei", "NA (not to class)", "Polychaeta", "Ophiuroidea"))
cur$currency <- factor(cur$currency, levels = c("% records", "% numbers", "% weight"))
p <- ggplot(cur, aes(class, pct, fill = currency)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  geom_text(aes(label = sprintf("%.1f", pct)), position = position_dodge(width = 0.8),
            vjust = -0.35, size = 3.4, colour = ink) +
  scale_fill_manual(values = c(teal, "#7FB2B8", amber), name = NULL) +
  scale_y_continuous(limits = c(0, 75), expand = c(0, 0)) +
  labs(x = NULL, y = "% within the Class rank", title = "Atlantic cod, Class rank: three currencies",
       subtitle = "2,304 records; 461 have no count (count 0 in numbers), 95 have no weight",
       caption = caption_ices) +
  theme_dv(12)
save_fig(p, "s2_cod_currencies.png", 8, 4.4)

# S2-d. %FO vs record share at class rank, cod and whiting --------------------
fo_vs_share <- function(prep_x, who) {
  fo <- dv_foodweb(prep_x, rank = "class")
  sh <- rank_share(dv_tree(prep_x), "Class")
  out <- merge(fo[, c("taxon", "pct_fo")], sh[, c("label", "pct_occ")], by.x = "taxon", by.y = "label")
  out$predator <- who
  out[order(-out$pct_fo), ][1:5, ]
}
fo <- rbind(fo_vs_share(prep_cod, "Atlantic cod (991 stomachs)"),
            fo_vs_share(prep_whi, "Whiting (892 stomachs)"))
fo$taxon[fo$taxon == "NA"] <- "NA (unid.)"
fo_long <- rbind(data.frame(fo[, c("taxon", "predator")], metric = "%FO (stomachs)", v = fo$pct_fo),
                 data.frame(fo[, c("taxon", "predator")], metric = "% of records", v = fo$pct_occ))
fo_long$metric <- factor(fo_long$metric, levels = c("%FO (stomachs)", "% of records"))
fo_long$taxon <- reorder(fo_long$taxon, -fo_long$v)
p <- ggplot(fo_long, aes(taxon, v, fill = metric)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  geom_text(aes(label = sprintf("%.0f", v)), position = position_dodge(width = 0.8),
            vjust = -0.35, size = 3.4, colour = ink) +
  facet_wrap(~predator, scales = "free_x") +
  scale_fill_manual(values = c(amber, teal), name = NULL) +
  scale_y_continuous(limits = c(0, 75), expand = c(0, 0)) +
  labs(x = NULL, y = "%", title = "%FO counts stomachs, record share counts records",
       subtitle = "Class rank, five largest classes by %FO", caption = caption_ices) +
  theme_dv(12) + theme(axis.text.x = element_text(angle = 25, hjust = 1))
save_fig(p, "s2_fo_vs_share.png", 9, 4.6)

# S2-e. Digestion diagnostic, four main predators -----------------------------
dg <- dv_digestion_diagnostic(prep4, by = "predator_common")
dig_levels <- c("0 pristine", "1 affected", "2 skeletal remains", "not recorded")
dg$digestion <- factor(dg$digestion, levels = dig_levels)
rank_lv <- c("Unresolved", "Kingdom", "Phylum", "Class", "Order", "Family", "Genus", "Species")
dg$finest_rank <- factor(dg$finest_rank, levels = rank_lv)
nlab <- dg %>% group_by(predator_common, digestion) %>% summarise(n = sum(n_records), .groups = "drop")
nlab$xlab <- paste0(sub(" ", "\n", nlab$digestion), "\nn=", scales::comma(nlab$n))
dg <- left_join(dg, nlab[, c("predator_common", "digestion", "xlab")], by = c("predator_common", "digestion"))
rank_cols <- c("Unresolved" = "#FFFFFF", "Kingdom" = "#EEF3F4", "Phylum" = "#D3E4E6", "Class" = "#A9CBCF",
               "Order" = "#7FB2B8", "Family" = "#4C8D95", "Genus" = "#2A737C", "Species" = "#0F5C66")
p <- ggplot(dg, aes(digestion, p_records, fill = finest_rank)) +
  geom_col(width = 0.75, colour = "#9AA5AA", linewidth = 0.2) +
  geom_text(data = nlab, aes(digestion, 103, label = paste0("n=", scales::comma(n))),
            inherit.aes = FALSE, size = 3.2, colour = muted) +
  facet_wrap(~predator_common, nrow = 1) +
  scale_fill_manual(values = rank_cols, name = "Finest rank", drop = FALSE) +
  scale_x_discrete(labels = c("0", "1", "2", "n.r.")) +
  scale_y_continuous(limits = c(0, 107), breaks = seq(0, 100, 25), expand = c(0, 0)) +
  labs(x = "Digestion stage (ICES code; n.r. = not recorded)", y = "% of records",
       title = "Identification depth by digestion stage",
       subtitle = "Labels of codes 0/1/2 (pristine / affected / skeletal remains) are inferred from the older ICES format",
       caption = caption_ices) +
  theme_dv(12) + guides(fill = guide_legend(nrow = 1, reverse = TRUE))
save_fig(p, "s2_digestion.png", 10, 4.8)

# S2-f. Known diet: truth vs kept vs dropped ---------------------------------
f <- function(x) system.file("extdata", x, package = "DietView")
sim <- read.csv(f("dietview_sim.csv"), na.strings = c("NA", ""))
sim_lin  <- read.csv(f("dietview_sim_lineage.csv"), na.strings = c("NA", ""))
full_lin <- read.csv(f("dietview_example_lineage.csv"), na.strings = c("NA", ""))
sim_spec <- dv_spec(predator = "predator_species_common_name", stomach = "stomach_id",
                    prey_name = "verified_name", weight = "prey_weight", digestion = "digestion_level_id")
sim_prep <- dv_prepare(sim, sim_spec, taxonomy = "table", lineage = sim_lin, verbose = FALSE)
sim_prep$data$true_class <- full_lin$class[match(sim_prep$data$true_species, full_lin$verified_name)]
obs <- dv_rank_table(dv_build_tree(sim_prep$data, sim_prep$ranks), "Class")
truth <- 100 * prop.table(table(sim_prep$data$true_class))
ident <- obs[obs$label != "NA", ]; unid <- sum(obs$pct_occ[obs$label == "NA"])
kd <- data.frame(class = names(truth), truth = as.numeric(truth))
kd$kept <- ident$pct_occ[match(kd$class, ident$label)]
kd$dropped <- 100 * kd$kept / sum(ident$pct_occ)
kd$upper <- kd$kept + unid
kd_long <- rbind(data.frame(class = kd$class, what = "truth", v = kd$truth),
                 data.frame(class = kd$class, what = "kept (NA shown)", v = kd$kept),
                 data.frame(class = kd$class, what = "dropped (rescaled)", v = kd$dropped))
kd_long$what <- factor(kd_long$what, levels = c("truth", "kept (NA shown)", "dropped (rescaled)"))
p <- ggplot(kd_long, aes(class, v, fill = what)) +
  geom_blank() +
  geom_rect(data = kd, aes(xmin = as.numeric(factor(class)) - 0.42, xmax = as.numeric(factor(class)) + 0.42,
                          ymin = kept, ymax = upper), inherit.aes = FALSE,
            fill = amber, alpha = 0.15, colour = amber, linewidth = 0.4) +
  geom_col(position = position_dodge(width = 0.8), width = 0.72) +
  geom_text(aes(label = sprintf("%.1f", v)), position = position_dodge(width = 0.8),
            vjust = -0.35, size = 3.5, colour = ink) +
  scale_fill_manual(values = c("#55606A", teal, "#7FB2B8"), name = NULL) +
  scale_y_continuous(limits = c(0, 60), expand = c(0, 0)) +
  labs(x = NULL, y = "% of records (Class)",
       title = "Simulated survey with a known diet (pooled)",
       subtitle = sprintf("%.1f%% of records unidentified at class; amber band = bound [kept, kept + unidentified]", unid),
       caption = "DietView simulated survey (dietview_sim.csv). Directions are inputs of the simulation, not findings.") +
  theme_dv(12)
save_fig(p, "s2_known_diet.png", 8, 4.4)

# =============================================================================
# Session 3
# =============================================================================

# S3-a. Cod: fish share by length class x region, with stomach n -------------
cod <- prep_cod$data
boot_share <- function(d, taxon = "Teleostei", B = 500, seed = 1) {
  set.seed(seed)
  per_st <- d %>% group_by(stomach_id) %>%
    summarise(n = n(), k = sum(class %in% taxon), .groups = "drop")
  est <- replicate(B, { i <- sample.int(nrow(per_st), replace = TRUE)
                        100 * sum(per_st$k[i]) / sum(per_st$n[i]) })
  quantile(est, c(0.05, 0.95))
}
cells <- do.call(rbind, lapply(split(cod, list(cod$length_class, cod$region), drop = TRUE), function(d) {
  pr <- prep_cod; pr$data <- d
  rs <- rank_share(dv_tree(pr), "Class")
  ci <- boot_share(d)
  data.frame(length_class = d$length_class[1], region = d$region[1],
             stomachs = n_distinct(d$stomach_id),
             fish = sum(rs$pct_occ[rs$label == "Teleostei"]), lo = ci[1], hi = ci[2])
}))
cells$small <- ifelse(cells$stomachs < 30, "< 30 stomachs", ">= 30 stomachs")
cells$length_class <- factor(cells$length_class, levels = c("[0-20[", "[20-30[", "[30-40[", "[40-120["))
p <- ggplot(cells, aes(length_class, fish, colour = region, group = region)) +
  geom_line(position = position_dodge(width = 0.35), linewidth = 0.8) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.15, position = position_dodge(width = 0.35)) +
  geom_point(aes(shape = small), size = 3.2, position = position_dodge(width = 0.35), fill = "white", stroke = 1.1) +
  geom_text(aes(label = stomachs, y = hi + 3), position = position_dodge(width = 0.35),
            size = 3.2, show.legend = FALSE) +
  scale_colour_manual(values = c("Baltic Sea" = amber, "North Sea" = teal, "Skagerrak-Kattegat" = "#5A6FA8"), name = NULL) +
  scale_shape_manual(values = c("< 30 stomachs" = 21, ">= 30 stomachs" = 16), name = NULL) +
  labs(x = "Cod length class (cm)", y = "Teleostei, % of records",
       title = "Cod eat more fish as they grow; small cells are uncertain",
       subtitle = "90% bootstrap interval (stomachs resampled); number = stomachs in the cell",
       caption = caption_ices) +
  theme_dv(12)
save_fig(p, "s3_cod_length_region.png", 8.5, 4.6)

# S3-b. Overlap by rank, with the identified share behind it ------------------
pairs <- t(combn(c("Atlantic cod", "Atlantic mackerel", "European plaice", "Whiting"), 2))
ovc <- do.call(rbind, lapply(c("class", "family", "species"), function(rk) {
  o <- dv_overlap(prep4, rank = rk); cv <- attr(o, "coverage")
  data.frame(rank = rk, pair = paste(pairs[, 1], "/", pairs[, 2]),
             overlap = o[cbind(pairs[, 1], pairs[, 2])],
             min_coverage = pmin(cv[pairs[, 1]], cv[pairs[, 2]]))
}))
ovc$pair <- gsub("Atlantic |European ", "", ovc$pair)
ovc$pair <- sub("Whiting", "whiting", ovc$pair)
ovc$rank <- factor(ovc$rank, levels = c("class", "family", "species"))
ovc$low <- ovc$min_coverage < 50
p <- ggplot(ovc, aes(rank, pair)) +
  geom_tile(aes(fill = overlap), colour = "white", linewidth = 1.2) +
  geom_tile(data = ovc[ovc$low, ], fill = NA, colour = amber, linewidth = 1,
            linetype = "22", width = 0.94, height = 0.9) +
  geom_text(aes(label = sprintf("%.2f\n%.0f%% identified", overlap, min_coverage),
                colour = overlap > 0.55), size = 3.4, lineheight = 0.95, show.legend = FALSE) +
  scale_fill_gradient(low = "#F3F6F7", high = teal, limits = c(0, 1), breaks = c(0, 0.5, 1),
                      name = "Schoener overlap") +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = ink)) +
  labs(x = NULL, y = NULL, title = "Diet overlap by rank, and what it rests on",
       subtitle = paste0("Overlap on prey weight; below it, the identified share of the less identified diet.\n",
                         "Dashed orange frame: less than 50% identified at that rank."),
       caption = caption_ices) +
  theme_dv(12) + theme(panel.grid = element_blank(),
                       legend.key.width = grid::unit(1.6, "cm"))
save_fig(p, "s3_overlap_coverage.png", 8.5, 4.8)

# S3-c. Threshold sweep ------------------------------------------------------
threshold_sweep <- function(prep, thresholds, ...)   # as in R/course-setup.R
  do.call(rbind, lapply(thresholds, function(x) data.frame(threshold = x,
    n_categories = attr(dv_aggregate_rare_prey(prep, x, ...), "aggregation")$n_categories)))
thr <- c(1, 2, 3, 5, 10, 15, 20, 25, 30, 40, 50, 75, 100)
sw <- rbind(
  data.frame(threshold = thr, variant = "pooled", n = threshold_sweep(prep4, thresholds = thr)$n_categories),
  data.frame(threshold = thr, variant = "pooled, >= 2 predators",
             n = threshold_sweep(prep4, thresholds = thr, min_predators = 2)$n_categories),
  data.frame(threshold = thr, variant = "per predator",
             n = threshold_sweep(prep4, thresholds = thr, scope = "per_predator")$n_categories))
p <- ggplot(sw, aes(threshold, n, colour = variant)) +
  geom_vline(xintercept = 40, colour = amber, linetype = "dashed") +
  annotate("text", x = 42, y = 190, hjust = 0,
           label = sprintf("chosen: 40 stomachs\n-> %d categories",
                           sw$n[sw$variant == "pooled" & sw$threshold == 40]),
           colour = amber, size = 4, fontface = "bold") +
  geom_line(linewidth = 1) + geom_point(size = 2) +
  scale_colour_manual(values = c("pooled" = teal, "pooled, >= 2 predators" = "#7FB2B8", "per predator" = "#5A6FA8"), name = NULL) +
  labs(x = "Threshold (stomachs a category must reach)", y = "Number of prey categories",
       title = "Categories vs threshold (dv_aggregate_rare_prey())",
       subtitle = "Four main predators, 3,657 stomachs", caption = caption_ices) +
  theme_dv(12)
save_fig(p, "s3_threshold_sweep.png", 8.5, 4.6)

# S3-d. NMDS of haul x predator diets -----------------------------------------
agg <- dv_aggregate_rare_prey(prep4, threshold = 40)
agg$data$unit <- paste(agg$data$haul_id, agg$data$predator_common, sep = " | ")
units <- agg$data %>% group_by(unit, predator_common, region) %>%
  summarise(stomachs = n_distinct(stomach_id), .groups = "drop") %>%
  filter(stomachs >= 3, !is.na(region))
m <- dv_diet_matrix(agg, unit = "unit", currency = "occurrence", include_na = FALSE)
m <- m[rownames(m) %in% units$unit, ]
m <- m[rowSums(m) > 0, colSums(m) > 0]
meta <- units[match(rownames(m), units$unit), ]
dist <- vegan::vegdist(vegan::decostand(m, method = "total"), method = "bray")
set.seed(2026)
nmds <- vegan::metaMDS(dist, k = 2, trymax = 30, trace = 0, autotransform = FALSE)
sc <- as.data.frame(vegan::scores(nmds)); names(sc) <- c("NMDS1", "NMDS2")
sc$predator <- meta$predator_common; sc$region <- meta$region
p <- ggplot(sc, aes(NMDS1, NMDS2, colour = predator, shape = region)) +
  geom_point(size = 2.3, alpha = 0.85) +
  stat_ellipse(aes(group = predator), level = 0.68, linewidth = 0.7, show.legend = FALSE) +
  scale_colour_manual(values = pred_cols, name = NULL) +
  scale_shape_manual(values = c(16, 17, 15), name = NULL) +
  coord_equal() +
  labs(title = sprintf("NMDS of %d haul x predator diets (Bray-Curtis), stress = %.3f", nrow(m), nmds$stress),
       subtitle = "30 prey categories (threshold 40); units with >= 3 stomachs; ellipses: 68%",
       caption = caption_ices) +
  theme_dv(11) + theme(legend.box = "vertical", legend.spacing.y = unit(0, "pt"))
save_fig(p, "s3_nmds.png", 7.5, 6)

# =============================================================================
# Session 4: dashboard, species cards (screenshots)
# =============================================================================
img_dir <- file.path(work_dir, "images"); dir.create(img_dir, showWarnings = FALSE)
draw_placeholder <- function(file, label, col) {
  grDevices::png(file, width = 360, height = 220)
  op <- par(mar = c(0, 0, 0, 0)); plot.new(); rect(0, 0, 1, 1, col = col, border = NA)
  text(0.5, 0.5, label, cex = 2, col = "white"); par(op); invisible(grDevices::dev.off())
}
draw_placeholder(file.path(img_dir, "atlantic_cod.png"), "Atlantic cod", pred_cols[["Atlantic cod"]])
draw_placeholder(file.path(img_dir, "merlangius_merlangus.png"), "Whiting", pred_cols[["Whiting"]])
plaice_png <- file.path(work_dir, "my_plaice_photo.png")
draw_placeholder(plaice_png, "European plaice", pred_cols[["European plaice"]])
draw_placeholder(file.path(img_dir, "atlantic_mackerel.png"), "Atlantic mackerel", pred_cols[["Atlantic mackerel"]])
jsonlite::write_json(list(author = "Course placeholder (mackerel)", license = "CC0",
                          url = "https://example.org/photos/mackerel"),
                     file.path(img_dir, "atlantic_mackerel.json"), auto_unbox = TRUE)
species_info <- list(
  "Atlantic cod" = list(desc = "Demersal gadid; eats crustaceans when small, fish when large.",
                        author = "Course placeholder (cod)", license = "CC BY", url = "https://example.org/photos/cod"),
  "Whiting" = list(desc = "Gadid of the shelf; crustaceans and small fish."),
  "European plaice" = list(desc = "Flatfish; polychaetes, bivalves, brittle stars.",
                           photo = plaice_png, author = "Course placeholder (plaice)", license = "CC BY-SA"),
  "Atlantic mackerel" = list(desc = "Pelagic; zooplankton and small fish."))
dash <- file.path(work_dir, "dashboard.html")
dv_export_dashboard(prep4, output = dash, strata = c("region", "quarter"),
              cross = list(c("length_class", "region")), bands = c("occurrence", "weight"),
              length_col = "length_cm", species_info = species_info, image_dir = img_dir,
              title = "ICES stomach contents 2020-2024: four main predators",
              self_contained = rmarkdown::pandoc_available())
fd <- normalizePath(fig_dir)
shoot(dash, file.path(fd, "s4_dashboard_home.png"), 1280, 760,
      js = "window.scrollTo(0, 140);", wait = 3000)
shoot(dash, file.path(fd, "s4_dashboard_cod.png"), 1280, 820,
      js = paste0("showTab('view_p1_Atlantic_cod'); document.querySelector(",
                  "'#view_p1_Atlantic_cod .diet-band h2').scrollIntoView();"), wait = 4000)
# Cropped versions used on the slides (magick, when installed)
if (can_shoot && requireNamespace("magick", quietly = TRUE)) {
  crop_png <- function(src, dst, geometry, width) {
    if (!file.exists(src)) return(invisible(FALSE))
    im <- magick::image_crop(magick::image_read(src), geometry)
    magick::image_write(magick::image_resize(im, as.character(width)), dst)
    message("wrote ", basename(dst))
  }
  crop_png(file.path(fd, "s4_dashboard_home.png"), file.path(fd, "s4_dashboard_home_crop.png"),
           "2400x1480+80+0", 1760)
  crop_png(file.path(fd, "s4_dashboard_cod.png"), file.path(fd, "s4_dashboard_cod_crop.png"),
           "1300x1000+630+0", 900)
}
shoot(dash, file.path(fd, "s4_species_card.png"), 1280, 760, sel = ".species-card[data-order='1']", wait = 3000)

# ---- The Shiny explorer (optional: needs a free local port) -----------------
# The app is started in a background R process, screenshotted, then stopped.
saveRDS(prep4, file.path(work_dir, "prep4.rds"))
app_r <- file.path(work_dir, "run_app.R")
writeLines(c("suppressPackageStartupMessages(library(DietView))",
             sprintf("prep4 <- readRDS('%s')", normalizePath(file.path(work_dir, "prep4.rds"))),
             "run_dietview(prep4, port = 8799, launch.browser = FALSE)"), app_r)
if (can_shoot) {
  rscript <- file.path(R.home("bin"), "Rscript")
  system2(rscript, c("--vanilla", app_r), wait = FALSE, stdout = FALSE, stderr = FALSE)
  Sys.sleep(20)
  shoot("http://127.0.0.1:8799", file.path(fd, "s4_shiny_app.png"), 1280, 800, wait = 8000)
  pid <- suppressWarnings(system("pgrep -f run_app.R", intern = TRUE))
  if (length(pid)) tools::pskill(as.integer(pid))
}

message("All figures written to ", fig_dir)
