# Stratégie de rétention client - Projet Churn

Une solution bout en bout pour identifier et réengager les clients d'une base de données transactionnelle.
Ce projet vise à évaluer la capacité à mettre en œuvre une chaîne complète d’analyse décisionnelle avec R, depuis des données brutes jusqu’à une restitution exploitable par un décideur.

# Aperçu du projet

Le dataset consolidé regroupe 900 clients uniques et l'historique complet de leurs transactions (7200 lignes).

- Profils : Démographie, région, ancienneté.
- Transactions : RFM (Récence, Fréquence, Montant), Vélocité (évolution 3 mois vs 6 mois).
- Comportement : Omnicanalité, taux de remboursement (refund), pression du support client.


# Méthodologie et pipeline

Le projet suit le cycle de vie CRISP-DM découpé en scripts modulaires :

1. Ingestion & QA (`R/01_ingestion.R`)

    - Importation multi-sources (CSV, JSON).
    - Audit de qualité : Détection des données manquantes (MCAR) et des anomalies transactionnelles.

2. Feature Engineering (`R/02_preparation.R`)

    - Création de variables de vélocité financière et de score de vitalité.
    - Normalisation des indicateurs de récence.

3. Modélisation Tidymodels (`R/03_modelisation.R`)

    - Preprocessing : Transformation Yeo-Johnson, encodage dummy, suppression des corrélations (>0.75).
    - Benchmarks : Comparaison de GLMnet, Random Forest, XGBoost et SVM.
    - Model Card : Génération automatique de la documentation technique.

4. Synthèse Stratégique (`reports/rapport_decisionnel.Rmd`)

Ce rapport RMarkdown constitue le livrable final d'aide à la décision. Il automatise la traduction des métriques complexes en indicateurs métier actionnables :
    
    - Storytelling : Synthèse visuelle de la performance (AUC) et de la qualité des données (gestion des "Unknown").
    - Justification du seuil : Visualisation de la densité des scores et zoom sur la zone de probabilité (62-69%) pour justifier le seuil proactif de 64%.
    - Analyse de contribution : Identification graphique des leviers majeurs de rétention (Âge, Vélocité financière).
    - Impact business : Projection du ROI mensuel basée sur le volume de clients ciblés et le panier moyen.
    
# Modélisation et optimisation

Le modèle retenu (GLMnet) affiche un AUC de 0.582. Les scores de probabilité sont très resserrés entre 62% et 69%.
Plutôt qu'un seuil statistique classique (0.5), nous avons calibré un seuil proactif à 64% basé sur une fonction de coût asymétrique :

    Coût(Faux Négatif) = 5 × Coût(Faux Positif)

C'est-à-dire qu'il est 5 fois plus coûteux de rater un client actif que de relancer inutilement un client déjà fidèle.

# Installation

### Environnement R

```r
# packages nécessaires
packages <- c(
  "tidyverse", "tidymodels", "here", "janitor", "jsonlite", "lubridate", 
  "naniar", "xgboost", "kernlab", "ranger", "glmnet", "patchwork", 
  "scales", "kableExtra", "shiny", "shinythemes", "htmltools", "knitr",
  "rmarkdown", "DT"
)

# installe uniquement les packages manquants sur votre machine.
missing_pkgs <- setdiff(packages, rownames(installed.packages()))
if (length(missing_pkgs) > 0) install.packages(missing_pkgs)

# Lancement du pipeline complet, exécute l'ingestion, la préparation, la modélisation, 
source("R/run_all.R")
```

### Environnement Python

```bash
# Créer l'environnement virtuel
python -m venv .venv

# activer l'environnement
# Sur Linux/Mac :
source .venv/bin/activate
# Sur Windows :
.venv\Scripts\activate

# Installer les dépendances
pip install -r app/streamlit_app/requirements.txt

# Lancer l'app
streamlit run app/streamlit_app/app.py
```

# Structure du projet

```bash
predictive-customer-retention
├── data/
│   ├── raw/                # Données brutes (customers, transactions, etc.)
│   └── processed/          # Exports du pipeline (dataset_clean, scores, model_card)
├── R/
│   ├── 01_ingestion.R      # Nettoyage et QA (Qualité des données)
│   ├── 02_preparation.R    # Feature Engineering (RFM, Vélocité, Refund)
│   ├── 03_modelisation.R   # Tuning des modèles et calcul du seuil métier
│   ├── 04_restitution.R    # Génération du dashboard de performance (Patchwork)
│   └── run_all.R           # Orchestrateur
├── app/
│   └── streamlit_app/
│       └── app.py          # Dashboard d'interopérabilité (Streamlit)
│   └── shiny_app/          
│       └── app.R           # Interface de pilotage interactive (Shiny)
├── reports/
│   └── rapport_decisionnel.Rmd # Rapport stratégique final (HTML)
├── docs/
│   └── sujet_projet_churn.html # Consignes apprenants
├── README.md
└── predictive-customer-retention.Rproj
```

# Résultats et Décisions

Le modèle identifie que l'âge et la vélocité financière sont les leviers majeurs de l'activité. Malgré un signal modéré (AUC 0.58), la stratégie de seuil à 64% permet de cibler les 25% de clients les plus fragiles, générant un gain potentiel estimé à 1 125€ / mois pour une réactivation de seulement 10% de la cible.