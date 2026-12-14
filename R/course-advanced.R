# Optional DEV modules. No network calls or model fitting.
library(DietView)
required <- c("dv_composition", "dv_diversity", "dv_overlap", "dv_turnover",
              "dv_network_metrics", "dv_wide_to_long")
stopifnot(all(required %in% getNamespaceExports("DietView")))
advanced_file <- function(name) {
  path <- system.file("extdata", "case-studies", name, package="DietView")
  if (!nzchar(path)) stop("Install the updated DietView development branch including case-study data.")
  path
}
advanced_hardparts <- function() {
  raw <- read.csv(advanced_file("Harbour_Seal_Hardparts_Diet_Data.csv"),
                  check.names=FALSE,fileEncoding="UTF-8-BOM")
  d <- data.frame(predator="Harbour seal",sample=trimws(raw[["Sample ID"]]),
                  category=trimws(raw[["Prey species"]]))
  d <- d[!is.na(d$sample) & nzchar(d$sample),]
  d$category[is.na(d$category) | !nzchar(d$category)] <- NA_character_
  d <- unique(d)
  sp <- dv_spec("predator","sample",prey_name="category",ranks="category",unit_label="scat")
  list(raw=d, prep=dv_prepare(d,sp,taxonomy="columns",verbose=FALSE))
}
advanced_qfasa <- function() {
  w <- read.csv(advanced_file("qfasa-balanced.csv"))
  w$unit <- paste(w$Seal.ID,w$Year,sep="_")
  src <- setdiff(names(w),c("Seal.ID","Year","unit"))
  stopifnot(all(abs(rowSums(w[src])-1)<.001))
  d <- dv_wide_to_long(w,taxa_in="columns",id_cols=c("unit","Seal.ID","Year"),
                      sample="unit",value="p",taxon="source",drop_zero=FALSE)
  d$predator <- "Seal (example)"
  sp <- dv_spec("predator","unit",prey_name="source",weight="p",
                ranks="source",weight_type="estimated",covariates="Year")
  list(raw=w, sources=src, prep=dv_prepare(d,sp,taxonomy="columns",verbose=FALSE))
}
advanced_isotopes <- function() {
  d <- data.frame(region=rep(paste("Region",1:3),each=3),
    source=rep(c("Deer","Marine Mammals","Salmon"),3),
    mean=c(.689,.128,.183,.560,.179,.261,.486,.230,.284),
    lower=c(.280,.005,.011,.215,.029,.057,.052,.013,.027),
    upper=c(.928,.392,.584,.841,.431,.603,.875,.649,.845),
    predator="Wolf")
  sp <- dv_spec("predator","region",prey_name="source",weight="mean",
                weight_type="estimated",ranks="source")
  list(raw=d,prep=dv_prepare(d,sp,taxonomy="columns",verbose=FALSE))
}
