# DietView course - figure of the "Going further" module (session 5)
# Needs the development version of DietView (0.1.0.9000 or later):
#   pak::pak("SostheneA/DietView@DietView_dev")
# Run from the course root: Rscript slides/make_figures_dev.R

suppressMessages({library(DietView); library(ggplot2)})
ranks <- c("kingdom","phylum","class","order","family","genus","species")
lin <- gsl_redfish_lineage[c("prey_name", ranks)]
spec_v <- dv_spec(predator="predator", predator_latin="predator_latin", stomach="sample_id", prey_name="prey_name", weight="prey_weight_g", covariates="size_class")
vis <- suppressWarnings(dv_prepare(gsl_redfish_sca, spec_v, taxonomy="table", lineage=lin, verbose=FALSE))
d0 <- merge(gsl_redfish_dna, gsl_redfish_lineage, by="prey_name", all.x=TRUE)
not_prey <- c("Sebastes","Nematoda","Fungi","Insecta","Collembola","Psocodea","Mammalia","Amoebozoa","Rotifera","Chromista","Plantae")
d <- dv_filter_reads(d0, "sample_id","reads", exclude=not_prey, drop_unresolved=TRUE, min_sample_reads=1000, min_rra=0.01, verbose=FALSE)
spec_d <- dv_spec(predator="predator", predator_latin="predator_latin", stomach="sample_id", prey_name="prey_name", weight="reads", weight_type="rra", covariates="size_class")
dna <- dv_prepare(d, spec_d, taxonomy="columns", verbose=FALSE)
cmp <- dv_compare_methods(vis, dna, rank="order", labels=c("Visual","DNA"), ci=TRUE, n_boot=999, seed=2025)
x <- cmp[cmp$fo_a > 2 | cmp$fo_b > 2, ]
p <- ggplot(x, aes(fo_a, fo_b)) + geom_abline(linetype=2, colour="grey60") +
  geom_errorbar(aes(ymin=fo_b_lo, ymax=fo_b_hi), width=0, colour="#0F5C66", alpha=.6) +
  geom_errorbarh(aes(xmin=fo_a_lo, xmax=fo_a_hi), height=0, colour="#0F5C66", alpha=.6) +
  geom_point(size=3, colour="#0F5C66") +
  geom_text(data=x[x$fo_a > 2, ], aes(label=taxon), hjust=-0.15, vjust=-0.4, size=3.6) +
  coord_equal(xlim=c(0,70), ylim=c(0,70)) +
  labs(x="Visual examination: % of stomachs", y="COI metabarcoding: % of stomachs",
       title="Prey orders in the same 173 redfish stomachs", subtitle="Frequency of occurrence with 95 % paired bootstrap intervals.\nUnlabelled points near 0: orders found by DNA alone.",
       caption="Data: Brown-Vuillemin et al. 2025 (CC0)") +
  theme_minimal(base_size=13) + theme(panel.grid.minor=element_blank())
ggsave("slides/images/s5_two_methods.png", p, width=8, height=7, dpi=150, bg="white")
