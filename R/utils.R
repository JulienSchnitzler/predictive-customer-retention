# utils.R (option)
source(here::here("R", "01_ingestion.R"))
source(here::here("R", "02_preparation.R"))
source(here::here("R", "03_modelisation.R"))
source(here::here("R", "04_restitution.R"))

# ---- Session info (reproductibilité) ----
writeLines(capture.output(sessionInfo()), here::here("session_info.txt"))
log_msg("[run_all] session_info.txt generated")