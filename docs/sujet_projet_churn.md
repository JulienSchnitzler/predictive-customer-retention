# UE6 — Projet (binôme) — Churn / Engagement client (is_active)

## 1) Contexte
Une entreprise B2C observe une baisse d’engagement. Le commanditaire veut :
- **comprendre** les facteurs associés à l’inactivité,
- obtenir un **score churn** (probabilité d’être inactif),
- définir un **seuil d’action** (relance / appel / incentive) en fonction d’un **coût FP/FN**.

## 2) Cible
- `is_active` ∈ {`yes`, `no`} (1 ligne = 1 client)

## 3) Données (multi-sources)
Starter pack fourni (à remplacer possible par vos données) :
- `customers.csv` : profils (âge, genre, région, `signup_date`, …)
- `transactions.csv` : achats (date, montant, canal), incl. remboursements (montants négatifs)
- `labels.csv` : `is_active` + agrégats de base (optionnel)
- `regions_mapping.csv` : region → region_group
- `channels_mapping.json` : channel → channel_type

## 4) Travail attendu (pipeline)
### A. Ingestion & QA (R)
- Imports multi-sources
- Contrôles : types, NA, doublons, clés, valeurs aberrantes, cohérence
- Synthèse QA (5–10 lignes) dans le rapport

### B. Préparation & features (R)
Construire `dataset_clean` **niveau client** :
- `tenure_days` (jours depuis inscription)
- RFM (ex. `tx_n`, `tx_amount_sum`, `tx_amount_mean`, `recency_days_tx`)
- remboursements (`tx_refund_n`, `tx_refund_amount_sum`)
- canaux (`n_channels`, `share_online` si possible)

Export : `data/processed/dataset_clean.parquet` (ou `.csv`).

### C. Modélisation (tidymodels)
- Split train/test + CV stratifiée
- Recipe **sans fuite** (dates brutes traitées/retirées, `step_novel`, `step_unknown`, `step_dummy`)
- ≥ 2 modèles : **glmnet** + **random forest (ranger)**
- Métriques : `roc_auc` + `pr_auc` (+ `accuracy` en complément)
- Choix du modèle final + justification (performance + interprétabilité + stabilité)

### D. Scoring & seuil décisionnel
- Score (proba) pour chaque client
- Seuil basé sur scénario coût : ex. **FN = 5× FP**
- Tableau des actions : Top-N clients à relancer (avec score)

### E. Restitution
- Rapport HTML reproductible (RMarkdown/Quarto)
- Dashboard **Shiny** (R) : filtres + KPI + 1 graphe + 1 table
- Dashboard **Streamlit** (Python) : consomme les exports R (parquet/csv)

## 5) Livrables (preuves de compétences)
1. `reports/rapport_decisionnel.html` + source `.Rmd`
2. `data/processed/dataset_clean.parquet` (ou csv)
3. `data/processed/model_card.md` (données, prétraitements, modèles, métriques, seuil, limites)
4. `app/shiny_app/` opérationnelle
5. `app/streamlit_app/` opérationnelle
6. `README.md` (reproduction + commandes)

## 6) Grille d’évaluation (indicative)
- Reproductibilité & structure : 25%
- Qualité data & features : 20%
- Pipeline ML (sans fuite) + comparaison : 25%
- Seuil décisionnel & reco : 15%
- Restitution (rapport + dashboard) : 15%
