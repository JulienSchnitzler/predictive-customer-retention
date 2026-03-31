# 02_preparation.R — Préparation du dataset (Version optimisée)
suppressPackageStartupMessages({
  library(tidyverse)
  library(janitor)
  library(lubridate)
  library(here)
})

# -----------------------------------------------------------------------------
# Charger les données du starter pack

message("Chargement des données")

paths <- c(
  cust = here("data", "raw", "customers.csv"),
  tx   = here("data", "raw", "transactions.csv"),
  reg  = here("data", "raw", "regions_mapping.csv"),
  lab  = here("data", "raw", "labels.csv"),
  chan = here("data", "raw", "channels_mapping.json")
)

customers       <- read_csv(paths["cust"], show_col_types = FALSE) %>% clean_names()
transactions    <- read_csv(paths["tx"],   show_col_types = FALSE) %>% clean_names()
regions_mapping <- read_csv(paths["reg"],  show_col_types = FALSE) %>% clean_names()
labels          <- read_csv(paths["lab"],  show_col_types = FALSE) %>% clean_names()
channels_mapping <- jsonlite::fromJSON(paths["chan"]) %>% as_tibble() %>% clean_names()

# TODO 1: parser les dates
customers    <- customers    %>% mutate(
  gender = str_to_lower(replace_na(gender, "unknown")),
  region = str_to_lower(replace_na(region, "unknown")),
  signup_date = ymd(signup_date)
  )
transactions <- transactions %>% mutate(date = ymd(date))
ref_date     <- max(transactions$date, na.rm = TRUE) + days(1)

# -----------------------------------------------------------------------------
# TODO 2: features transactions (RFM, refunds, canaux)

message("Création de nouvelles variables - RFM, refunds, canaux ...")

tx_features <- transactions %>%
  left_join(channels_mapping, by = "channel") %>%
  group_by(customer_id) %>%
  summarise(
    # Récence
    recency_days_tx = as.numeric(ref_date - max(date)),
    tx_longevity    = as.numeric(max(date) - min(date)),
    recent_buy      = sum(date >= (ref_date - days(90))),
    old_buy         = sum(date < (ref_date - days(90)) & date >= (ref_date - days(180))),
    velocity        = (recent_buy + 1) / (old_buy + 1),
    # Fréquence
    tx_n            = n(),
    # Montant
    tx_total_amount = sum(amount, na.rm = TRUE),
    tx_aov          = tx_total_amount / tx_n,
    tx_max_amount   = max(amount, na.rm = TRUE),
    tx_sd_amount    = sd(amount, na.rm = TRUE),
    amount_last_3m  = sum(amount[date >= (ref_date - days(90))], na.rm = TRUE),
    amount_prior_3m = sum(amount[date < (ref_date - days(90)) & date >= (ref_date - days(180))], na.rm = TRUE),
    money_velocity  = (amount_last_3m + 1) / (amount_prior_3m + 1),
    # Refunds
    tx_refund_n          = sum(amount < 0, na.rm = TRUE),
    tx_refund_amount_sum = sum(amount[amount < 0], na.rm = TRUE),
    refund_rate          = tx_refund_n / tx_n,
    # Canaux
    n_channels     = n_distinct(channel),
    is_omnichannel = if_else(n_channels > 1, 1, 0),
    share_online   = sum(channel_type == "online", na.rm = TRUE) / tx_n,
  ) %>% 
  ungroup()


message("Création de dataset_clean")

# Création de dataset_clean
dataset_clean <- customers %>%
  left_join(tx_features,     by = "customer_id") %>%
  left_join(labels,          by = "customer_id") %>%
  left_join(regions_mapping, by = "region") %>%
  
  mutate(
    tenure_days = as.numeric(ref_date - signup_date),
    
    # Imputations
    across(c(tx_n, tx_total_amount, tx_aov, tx_max_amount, tx_sd_amount, 
             tx_longevity, tx_refund_n, tx_refund_amount_sum, refund_rate,
             n_channels, is_omnichannel, share_online,
             recent_buy, old_buy, velocity, 
             amount_last_3m, amount_prior_3m, money_velocity), ~ replace_na(.x, 0)),
    
    recency_days_tx = replace_na(recency_days_tx, 999),
    
    # Standardisation
    gender = str_to_lower(gender),
    region = str_to_lower(region),
    
    # Target
    is_active        = if_else(is_active == "yes", 1, 0, missing = 0),
    support_pressure = support_tickets / (tenure_days + 1)
  )


# -----------------------------------------------------------------------------
# Création du dictionnaire mis à jour

message("Création du dictionnaire")

dict <- tibble(
  variable = names(dataset_clean),
  type     = sapply(dataset_clean, class) %>% as.character(),
  description = case_when(
    # Démographie et base
    variable == "customer_id"          ~ "ID unique du client",
    variable == "age"                  ~ "Âge du client",
    variable == "gender"               ~ "Genre (m/f/unknown)",
    variable == "region"               ~ "Code région (ex: IDF, ARA)",
    variable == "region_group"         ~ "Nom complet de la région",
    variable == "signup_date"          ~ "Date d'inscription initiale",
    variable == "marketing_opt_in"     ~ "Abonnement newsletter (0/1)",
    variable == "tenure_days"          ~ "Ancienneté du compte en jours",
    
    # Transactions
    variable == "tx_n"                 ~ "Nombre total de transactions",
    variable == "tx_total_amount"      ~ "Montant total cumulé (CA)",
    variable == "tx_aov"               ~ "Panier moyen (Average Order Value)",
    variable == "tx_max_amount"        ~ "Montant de l'achat le plus élevé",
    variable == "tx_sd_amount"         ~ "Écart-type des montants (stabilité du budget)",
    variable == "tx_longevity"         ~ "Jours entre le premier et le dernier achat",
    variable == "recency_days_tx"      ~ "Jours écoulés depuis la dernière transaction",
    
    # Refunds
    variable == "tx_refund_n"          ~ "Nombre de remboursements",
    variable == "tx_refund_amount_sum" ~ "Montant total remboursé",
    variable == "refund_rate"          ~ "Taux de retour (Nb refunds / Nb transactions)",
    
    # Canaux
    variable == "n_channels"           ~ "Nombre de canaux de vente différents utilisés",
    variable == "is_omnichannel"       ~ "Indicateur multi-canal (1 si > 1 canal)",
    variable == "share_online"         ~ "Proportion des achats effectués en ligne",
    
    # Fréquence et montant
    variable == "recent_buy"           ~ "Nombre d'achats (0-90 jours)",
    variable == "old_buy"              ~ "Nombre d'achats (90-180 jours)",
    variable == "velocity"             ~ "Vélocité de fréquence (Ratio achats récents/anciens)",
    variable == "amount_last_3m"       ~ "Dépenses cumulées (0-90 jours)",
    variable == "amount_prior_3m"      ~ "Dépenses cumulées (90-180 jours)",
    variable == "money_velocity"       ~ "Vélocité financière (Ratio dépenses récentes/anciennes)",
    
    # Support et cible
    variable == "support_tickets"      ~ "Nombre total de tickets au support client",
    variable == "support_pressure"     ~ "Pression de support (Tickets par jour d'ancienneté)",
    variable == "is_active"            ~ "Statut d'activité (1: Oui, 0: Non) - Variable cible",
    
    TRUE                               ~ "Variable dérivée ou technique"
  )
)

# -----------------------------------------------------------------------------
# Exports

message("Export de dataset_clean.csv et variable_dictionary.csv")

dir.create(here("data", "processed"), recursive = TRUE, showWarnings = FALSE)
write_csv(dataset_clean, here("data", "processed", "dataset_clean.csv"))
write_csv(dict, here("data", "processed", "variable_dictionary.csv"))

message("Fichiers et dictionnaire exportés dans data/processed/")