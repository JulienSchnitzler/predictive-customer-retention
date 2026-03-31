# 01_ingestion.R — Ingestion & QA
suppressPackageStartupMessages({
  library(tidyverse)
  library(janitor)
  library(here)
  library(jsonlite)
  library(lubridate)
  library(naniar)
})

# --------------------------------------------------------------------------
# TODO 1: importer les sources (customers, transactions, labels, mappings)

paths <- c(
  cust = here("data", "raw", "customers.csv"),
  tx   = here("data", "raw", "transactions.csv"),
  reg  = here("data", "raw", "regions_mapping.csv"),
  lab  = here("data", "raw", "labels.csv"),
  chan = here("data", "raw", "channels_mapping.json")
)

# Vérification de l'existence des fichiers
missing <- paths[!file.exists(paths)]
missing

# --------------------------------------------------------------------------
# TODO 2: clean_names()

customers <- readr::read_csv(paths["cust"], show_col_types = FALSE) %>% janitor::clean_names()
transactions <- readr::read_csv(paths["tx"], show_col_types = FALSE) %>% janitor::clean_names()
regions_mapping <- readr::read_csv(paths["reg"], show_col_types = FALSE) %>% janitor::clean_names()
labels <- readr::read_csv(paths["lab"], show_col_types = FALSE) %>% janitor::clean_names()
channels_mapping <- jsonlite::fromJSON(paths["chan"]) %>% as_tibble() %>% janitor::clean_names()


# --------------------------------------------------------------------------
# TODO 3: QA : NA, doublons, clés, cohérence, valeurs aberrantes


# Harmonisation des dates
customers    <- customers    %>% mutate(signup_date = ymd(signup_date))
transactions <- transactions %>% mutate(date        = ymd(date))


# Shape des dataframes
tibble(
  table = c("customers","transactions","regions_mapping","labels","channels_mapping"),
  n_rows = c(nrow(customers), nrow(transactions), nrow(regions_mapping), nrow(labels), nrow(channels_mapping)),
  n_cols = c(ncol(customers), ncol(transactions), ncol(regions_mapping), ncol(labels), ncol(channels_mapping))
)
# - Les tables ont un nombre de colonnes et de lignes cohérents.


# Inspection rapide
head(customers,3)
head(transactions,3)
head(regions_mapping,3)
head(labels,3)
head(channels_mapping,3)


summary(customers)
summary(transactions)
summary(regions_mapping)
summary(labels)
summary(channels_mapping)


str(customers)
# customer_id     : num [1:900] 2e+05 2e+05 2e+05 2e+05 2e+05 ...
# age             : num [1:900] 44 54 27 55 73 26 37 59 55 58 ...
# gender          : chr [1:900] "F" "F" "F" "M" ...
# region          : chr [1:900] "OCC" "ARA" "BRE" "OCC" ...
# signup_date     : Date[1:900], format: "2023-01-29" "2022-08-08" "2023-12-29" "2023-04-26" ...
# marketing_opt_in: num [1:900] 1 1 1 1 1 1 1 0 1 1 ...
# support_tickets : num [1:900] 0 0 0 1 1 3 0 2 2 1 ...

str(transactions)
# customer_id: num [1:7200] 200794 200241 200291 200729 200594 ...
# date       : Date[1:7200], format: "2023-01-25" "2023-12-09" "2023-03-31" "2023-12-28" ...
# amount     : num [1:7200] 63.97 28.3 17.31 8.75 53.16 ...
# channel    : chr [1:7200] "web" "web" "web" "web" ...

str(regions_mapping)
# region      : chr [1:10] "IDF" "HDF" "GES" "BFC" ...
# region_group: chr [1:10] "Ile-de-France" "Nord" "Est" "Est" ...

str(labels)
# customer_id: num [1:900] 2e+05 2e+05 2e+05 2e+05 2e+05 ...
# is_active  : chr [1:900] "yes" "yes" "no" "yes" ...

str(channels_mapping)
# channel     : chr [1:4] "web" "store" "partner" "callcenter"
# channel_type: chr [1:4] "online" "offline" "partner" "assisted"


# Ajustement des formats DATE --> Correction robuste (si format ISO YYYY-MM-DD)
class(customers$signup_date)
class(transactions$date)

customers <- customers %>%
  mutate(signup_date = ymd(signup_date))

transactions <- transactions %>%
  mutate(date = ymd(date))

class(customers$signup_date)
class(transactions$date)

## VALEURS MANQUANTES 

customers %>% summarise(across(everything(), ~ sum(is.na(.))))
transactions %>% summarise(across(everything(), ~ sum(is.na(.))))
regions_mapping %>% summarise(across(everything(), ~ sum(is.na(.))))
labels %>% summarise(across(everything(), ~ sum(is.na(.))))
channels_mapping %>% summarise(across(everything(), ~ sum(is.na(.))))
# --> customers : les colonnes "gender" et "region" semblent avoir des valeurs manquantes

# customers : Compte le nombre de lignes avec au moins une valeur manquante
n_rows_with_na <- customers %>%
  filter(!complete.cases(.)) %>%
  nrow()

print(n_rows_with_na)
# --> 60 rows avec des NA (38 dans genders et 22 dans region)

# customers : Affiche les lignes présentant une valeur manquante dans "gender" ou "region"
customers_with_na <- customers %>%
  filter(is.na(gender) | is.na(region))

print(customers_with_na, n=n_rows_with_na)

# Observe-t-on une différence de moyenne d'âge et de moyenne de tickets entre les classes sans NA et les classes avec NA ?
customers %>%
  group_by(is_missing_gender = is.na(gender)) %>%
  summarise(
    count = n(),
    mean_age = mean(age, na.rm = TRUE),
    mean_tickets = mean(support_tickets, na.rm = TRUE)
  )
# --> Différence très faible en valeur absolue 

customers %>%
  group_by(is_missing_region = is.na(region)) %>%
  summarise(
    count = n(),
    mean_age = mean(age, na.rm = TRUE),
    mean_tickets = mean(support_tickets, na.rm = TRUE)
  )
# --> Idem

# TEST STATISTIQUE : Tester la significativité des résultats vus précédemment
# t-test de "gender"
t.test(age ~ is.na(gender), data = customers)
# --> p-value = 0.772 : On ne rejette pas l'hypothèse nulle (H0) --> données MCAR

# t-test de "region"
t.test(age ~ is.na(region), data = customers)
# --> p-value = 0.4994 : On ne rejette pas l'hypothèse nulle (H0) --> données MCAR

# Autre test avec la library naniar 
# voir https://naniar.njtierney.com/reference/mcar_test.html

mcar_test(customers)
# --> confirmation des tests précédents


## DÉTECTION DES DOUBLONS
check_key_uniqueness <- function(df, key) {
  df %>%
    count(.data[[key]], name = "n") %>%
    summarise(
      key = key,
      n_rows = sum(n),
      n_distinct = n_distinct(.data[[key]]),
      n_duplicated_keys = sum(n > 1),
      n_missing_key = sum(is.na(.data[[key]]))
    )
}

keys_customers <- check_key_uniqueness(customers, "customer_id")
keys_transactions <- check_key_uniqueness(transactions, "customer_id")
keys_labels <- check_key_uniqueness(transactions, "customer_id")

keys_customers
keys_transactions
keys_labels
# --> customers : pas de doublons
# --> transactions et labels : doublons qui s'explique par plusieurs transactions par client

# Export des preuves
readr::write_csv(keys_transactions, here("data", "processed", "keys_transactions.csv"))


# Montants négatifs, âges improbables, NA critiques

# customers : âges improbables (ex: < 16 ou > 100)
customers %>%
  summarise(
    n_age_na = sum(is.na(age)),
    n_age_improbable = sum(!is.na(age) & (age < 16 | age > 100))
  )
# --> pas d'âge improbable

# transactions : montants négatifs / manquants
transactions %>%
  summarise(
    n_amount_na = sum(is.na(amount)),
    n_amount_negative = sum(!is.na(amount) & amount < 0)
  )
# --> 215 montants négatifs 

# Inspection des montants négatifs
print(transactions %>% filter(amount < 0), n = 20)
# --> Montant négatif : erreur ? remboursement ? avoir ? 



## Cohérence des référentiels

# canal non mappé
canal_non_mappe <- transactions %>%
  left_join(channels_mapping, by = "channel")

canal_non_mappe %>%
  summarise(n_channel_type_na = sum(is.na(channel_type)))
# --> OK

# région non mappé
region_non_mappe <- customers %>%
  left_join(regions_mapping, by = "region")

region_non_mappe %>%
  summarise(n_region_group_na = sum(is.na(region_group)))
# --> NOK, 22 NA qui sont très certainement les NA vus précédemment.

# Inspection
region_non_mappe %>%
  filter(is.na(region_group)) %>%
  select(customer_id, region, region_group) %>%
  head(10)
# --> NA confirmés


# transactions rattachées à un client absent du référentiel clients
transactions %>%
  summarise(n_customer_missing = sum(!customer_id %in% customers$customer_id))
# --> Pas de clients absents de la table customers


# “profil d’anomalies” (petit tableau)

anomaly_report <- tibble(
  item = c("amount NA", "amount negative", "age NA", "age improbable", "channel_type missing", "region_group missing", "customer missing in ref"),
  value = c(
    sum(is.na(transactions$amount)),
    sum(!is.na(transactions$amount) & transactions$amount < 0),
    sum(is.na(customers$age)),
    sum(!is.na(customers$age) & (customers$age < 16 | customers$age > 100)),
    sum(is.na(canal_non_mappe$channel_type)),
    sum(is.na(region_non_mappe$region_group)),
    sum(!transactions$customer_id %in% customers$customer_id)
  )
)
anomaly_report


# TODO 4: écrire un petit résumé QA (pour le rapport)

message(
  "
   LES PLUS :
   - Tous les fichiers ont été chargés correctement.
   - chiffres cohérents.
   - pas de transactions sans client inconnu.
   - âges réalistes.
   - Mapping des canaux est ok.
   
   LES MOINS :
   - 6,66% de données manquantes dans la table customers mais purement aléatoire (MCAR).
   - 215 montants négatifs détectés (possiblement retours/avoirs).
   - Mapping des régions incomplet mais expliqué par les valeurs manquantes.
   
   POUR LA SUITE :
   - Nous pourrions convertir 'marketing_opt_in' et 'is_active' en type LOGICAL.
   - Nous pourrions créer une colonne is_refund dans transactions pour traiter les montants négatifs séparément.
   - Nous pourrions remplacer les NA par 'Unknown' dans les colonnes gender et region pour stabiliser les jointures.
  ")