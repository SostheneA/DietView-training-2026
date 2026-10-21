# Build the training data for the DietView course from public ICES stomach
# content data.
#
# Source: the extract of the ICES stomach content database (new format,
# 2020-2024) shipped with the R package stomachr (Lindmark 2026, MIT,
# https://github.com/maxlindmark/stomachr), and the WoRMS classification that
# stomachr built for those AphiaIDs. Copies of both are in data/raw/.
# Data acknowledgment: ICES Stomach Content Database, ICES, Copenhagen.
#
# Run from the project folder (DietView-training-2026/, or any subfolder):
#   Rscript data-raw/build_training_data.R
# Writes, in data/:
#   ices_prey.csv       one row per prey record (the DietView input table)
#   ices_stomachs.csv   one row per predator stomach, empty ones included
#   ices_lineage.csv    AphiaID -> kingdom ... species (a frozen lineage table)

# the project folder: the first folder upward that holds the .Rproj
course_root <- local({
  d <- normalizePath(getwd(), winslash = "/")
  repeat {
    if (file.exists(file.path(d, "DietView-training-2026.Rproj"))) break
    up <- dirname(d)
    if (identical(up, d)) stop("Run this script from the DietView-training-2026 project folder.")
    d <- up
  }
  d
})
data_dir <- file.path(course_root, "data")

raw <- function(f) read.csv(file.path(data_dir, "raw", f), stringsAsFactors = FALSE,
                            na.strings = c("NA", ""))

files <- raw("File_information.csv")
hauls <- raw("HaulInformation.csv")
preds <- raw("PredatorInformation.csv")
prey  <- raw("PreyInformation.csv")
worms <- raw("worms_lookup_stomachr.csv")

# ---- lineage table: the seven ranks DietView uses ---------------------------
kingdom_of <- function(phylum) {
  ifelse(phylum %in% c("Chlorophyta"), "Plantae",
         ifelse(phylum %in% c("Ochrophyta"), "Chromista", "Animalia"))
}
species_of <- function(name, rank) {
  sp <- ifelse(rank %in% c("Species", "Subspecies"), name, NA_character_)
  # a subspecies is reported under its species
  vapply(strsplit(sp, " "), function(x) if (all(is.na(x))) NA_character_
         else paste(x[1:2], collapse = " "), character(1))
}
lineage <- data.frame(
  prey_aphia_id   = worms$aphia_id,   # same name as the key column of ices_prey.csv
  scientific_name = worms$scientific_name,
  worms_rank      = worms$rank,
  kingdom = kingdom_of(worms$phylum),
  phylum  = worms$phylum,
  class   = worms$class,
  order   = worms$order,
  family  = worms$family,
  genus   = worms$genus,
  species = species_of(worms$scientific_name, worms$rank),
  stringsAsFactors = FALSE
)
# A name that is itself a rank above species (e.g. "Crustacea", a subphylum)
# keeps only the ranks WoRMS gives it; everything finer stays NA, which is
# exactly what DietView shows as the unidentified share.
lineage <- lineage[!duplicated(lineage$prey_aphia_id), ]

# ---- stomachs (predators) ----------------------------------------------------
common <- c(
  "Gadus morhua" = "Atlantic cod", "Merlangius merlangus" = "Whiting",
  "Pleuronectes platessa" = "European plaice", "Scomber scombrus" = "Atlantic mackerel",
  "Trachurus trachurus" = "Atlantic horse mackerel", "Merluccius merluccius" = "European hake",
  "Chelidonichthys lucerna" = "Tub gurnard", "Amblyraja radiata" = "Thorny skate",
  "Squalus acanthias" = "Spiny dogfish", "Scophthalmus maximus" = "Turbot",
  "Scophthalmus rhombus" = "Brill", "Raja clavata" = "Thornback ray",
  "Lophius piscatorius" = "Angler", "Molva molva" = "Ling",
  "Eutrigla gurnardus" = "Grey gurnard", "Pollachius pollachius" = "Pollack",
  "Leucoraja naevus" = "Cuckoo ray", "Raja montagui" = "Spotted ray",
  "Raja brachyura" = "Blonde ray", "Hippoglossus hippoglossus" = "Atlantic halibut",
  "Alosa fallax" = "Twaite shad", "Mustelus asterias" = "Starry smooth-hound",
  "Mustelus" = "Smooth-hounds")

h <- hauls[match(preds$tblHaulID, hauls$tblHaulID), ]
latin <- worms$scientific_name[match(preds$AphiaIDPredator, worms$aphia_id)]
region <- with(h, ifelse(Survey %in% c("BITS", "G1022", "G2829"), "Baltic Sea",
                  ifelse(HaulLat > 57 & HaulLong > 7.5, "Skagerrak-Kattegat", "North Sea")))

stomachs <- data.frame(
  stomach_id      = paste0("S", preds$tblPredatorInformationID),
  haul_id         = paste0("H", preds$tblHaulID),
  country         = files$Country[match(preds$tblUploadID, files$tblUploadID)],
  survey          = h$Survey,
  year            = preds$Year,
  month           = preds$Month,
  quarter         = (preds$Month - 1) %/% 3 + 1,
  lat             = h$HaulLat,
  lon             = h$HaulLong,
  ices_rectangle  = h$ICESrectangle,
  depth_m         = h$Depth,
  region          = region,
  predator_aphia_id = preds$AphiaIDPredator,
  predator_latin  = latin,
  predator_common = unname(common[latin]),
  n_fish_pooled   = preds$Number,
  length_cm       = preds$Length,
  weight_g        = preds$IndWgt,
  stomach_empty   = preds$StomachEmpty,
  regurgitated    = preds$Regurgitated,
  stringsAsFactors = FALSE
)

# ---- prey records ---------------------------------------------------------------
# A prey row with no AphiaID, weight, count or digestion stage is how the ICES
# export gives an EMPTY stomach a row; it is not an unidentified prey (same rule
# as stomachr::join_stomach_data()). Those rows are dropped.
placeholder <- is.na(prey$AphiaIDPrey) & is.na(prey$Weight) & is.na(prey$Count) &
  is.na(prey$DigestionStage) & is.na(prey$OtherItems)
prey <- prey[!placeholder, ]

country <- files$Country[match(prey$tblUploadID, files$tblUploadID)]
unit_w  <- ifelse(is.na(prey$UnitWgt), ifelse(country == "NO", "mg", "g"), prey$UnitWgt)
unit_l  <- ifelse(is.na(prey$UnitLngt), ifelse(country == "NO", "cm", "mm"), prey$UnitLngt)

other <- tolower(trimws(prey$OtherItems))
non_food <- !is.na(other) & grepl("sand|stone|plastic|wood", other) &
  !grepl("organic", other)
item_type <- ifelse(!is.na(prey$AphiaIDPrey), "prey",
                    ifelse(non_food, "non_food", "unidentified"))
prey_name <- worms$scientific_name[match(prey$AphiaIDPrey, worms$aphia_id)]
prey_name[item_type == "unidentified"] <- "Unidentified material"
prey_name[item_type == "non_food"] <- prey$OtherItems[item_type == "non_food"]

prey_tab <- data.frame(
  stomach_id     = paste0("S", prey$tblPredatorInformationID),
  prey_aphia_id  = prey$AphiaIDPrey,
  prey_name      = prey_name,
  item_type      = item_type,
  digestion_stage = prey$DigestionStage,
  # ICES codes 0/1/2. Labels inferred from the older ICES format ("Pristine",
  # "Affected by digestion", "Skeletal remains"), whose shares match codes
  # 0/1/2 closely: check them against the ICES vocabulary before teaching.
  digestion_label = ifelse(is.na(prey$DigestionStage), "not recorded",
    c("0" = "0 pristine", "1" = "1 affected", "2" = "2 skeletal remains")[
      as.character(prey$DigestionStage)]),
  prey_count     = prey$Count,
  prey_weight_g  = ifelse(unit_w == "mg", prey$Weight / 1000, prey$Weight),
  prey_length_cm = ifelse(unit_l == "mm", prey$Length / 10, prey$Length),
  stringsAsFactors = FALSE
)
# carry the stomach-level variables onto each prey record (long table)
prey_tab <- cbind(prey_tab,
                  stomachs[match(prey_tab$stomach_id, stomachs$stomach_id),
                           setdiff(names(stomachs), "stomach_id")])

dir.create(data_dir, showWarnings = FALSE)
write.csv(prey_tab, file.path(data_dir, "ices_prey.csv"), row.names = FALSE, na = "")
write.csv(stomachs, file.path(data_dir, "ices_stomachs.csv"), row.names = FALSE, na = "")
write.csv(lineage, file.path(data_dir, "ices_lineage.csv"), row.names = FALSE, na = "")

message(sprintf("dropped %d empty-stomach placeholder rows", sum(placeholder)))
message(sprintf("ices_prey.csv: %d prey records (%d prey, %d unidentified, %d non-food) in %d stomachs",
                nrow(prey_tab), sum(item_type == "prey"), sum(item_type == "unidentified"),
                sum(item_type == "non_food"), length(unique(prey_tab$stomach_id))))
message(sprintf("ices_stomachs.csv: %d stomachs (%d empty), %d predator taxa",
                nrow(stomachs), sum(stomachs$stomach_empty %in% 1),
                length(unique(stomachs$predator_latin))))
message(sprintf("ices_lineage.csv: %d taxa", nrow(lineage)))
