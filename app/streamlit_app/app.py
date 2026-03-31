# Streamlit app — à compléter (minimum: lire l'export R + 1 KPI ou 1 graphe)
# But : montrer l'interop R -> Python (pas refaire tout le projet en Python).

import streamlit as st
import pandas as pd
import plotly.express as px
import os

# Configuration de la page
st.set_page_config(page_title="Projet Churn (streamlit)", layout="wide")

st.title("Interface interactive en python (Streamlit)")
st.info("Objectif : Utiliser les résultats du pipeline sous R pour une visualisation agile en python.")

# --- GESTION DU CHEMIN ---
# Si votre script est dans 'python/app.py', le chemin vers les données est '../data/processed/...'
# Si vous lancez streamlit depuis la racine du projet, le chemin est 'data/processed/...'
data_path = "../../data/processed/base_scoree_complete.csv"

# Test de secours si le premier chemin échoue (selon d'où est lancé le script)
if not os.path.exists(data_path):
    data_path = "../../data/processed/base_scoree_complete.csv"

if os.path.exists(data_path):
    # LECTURE DE L'EXPORT PRODUIT EN R
    df = pd.read_csv(data_path)

    # 1. KPI (Indicateurs clés)
    total_clients = len(df)
    # On compte ceux pour qui la décision métier est 'yes'
    active_pred = df[df['decision_metier'] == 'yes'].shape[0]
    
    col1, col2 = st.columns(2)
    col1.metric("Total Clients", total_clients)
    
    # 2. GRAPHIQUE Plotly (Interactif)
    st.subheader("Relation Âge / Score d'appétence")
    fig = px.scatter(df, x="age", y="score_appetence", 
                     color="decision_metier",
                     color_discrete_map={"yes": "#E74C3C", "no": "#BDC3C7"},
                     hover_data=['customer_id'],
                     title="Visualisation des segments de décision calculés en R")
    
    st.plotly_chart(fig, use_container_width=True)
    
    # 3. TABLEAU (Données brutes)
    st.subheader("Aperçu des scores individuels")
    st.dataframe(df[['customer_id', 'age', 'score_appetence', 'decision_metier']].head(15))
    
else:
    st.error(f"Fichier introuvable à l'adresse : {os.path.abspath(data_path)}")
    st.warning("Assurez-vous d'avoir exécuté le script R '03_modelisation.R' pour générer les fichiers CSV.")
