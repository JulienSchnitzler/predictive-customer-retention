# Shiny app — à compléter (minimum: 1 filtre, 2 KPI, 1 graphe, 1 table)
# L'app doit lire data/processed/dataset_clean.(csv|parquet)
library(shiny)
library(tidyverse)
library(here)

# Chargement (on suppose que le script est lancé depuis la racine du projet)
df <- read_csv(here("data", "processed", "base_scoree_complete.csv"))
ui <- fluidPage(
  theme = shinythemes::shinytheme("flatly"),
  titlePanel("Dashboard de Pilotage : Rétention Client"),
  sidebarLayout(
    sidebarPanel(
      sliderInput("threshold", "Seuil d'appétence minimum (%) :", min = 62, max = 69, value = 64, step=0.1)
    ),
    mainPanel(
      fluidRow(
        column(6, wellPanel(h4("Nombre de Cibles"), h2(textOutput("count")))),
        column(6, wellPanel(h4("Âge Moyen Cible"), h2(textOutput("age"))))
      ),
      plotOutput("plot"),
      hr(),
      h4("Détail des 10 premiers clients"),
      tableOutput("table")
    )
  )
)

server <- function(input, output) {
  filtered_data <- reactive({
    df %>% filter(score_appetence >= input$threshold)
  })
  
  output$count <- renderText({ nrow(filtered_data()) })
  output$age <- renderText({ paste(round(mean(filtered_data()$age, na.rm = TRUE), 1), "ans") })
  
  output$plot <- renderPlot({
    ggplot(filtered_data(), aes(x = age)) +
      geom_histogram(fill = "#2C3E50", color = "white", bins = 20) +
      theme_minimal() +
      labs(title = "Répartition par âge des clients ciblés", x = "Âge", y = "Effectif")
  })
  
  output$table <- renderTable({
    filtered_data() %>% 
      slice_sample(n = 10) %>%
      head(10) %>%
      select(customer_id, age, score_appetence, decision_metier)
  })
}

shinyApp(ui, server)