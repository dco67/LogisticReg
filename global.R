# ============================================================
#  global.R — Regression logistique & courbe ROC (simLogistic)
#  Par Daniel Coulombe, Ph.D. / ISTEAH — dcstats.org
# ============================================================

library(shiny)
library(bslib)
library(shinyWidgets)
library(shinycssloaders)
library(DT)
library(ggplot2)
library(pROC)
library(caret)
library(dplyr)
library(purrr)
library(tibble)
library(kableExtra)

# ---- Simulation d'un jeu de donnees logistique ------------
#  Modele generateur : logit(p) = b0 + b1*x1 + b2*x2
simLogisticData <- function(n = 200, b0 = 0, b1 = 1, b2 = 1) {
  x1 <- rnorm(n)
  x2 <- rnorm(n)
  z <- b0 + b1 * x1 + b2 * x2
  pr <- 1 / (1 + exp(-z))
  actuals <- rbinom(n, 1, pr)
  data.frame(actuals = factor(actuals, levels = c(0, 1)), x1, x2)
}

# ---- Sensibilite / specificite sur une grille de seuils ---
SensSpec1 <- function(observed, probabilities,
                      threshold_seq = seq(0, 1, by = 0.01)) {
  df <- tibble(Observed = observed, Probabilities = probabilities)
  calc <- function(threshold) {
    predicted_labels <- ifelse(df$Probabilities >= threshold, 1, 0)
    cm <- table(df$Observed, predicted_labels)
    if (nrow(cm) == 2 && ncol(cm) == 2) {
      c(
        Threshold = threshold,
        Sensitivity = cm[2, 2] / sum(cm[2, ]),
        Specificity = cm[1, 1] / sum(cm[1, ])
      )
    } else {
      NULL
    }
  }
  map_df(threshold_seq, calc) %>%
    na.omit() %>%
    arrange(Threshold)
}

# ============================================================
#  Palette et rendu UNIFIE des matrices de confusion
#  (une seule fonction pour les 3 onglets : seuil 0.5,
#   seuil optimal, seuil ajuste)
# ============================================================
cm_correct <- "#d5efdf" # cases correctes (VN, VP) : vert doux
cm_error <- "#fadbd8" # cases d'erreur  (FP, FN) : rouge doux
cm_total <- "#ecf0f1" # marges (totaux)          : gris doux

#  pred, obs : vecteurs 0/1 (ou facteurs a 2 niveaux)
#  Orientation constante : Predit en LIGNES, Observe en COLONNES
confusion_kable <- function(pred, obs, seuil, show_metrics = FALSE) {
  pred <- factor(pred, levels = c(0, 1))
  obs <- factor(obs, levels = c(0, 1))
  tab <- table(pred, obs) # lignes = Predit, colonnes = Observe
  M <- addmargins(tab) # 3 x 3

  bg <- matrix(cm_total, 3, 3)
  bg[1, 1] <- cm_correct
  bg[2, 2] <- cm_correct # VN, VP
  bg[1, 2] <- cm_error
  bg[2, 1] <- cm_error # FN, FP

  fmt <- function(i, j) {
    n <- M[i, j]

    inner <- paste0("<b>", n, "</b>")

    cell_spec(
      inner,
      format = "html",
      escape = FALSE,
      background = bg[i, j],
      extra_css = "padding:8px 14px;"
    )
  }

  cells <- matrix("", 3, 3)
  for (i in 1:3) for (j in 1:3) cells[i, j] <- fmt(i, j)

  df <- data.frame(cells, check.names = FALSE, stringsAsFactors = FALSE)
  df <- cbind(c("Négatif", "Positif", "Total"), df)
  names(df) <- c("Prédit", "Négatif", "Positif", "Total")

  cap <- paste0(
    "Matrice de confusion &nbsp;[&nbsp;seuil = ",
    "<b style='color:#c0392b'>", round(seuil, 2), "</b>&nbsp;]"
  )

  k <- kbl(
    df,
    format = "html",
    escape = FALSE,
    align = "c",
    caption = cap
  ) %>%
    kable_styling(
      bootstrap_options = c("hover", "condensed"),
      full_width = FALSE,
      position = "center"
    ) %>%
    column_spec(1, bold = TRUE, background = cm_total) %>%
    row_spec(3, extra_css = "border-top:2px solid #b0b8c0;") %>%
    add_header_above(c(" " = 1, "Observé" = 2, " " = 1))

  if (show_metrics) {
    VN <- tab[1, 1]
    FP <- tab[2, 1]
    FN <- tab[1, 2]
    VP <- tab[2, 2]

    sens <- if ((VP + FN) > 0) VP / (VP + FN) else NA
    spec <- if ((VN + FP) > 0) VN / (VN + FP) else NA
    exa <- (VN + VP) / sum(tab)

    note <- paste0(
      "Sensibilité = ", round(sens, 3),
      "  \u00b7  Spécificité = ", round(spec, 3),
      "  \u00b7  Exactitude = ", round(exa, 3)
    )

    k <- k %>%
      kableExtra::footnote(
        general = note,
        general_title = "À ce seuil : ",
        footnote_as_chunk = TRUE
      )
  }

  HTML(k)
}
