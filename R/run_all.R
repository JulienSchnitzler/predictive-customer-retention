# =============================================================================
# ORCHESTRATEUR GLOBAL
# =============================================================================

if (!require("here")) install.packages("here")
library(here)

message("--- Lancement du pipeline complet depuis /R ---")
start_all <- Sys.time()

# Exécution des scripts dans l'ordre

message(">> 1/5 Ingestion...")
source(here("R", "01_ingestion.R"))

message(">> 2/5 Préparation...")
source(here("R", "02_preparation.R"))

message(">> 3/5 Modélisation & Scoring...")
source(here("R", "03_modelisation.R"))

message(">> 4/5 Visualisations...")
source(here("R", "04_restitution.R"))

message(">> 5/5 Rapport Final...")
# On compile le Rmd situé dans /reports
rmarkdown::render(here("reports", "rapport_decisionnel.Rmd"))

# Finalisation
writeLines(capture.output(sessionInfo()), here("session_info.txt"))

end_all <- Sys.time()
message(paste("--- Terminé en", round(difftime(end_all, start_all, units = "secs"), 1), "s ---"))
