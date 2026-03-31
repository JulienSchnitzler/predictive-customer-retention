# 04_restitution.R — KPI & viz décisionnelles (à compléter)
suppressPackageStartupMessages({
  library(tidyverse)
  library(here)
  library(patchwork)
  library(scales)
})

# -----------------------------------------------------------------------------
# Chargement des données 
message("Chargement des données de scoring...")

csv_path <- here("data", "processed", "base_scoree_complete.csv")

if (file.exists(csv_path)) {
  df_scored <- read_csv(csv_path, show_col_types = FALSE)
} else {
  stop("Le fichier base_scoree_complete.csv est introuvable. Lancez d'abord 03_modelisation.R.")
}

# Paramètre issu de l'étape précédente
best_threshold <- 0.64 # Seuil métier calculé (FN = 5 * FP)

# -----------------------------------------------------------------------------
# Création des graphiques orientés décision

# GRAPH A : Segmentation de la base (Volume d'action)
# Utilité : Visualiser l'effort de guerre. Combien de clients allons-nous solliciter ?
p1 <- ggplot(df_scored, aes(x = score_appetence)) +
  geom_histogram(aes(fill = decision_metier), bins = 30, alpha = 0.8, color = "white") +
  geom_vline(xintercept = best_threshold * 100, linetype = "dashed", color = "red", size = 1) +
  scale_fill_manual(values = c("no" = "grey70", "yes" = "#E74C3C")) +
  labs(
    title = "A. Segmentation de la base par score",
    subtitle = paste("Seuil de relance fixé à", best_threshold * 100, "%"),
    x = "Score d'appétence (0-100)", y = "Nombre de clients",
    fill = "Relance ?"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom")

# GRAPH B : Profilage de la cible (Qui sont-ils ?)
# Utilité : Valider que le ciblage est cohérent. Ici, on vérifie l'impact de l'âge.
p2 <- ggplot(df_scored, aes(x = age, y = score_appetence, color = decision_metier)) +
  geom_jitter(alpha = 0.4) +
  geom_smooth(method = "loess", color = "black", se = FALSE) +
  scale_color_manual(values = c("no" = "grey", "yes" = "#E74C3C")) +
  labs(
    title = "B. Profilage : Âge vs Score",
    subtitle = "Forte probabilité de réactivation chez les 70+",
    x = "Âge du client", y = "Score d'appétence (%)",
    color = "Cible"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom")

# GRAPH C : Analyse de la Vélocité (Pourquoi agissons-nous ?)
# Utilité : Montrer le signal métier. Les cibles ont une chute de dépense réelle.
p3 <- ggplot(df_scored, aes(x = decision_metier, y = money_velocity, fill = decision_metier)) +
  geom_boxplot(outlier.shape = NA, alpha = 0.7) +
  coord_cartesian(ylim = c(0, 2)) +
  scale_fill_manual(values = c("no" = "grey", "yes" = "#3498DB")) +
  labs(
    title = "C. Signal de décrochage",
    subtitle = "Vélocité financière des clients ciblés",
    x = "Client ciblé par la campagne", y = "Ratio de dépense (3m/6m)"
  ) +
  theme_minimal() +
  guides(fill = "none")

# GRAPH D : Courbe de Gain (Preuve de valeur / ROI)
# Utilité : Démontrer l'efficacité du modèle par rapport à un tirage au sort.
p4 <- df_scored %>%
  arrange(desc(score_appetence)) %>%
  mutate(
    percentile = row_number() / n(),
    gain_cumul = cumsum(if_else(is_active == "yes", 1, 0)) / sum(if_else(is_active == "yes", 1, 0))
  ) %>%
  ggplot(aes(x = percentile, y = gain_cumul)) +
  geom_line(color = "#27AE60", size = 1.2) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed") +
  scale_x_continuous(labels = label_percent()) +
  scale_y_continuous(labels = label_percent()) +
  labs(
    title = "D. Courbe de Gain (Lift)",
    subtitle = "Capacité du modèle à capturer les actifs",
    x = "% de la base contactée", y = "% des actifs identifiés"
  ) +
  theme_minimal()

# -----------------------------------------------------------------------------
# Assemblage du Dashboard

dashboard <- (p1 + p2) / (p3 + p4) +
  plot_annotation(
    title = "TABLEAU DE BORD DÉCISIONNEL - PROJET CHURN",
    subtitle = "Analyse des scores d'appétence pour la campagne de relance trimestrielle",
    caption = "Source : Modèle GLMnet optimisé (FN=5*FP) | Julien Schnitzler"
  )

# -----------------------------------------------------------------------------
# Export

# Sauvegarde du dashboard
output_path <- here("reports", "dashboard_restitution.png")
ggsave(output_path, dashboard, width = 12, height = 10, dpi = 300)

message("Dashboard décisionnel exporté avec succès dans : ", output_path)