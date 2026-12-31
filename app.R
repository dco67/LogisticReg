source("global.R")
# https://www2.ccrb.cuhk.edu.hk/stat/confidence%20interval/Diagnostic%20Statistic.htm
# https://real-statistics.com/descriptive-statistics/roc-curve-classification-table/auc-confidence-interval/#:~:text=For%20large%20samples%2C%20AUC%20%28area%20under%20the%20curve,as%20described%20in%20Confidence%20Interval%20for%20Sampling%20Distributions
# caret::confusionMatrix(tbl)
# https://stats.stackexchange.com/questions/105501/understanding-roc-curve/105577#105577
# https://www.r-bloggers.com/2016/11/calculating-auc-the-area-under-a-roc-curve/
# https://www.statology.org/roc-curve-ggplot2/

ui <- fluidPage(
  theme = bslib::bs_theme(version = 5, bootswatch = "flatly", primary = "#2980b9"),
  # Lien vers le manuel
  div(class = "titre-et-manuel",
    tags$head(tags$style(HTML("
  a.lien-manuel { display: inline-block; padding: 8px 20px !important; border: 2px solid #0d6efd !important; border-radius: 8px !important;
    background: #fff !important; color: #0a58ca !important; font-size: 19px; font-weight: 600; line-height: 1.4; white-space: nowrap; text-decoration: none; }
  a.lien-manuel:hover, a.lien-manuel:focus { background: #0d6efd !important; color: #fff !important; }
  @media (max-width: 600px) { a.lien-manuel { padding: 6px 9px !important; font-size: 16px; } }
  .titre-et-manuel { display: flex; align-items: center; justify-content: space-between; gap: 20px; }
  .titre-et-manuel a.lien-manuel { margin-left: auto; }
  @media (max-width: 600px) { .titre-et-manuel { flex-wrap: wrap; row-gap: 0; } }
"))),
    titlePanel("Régression logistique et Courbe ROC"),
    tags$a("📖 Manuel", class = "lien-manuel", target = "_blank", rel = "noopener",
      title = "Ouvrir le manuel : Régression logistique",
      href = "https://dcstats.org/LogisticReg/")),
  tags$head(
    tags$style(
      HTML("
      .well {
        border-radius: 10px;
        border: none;
        box-shadow: 0 1px 4px rgba(0,0,0,.08);
      }

      h4 {
        font-weight: 600;
        margin-top: 1rem;
      }

      .nav-tabs .nav-link.active {
        border-top: 3px solid var(--bs-primary);
      }

      .btn, .bttn {
        border-radius: 8px;
      }

      .shiny-input-container {
        margin-bottom: 8px;
      }

      .compact-radio .shiny-input-container {
        margin-bottom: 0 !important;
      }

      .dataTables_wrapper {
        font-size: .92rem;
      }

      .equation-card .MathJax_Display {
        text-align: left !important;
        margin: 0.8em 0 !important;
      }

      table caption {
        caption-side: top;
        font-weight: 600;
        color: #34495e;
      }
    ")
    ),
    tags$script(
      HTML("
    function updateSidebar(tabValue) {

      var fullWidthTabs = [
        'introduction',
        'roc_data',
        'roc_curve',
        'roc_confusion',
        'roc_definitions'
      ];

      var isFullWidth = fullWidthTabs.includes(tabValue);

      if (isFullWidth) {
        $('#sim_sidebar').hide();

        $('#main_content')
          .removeClass('col-sm-9')
          .addClass('col-sm-12');

      } else {
        $('#sim_sidebar').show();

        $('#main_content')
          .removeClass('col-sm-12')
          .addClass('col-sm-9');
      }
    }


    $(document).on('shiny:inputchanged', function(event) {

      if (event.name !== 'main_tabs') return;

      updateSidebar(event.value);
    });


    $(document).on('shiny:connected', function() {

      setTimeout(function() {

        var currentTab = Shiny.shinyapp.$inputValues['main_tabs'];

        if (currentTab) {
          updateSidebar(currentTab);
        } else {
          updateSidebar('introduction');
        }

      }, 100);
    });
  ")
    )
  ),
  tags$div(
    HTML(
      "<script type='text/x-mathjax-config'>
       MathJax.Hub.Config({
         tex2jax: {
           inlineMath: [['$','$'], ['\\\\(','\\\\)']]
         }
       });
     </script>"
    )
  ),
  withMathJax(),
  sidebarLayout(
    sidebarPanel(
      id = "sim_sidebar",
      width = 3,
      sliderInput("n",
        "Nombre d'observations:",
        min = 50,
        max = 5000,
        value = 200,
        step = 50
      ),
      sliderInput("b0",
        withMathJax("$$\\beta_0:$$"),
        min = -10,
        max = 10,
        value = 0,
        step = 0.1
      ),
      sliderInput("b1",
        withMathJax("$$\\beta_1:$$"),
        min = -5,
        max = 5,
        value = 0.5,
        step = 0.1
      ),
      sliderInput("b2",
        withMathJax("$$\\beta_2:$$"),
        min = -5,
        max = 5,
        value = 0.5,
        step = 0.1
      ),
      actionBttn("generate",
        "Générer",
        style = "stretch",
        color = "danger",
        icon = icon("sliders")
      )
    ),
    mainPanel(
      id = "main_content",
      width = 9,
      tabsetPanel(
        id = "main_tabs",
        tabPanel(
          "Introduction",
          value = "introduction",
          uiOutput("intro")
        ),
        tabPanel(
          "Données",
          br(),
          fluidRow(
            column(
              width = 4,
              dataTableOutput("dataset"),
              br(),
              div(
                style = "text-align: center;",
                downloadBttn(
                  label = "Sauvegarder les données",
                  outputId = "downloadData",
                  style = "stretch",
                  color = "success",
                  icon = shiny::icon("download")
                )
              )
            ),
            column(
              width = 8,
              plotOutput(
                "grf1",
                height = "520px"
              )
            )
          )
        ),
        navbarMenu(
          "Analyse",
          tabPanel(
            "Analyse",
            br(),

            # ----------------------------------------------------------
            # 1. Estimation des paramètres
            # ----------------------------------------------------------
            h4("Estimation des paramètres"),
            uiOutput("coef_table"),
            br(),

            # ----------------------------------------------------------
            # 2. Modèle estimé + courbe logistique
            # ----------------------------------------------------------
            h4("Modèle estimé et transformation logistique"),
            fluidRow(
              column(
                width = 5,
                card(
                  class = "equation-card",
                  card_header("Équation du modèle"),
                  uiOutput("eqn2")
                )
              ),
              column(
                width = 7,
                card(
                  card_header("Courbe logistique ajustée"),
                  helpText(
                    withMathJax(
                      "La courbe en S transforme le prédicteur linéaire ",
                      "$\\eta = \\beta_0 + \\beta_1 x_1 + \\beta_2 x_2$",
                      " en une probabilité ",
                      "$P(Y = 1)$",
                      ". Chaque combinaison de ",
                      "$x_1$",
                      " et ",
                      "$x_2$",
                      " correspond ainsi à une seule valeur de ",
                      "$\\eta$",
                      " et peut être représentée sur cette courbe. Les points rouges montrent ",
                      "les réponses observées [0 ou 1], légèrement dispersées en hauteur ",
                      "pour faciliter leur lecture."
                    )
                  ),
                  plotOutput(
                    "logisticCurve",
                    height = "350px"
                  ) |>
                    shinycssloaders::withSpinner(
                      type = 1,
                      color.background = "white"
                    )
                )
              )
            ),
            br()
          ),
          tabPanel(
            "Prédictions",
            dataTableOutput("REStable"),
            p(),
            downloadBttn(
              label = "Sauvegarder les prédictions",
              outputId = "downloadData2",
              style = "stretch",
              color = "success",
              icon = shiny::icon("download")
            ),
            align = "center",
            style = "margin-bottom: 10px;",
            style = "margin-top: -10px;"
          )
        ),
        navbarMenu(
          "ROC",
          tabPanel(
            "Données ROC",
            value = "roc_data",
            br(),
            fluidRow(
              column(
                width = 6,
                offset = 3,
                dataTableOutput("ROCtable"),
                br(),
                div(
                  style = "text-align: center;",
                  downloadBttn(
                    label = "Sauvegarder les données ROC",
                    outputId = "downloadData3",
                    style = "stretch",
                    color = "success",
                    icon = shiny::icon("download")
                  )
                )
              )
            )
          ),
          tabPanel(
            "Courbe ROC",
            value = "roc_curve",
            br(),
            fluidRow(
              # ---------------------------------------------------------
              # Gauche : graphique + contrôles
              # ---------------------------------------------------------
              column(
                width = 8,
                plotOutput(
                  "rocCurve",
                  height = "430px"
                ) |>
                  shinycssloaders::withSpinner(
                    type = 1,
                    color.background = "white"
                  ),
                div(
                  class = "compact-radio",
                  div(
                    style = "
            display: flex;
            align-items: center;
            gap: 8px;
            height: 30px;
          ",
                    strong("Type de graphique :"),
                    div(
                      style = "margin: 0;",
                      radioButtons(
                        "plottype",
                        label = NULL,
                        choices = c(
                          "ROC",
                          "Double Axe"
                        ),
                        selected = "ROC",
                        inline = TRUE
                      )
                    )
                  ),
                  conditionalPanel(
                    condition = "input.plottype == 'ROC'",
                    div(
                      style = "
              display: flex;
              align-items: center;
              gap: 8px;
              height: 30px;
            ",
                      strong("Critère de sélection :"),
                      div(
                        style = "margin: 0;",
                        radioButtons(
                          "threshold",
                          label = NULL,
                          choices = c(
                            "Youden" = "youden",
                            "Coin supérieur gauche" = "closest.topleft"
                          ),
                          selected = "youden",
                          inline = TRUE
                        )
                      )
                    ),
                    div(
                      style = "
              display: flex;
              align-items: center;
              gap: 8px;
              height: 30px;
            ",
                      strong("Intervalle de confiance :"),
                      div(
                        style = "margin: 0;",
                        radioButtons(
                          "ci",
                          label = NULL,
                          choices = c(
                            "Aucun",
                            "Bande",
                            "Barres",
                            "B/B"
                          ),
                          selected = "Aucun",
                          inline = TRUE
                        )
                      )
                    )
                  )
                )
              ),

              # ---------------------------------------------------------
              # Droite : résultats numériques
              # ---------------------------------------------------------
              column(
                width = 4,
                card(
                  card_header("Résultats ROC"),
                  uiOutput("roc_results")
                )
              )
            )
          ),
          tabPanel(
            "Matrice de confusion",
            value = "roc_confusion",
            br(),
            fluidRow(
              column(
                width = 6,
                card(
                  card_header("Effet du seuil sur les classifications"),
                  uiOutput("confusionMatrix"),
                  sliderInput(
                    "modSeuil",
                    "Déplacement du seuil choisi (\u0394 seuil)",
                    min = -1,
                    max = 1,
                    value = 0,
                    step = 0.01
                  ),
                  uiOutput("adjTable")
                )
              ),
              column(
                width = 6,
                card(
                  card_header("Conséquences du changement de seuil"),
                  uiOutput("threshold_compare")
                )
              )
            )
          ),
          tabPanel(
            "Définitions",
            value = "roc_definitions",
            uiOutput("define")
          )
        )
      )
    )
  )
)

server <- function(input, output) {
  # Reactive expression for generating data
  # Model : y' = b0 + b1 X1 + b2 X2
  genData <- eventReactive(input$generate, {
    n <- input$n
    simLogisticData(n, input$b0, input$b1, input$b2)
  })

  model <- reactive({
    glm(actuals ~ x1 + x2, data = genData(), family = binomial)
  })

  roc_data <- reactive({
    data <- genData()

    actuals <- data$actuals

    predProb <- predict(
      model(),
      newdata = data,
      type = "response"
    )

    predicted_logit <- predict(
      model(),
      newdata = data,
      type = "link"
    )

    data.frame(
      actuals,
      predicted_logit,
      predProb
    )
  })

  ROC_obj <- reactive({
    # ROC analysis
    roc(genData()$actuals, predict(model(), newdata = genData(), type = "response"))
  })

  ROC_coords <- reactive({
    coords(ROC_obj(),
      "best",
      ret = "all",
      transpose = FALSE,
      best.method = input$threshold
    )
  })

  threshold_df <- reactive({
    dat <- data.frame(model()$data[, 1], model()$fitted.values)
    colnames(dat) <- c("observed", "probabilities")
    SensSpec1(dat[, 1], dat[, 2])
  })

  output$rocCurve <- renderPlot({
    if (input$plottype == "ROC") {
      plot.roc(
        ROC_obj(),
        main = "Courbe ROC",
        col = par("col"),
        lty = par("lty"),
        lwd = 2,
        type = "l",
        asp = .5,
        mar = c(4, 4, 2, 2) + .1,
        mgp = c(2.5, 1, 0),
        legacy.axes = TRUE,
        grid = TRUE,
        grid.lty = 3,
        grid.lwd = 1,
        grid.col = "#DDDDDD",
        identity = TRUE,
        identity.col = "cadetblue",
        identity.lty = 2,
        identity.lwd = 2,
        print.thres = TRUE,
        print.thres.pch = 20,
        print.thres.cex = 2,
        print.thres.adj = c(-.05, 1.25),
        print.thres.col = "red",
        print.thres.pattern =
          ifelse(
            ROC_obj()$percent,
            "%.1f (%.1f%%, %.1f%%)",
            "%.3f (%.3f, %.3f)"
          ),
        print.thres.pattern.cex = 1.2,
        print.thres.best.method = input$threshold,
        print.thres.best.weights = c(1, 0.5),
        print.auc = TRUE,
        print.auc.pattern = NULL,
        print.auc.x = ifelse(ROC_obj()$percent, 50, .5),
        print.auc.y = ifelse(ROC_obj()$percent, 50, .5),
        print.auc.adj = c(0.1, 10),
        print.auc.col = "darkgreen",
        print.auc.cex = par("cex"),
        auc.polygon = TRUE,
        auc.polygon.col = "gainsboro",
        auc.polygon.lty = par("lty"),
        auc.polygon.density = NULL,
        auc.polygon.angle = 45,
        auc.polygon.border = NULL,
        max.auc.polygon = TRUE,
        max.auc.polygon.col = "#EEEEEE",
        max.auc.polygon.lty = par("lty"),
        max.auc.polygon.density = NULL,
        max.auc.polygon.angle = 45,
        max.auc.polygon.border = NULL
      )

      sens.ci <- ci.se(ROC_obj())

      if (input$ci == "Bande") {
        plot(
          sens.ci,
          type = "shape",
          col = rgb(
            red = .5,
            green = .2,
            blue = .4,
            alpha = 0.1
          )
        )
      }

      if (input$ci == "Barres") {
        plot(sens.ci, type = "bars")
      }

      if (input$ci == "B/B") {
        plot(
          sens.ci,
          type = "shape",
          col = rgb(
            red = .5,
            green = .2,
            blue = .4,
            alpha = 0.1
          )
        )
        plot(sens.ci, type = "bars")
      }
    } else {
      threshld <- na.omit(threshold_df())
      colnames(threshld) <- c(
        "Threshold",
        "Sensitivity",
        "Specificity"
      )

      # Le seuil affiché ici est exactement celui choisi
      # par le critère sélectionné dans l'onglet ROC.
      seuil_opt <- as.numeric(ROC_coords()$threshold)
      sens_opt <- as.numeric(ROC_coords()$sensitivity)
      spec_opt <- as.numeric(ROC_coords()$specificity)

      ggplot(threshld, aes(x = Threshold)) +
        geom_line(
          aes(y = Sensitivity, color = "Sensibilité"),
          linewidth = 1
        ) +
        geom_line(
          aes(y = Specificity, color = "Spécificité"),
          linewidth = 1
        ) +
        scale_color_manual(
          values = c(
            "Sensibilité" = "red",
            "Spécificité" = "blue"
          ),
          name = NULL
        ) +
        geom_vline(
          xintercept = seuil_opt,
          color = "darkgreen",
          linewidth = 0.8,
          linetype = 2
        ) +
        annotate(
          "point",
          x = seuil_opt,
          y = sens_opt,
          color = "red",
          size = 3
        ) +
        annotate(
          "point",
          x = seuil_opt,
          y = spec_opt,
          color = "blue",
          size = 3
        ) +
        annotate(
          "text",
          x = seuil_opt,
          y = 0.05,
          label = paste0(
            "Seuil choisi = ",
            round(seuil_opt, 2)
          ),
          color = "darkgreen",
          hjust = ifelse(seuil_opt < 0.5, 0, 1),
          vjust = -0.5,
          size = 4.5
        ) +
        labs(
          x = "Seuil",
          y = "Sensibilité / Spécificité"
        ) +
        theme_gray() +
        theme(
          legend.position = "top",
          legend.title = element_blank()
        )
    }
  })

  output$roc_results <- renderUI({
    roc_obj <- ROC_obj()
    coord <- ROC_coords()

    seuil <- as.numeric(coord$threshold)
    sens <- as.numeric(coord$sensitivity)
    spec <- as.numeric(coord$specificity)
    auc_v <- as.numeric(pROC::auc(roc_obj))

    # IC 95 % de l'AUC
    ci_auc <- as.numeric(
      pROC::ci.auc(roc_obj)
    )

    # IC 95 % de la sensibilité au niveau de spécificité
    # correspondant au seuil choisi
    ci_sens <- as.numeric(
      pROC::ci.se(
        roc_obj,
        specificities = spec
      )
    )

    # IC 95 % de la spécificité au niveau de sensibilité
    # correspondant au seuil choisi
    ci_spec <- as.numeric(
      pROC::ci.sp(
        roc_obj,
        sensitivities = sens
      )
    )

    critere <- if (
      identical(input$threshold, "youden")
    ) {
      "J de Youden"
    } else {
      "Distance au coin supérieur gauche"
    }

    fmt_ic <- function(x) {
      paste0(
        "[",
        sprintf("%.3f", x[1]),
        " ; ",
        sprintf("%.3f", x[length(x)]),
        "]"
      )
    }

    tbl <- data.frame(
      Indice = c(
        "AUC",
        "Seuil choisi",
        "Sensibilité",
        "Spécificité"
      ),
      Estimation = c(
        sprintf("%.3f", auc_v),
        sprintf("%.3f", seuil),
        sprintf("%.3f", sens),
        sprintf("%.3f", spec)
      ),
      `IC 95 %` = c(
        fmt_ic(ci_auc),
        "—",
        fmt_ic(ci_sens),
        fmt_ic(ci_spec)
      ),
      check.names = FALSE
    )

    tagList(
      div(
        style = "margin-bottom:10px;",
        strong("Critère de sélection du seuil : "),
        critere
      ),
      kbl(
        tbl,
        format = "html",
        escape = FALSE,
        align = c("l", "c", "c"),
        caption = "Performance discriminante du modèle"
      ) %>%
        kable_styling(
          bootstrap_options = c(
            "striped",
            "hover",
            "condensed"
          ),
          full_width = FALSE,
          position = "center"
        ) %>%
        column_spec(1, bold = TRUE) %>%
        HTML()
    )
  })

  output$coef_table <- renderUI({
    mod <- model()
    sm <- summary(mod)

    coefs <- sm$coefficients

    est <- coefs[, "Estimate"]
    se <- coefs[, "Std. Error"]
    z <- coefs[, "z value"]
    p <- coefs[, "Pr(>|z|)"]

    # Rapport de cotes
    odds_ratio <- exp(est)

    # IC de Wald
    ci_low <- est - 1.96 * se
    ci_high <- est + 1.96 * se

    param <- c(
      "\u03b2\u2080 — Constante",
      "\u03b2\u2081 — x1",
      "\u03b2\u2082 — x2"
    )

    fmt_p <- function(x) {
      ifelse(
        x < .001,
        "< 0.001",
        sprintf("%.3f", x)
      )
    }

    tbl <- data.frame(
      Paramètre = param,
      Estimation = sprintf("%.3f", est),
      `Rapport de cotes (OR)` = sprintf("%.3f", odds_ratio),
      `Erreur-type` = sprintf("%.3f", se),
      `IC 95 %` = paste0(
        "[",
        sprintf("%.3f", ci_low),
        " ; ",
        sprintf("%.3f", ci_high),
        "]"
      ),
      z = sprintf("%.2f", z),
      p = fmt_p(p),
      check.names = FALSE
    )

    tab <- kbl(
      tbl,
      format = "html",
      escape = FALSE,
      align = c("l", "c", "c", "c", "c", "c", "c"),
      caption = "Estimation des paramètres du modèle"
    ) %>%
      kable_styling(
        bootstrap_options = c(
          "striped",
          "hover",
          "condensed"
        ),
        full_width = FALSE,
        position = "center"
      ) %>%
      column_spec(1, bold = TRUE)

    tagList(
      HTML(tab),
      div(
        style = "
        max-width: 900px;
        margin: 8px auto 0 auto;
        font-size: .92rem;
        color: #555;
      ",
        withMathJax(
          "Pour les prédicteurs, le rapport de cotes (odds ratio, OR) est obtenu par ",
          "$OR = e^b$",
          ". Une valeur supérieure à 1 indique une augmentation des cotes de ",
          "$Y = 1$",
          " lorsque le prédicteur augmente d'une unité; une valeur inférieure à 1 indique une diminution. ",
          "Pour la constante, ",
          "$e^{b_0}$",
          " représente les cotes lorsque ",
          "$x_1 = x_2 = 0$",
          "."
        )
      )
    )
  })


  output$confusionMatrix <- renderUI({
    seuil <- ROC_coords()$threshold
    confusion_kable(
      pred  = ifelse(roc_data()$predProb >= seuil, 1, 0),
      obs   = roc_data()$actuals,
      seuil = seuil
    )
  })

  output$threshold_compare <- renderUI({
    obs <- factor(
      roc_data()$actuals,
      levels = c(0, 1)
    )

    seuil_opt <- as.numeric(ROC_coords()$threshold)

    seuil_adj <- seuil_opt + input$modSeuil
    seuil_adj <- max(0, min(1, seuil_adj))


    calc_metrics <- function(seuil) {
      pred <- factor(
        ifelse(roc_data()$predProb >= seuil, 1, 0),
        levels = c(0, 1)
      )

      tab <- table(pred, obs)

      VN <- tab[1, 1]
      FN <- tab[1, 2]
      FP <- tab[2, 1]
      VP <- tab[2, 2]

      sens <- if ((VP + FN) > 0) {
        VP / (VP + FN)
      } else {
        NA_real_
      }

      spec <- if ((VN + FP) > 0) {
        VN / (VN + FP)
      } else {
        NA_real_
      }

      exact <- (VP + VN) / sum(tab)

      vpp <- if ((VP + FP) > 0) {
        VP / (VP + FP)
      } else {
        NA_real_
      }

      vpn <- if ((VN + FN) > 0) {
        VN / (VN + FN)
      } else {
        NA_real_
      }

      list(
        seuil = seuil,
        sens = sens,
        spec = spec,
        exact = exact,
        vpp = vpp,
        vpn = vpn,
        FP = FP,
        FN = FN
      )
    }


    opt <- calc_metrics(seuil_opt)
    adj <- calc_metrics(seuil_adj)


    fmt <- function(x) {
      ifelse(
        is.na(x),
        "—",
        sprintf("%.3f", x)
      )
    }


    tbl <- data.frame(
      Indice = c(
        "Seuil",
        "Sensibilité",
        "Spécificité",
        "Exactitude",
        "Précision (VPP)",
        "Valeur prédictive négative (VPN)",
        "Faux positifs (FP)",
        "Faux négatifs (FN)"
      ),
      `Seuil choisi` = c(
        sprintf("%.3f", opt$seuil),
        fmt(opt$sens),
        fmt(opt$spec),
        fmt(opt$exact),
        fmt(opt$vpp),
        fmt(opt$vpn),
        as.character(opt$FP),
        as.character(opt$FN)
      ),
      `Seuil ajusté` = c(
        sprintf("%.3f", adj$seuil),
        fmt(adj$sens),
        fmt(adj$spec),
        fmt(adj$exact),
        fmt(adj$vpp),
        fmt(adj$vpn),
        as.character(adj$FP),
        as.character(adj$FN)
      ),
      check.names = FALSE
    )


    kbl(
      tbl,
      format = "html",
      escape = FALSE,
      align = c("l", "c", "c"),
      caption = "Effet du déplacement du seuil"
    ) %>%
      kable_styling(
        bootstrap_options = c(
          "striped",
          "hover",
          "condensed"
        ),
        full_width = FALSE,
        position = "center"
      ) %>%
      column_spec(1, bold = TRUE) %>%
      HTML()
  })


  output$dataset <- renderDataTable({
    obsData <- data.frame(
      Réponse = genData()[, 1],
      x1 = round(genData()[, 2], 3),
      x2 = round(genData()[, 3], 3)
    )

    datatable(
      obsData,
      rownames = FALSE,
      caption = htmltools::tags$caption(
        style = "caption-side: bottom; text-align: left;",
        htmltools::em(
          paste0(
            "Observations effectuées auprès de ",
            input$n,
            " sujets. La réponse (Y) est binaire; x1 et x2 sont quantitatives."
          )
        )
      ),
      class = "cell-border stripe",
      options = list(
        dom = "tip", # table + information + pagination
        pageLength = 10,
        paging = TRUE,
        searching = FALSE,
        lengthChange = FALSE,
        autoWidth = FALSE,
        columnDefs = list(
          list(width = "28%", targets = 0),
          list(width = "36%", targets = 1),
          list(width = "36%", targets = 2)
        )
      )
    )
  })

  output$eqn2 <- renderUI({
    req(genData())

    reg <- model()

    b0 <- round(reg$coefficients[1], 3)
    b1 <- round(reg$coefficients[2], 3)
    b2 <- round(reg$coefficients[3], 3)

    signe1 <- if (b1 >= 0) " + " else " - "
    signe2 <- if (b2 >= 0) " + " else " - "

    equation_logit <- paste0(
      "\\log\\left[\\frac{p(Y=1)}{1-p(Y=1)}\\right] = ",
      b0,
      signe1, abs(b1), "x_1",
      signe2, abs(b2), "x_2"
    )

    equation_prob <- paste0(
      "p(Y=1) = ",
      "\\frac{1}{1 + e^{-(",
      b0,
      signe1, abs(b1), "x_1",
      signe2, abs(b2), "x_2",
      ")}}"
    )

    tagList(
      div(
        style = "
        font-size: 1.05em;
        margin: 12px 8px 18px 8px;
        text-align: left;
      ",
        withMathJax(
          paste0("$$", equation_logit, "$$")
        )
      ),
      div(
        style = "
        font-size: 1.05em;
        margin: 12px 8px;
        text-align: left;
      ",
        withMathJax(
          paste0("$$", equation_prob, "$$")
        )
      )
    )
  })

  output$downloadData <- downloadHandler(
    filename = function() {
      paste("BinaryData", ".csv", sep = "")
    },
    content = function(file) {
      write.csv(genData(), file, row.names = FALSE)
    }
  )

  output$downloadData2 <- downloadHandler(
    filename = function() {
      paste("PredictionData", ".csv", sep = "")
    },
    content = function(file) {
      preds <- data.frame(
        Reponse     = model()$data[, 1],
        x1          = round(model()$data[, 2], 3),
        x2          = round(model()$data[, 3], 3),
        Logit       = round(roc_data()$predicted_logit, 3),
        Residus     = round(model()$residuals, 3),
        Probabilite = round(roc_data()$predProb, 3)
      )
      write.csv(preds, file, row.names = FALSE)
    }
  )

  output$downloadData3 <- downloadHandler(
    filename = function() {
      paste("ROC_data", ".csv", sep = "")
    },
    content = function(file) {
      roc_tbl <- threshold_df()
      colnames(roc_tbl) <- c("Seuil", "Sensibilite", "Specificite")
      write.csv(round(roc_tbl, 3), file, row.names = FALSE)
    }
  )

  output$intro <- renderUI({
    tagList(
      h3("Simulation d'une régression logistique"),
      p(
        "Cette application permet d'examiner, à partir de données simulées, ",
        "les principales étapes d'une régression logistique : génération d'un ",
        "échantillon, estimation du modèle, calcul des probabilités, classification ",
        "des observations et évaluation du pouvoir discriminant à l'aide de la ",
        "courbe ROC."
      ),
      p(
        "Le modèle générateur comporte deux prédicteurs quantitatifs, ",
        withMathJax("$x_1$"),
        " et ",
        withMathJax("$x_2$"),
        ", et une réponse binaire ",
        withMathJax("$Y$"),
        ". La probabilité que ",
        withMathJax("$Y = 1$"),
        " est déterminée par le modèle :"
      ),
      withMathJax(
        div(
          style = "
          text-align: center;
          font-size: 1.15em;
          margin: 15px 0;
        ",
          "$$\\log\\left(\\frac{p}{1-p}\\right)
        = \\beta_0 + \\beta_1x_1 + \\beta_2x_2$$"
        )
      ),
      p(
        "La transformation logistique permet ensuite de convertir le prédicteur ",
        "linéaire en une probabilité comprise entre 0 et 1 :"
      ),
      withMathJax(
        div(
          style = "
          text-align: center;
          font-size: 1.15em;
          margin: 15px 0;
        ",
          "$$p(Y=1)
        = \\frac{1}
        {1 + e^{-(\\beta_0 + \\beta_1x_1 + \\beta_2x_2)}}$$"
        )
      ),
      hr(),
      h4("Parcours dans l'application"),
      p(
        strong("1. Données — "),
        "Choisissez la taille de l'échantillon et les paramètres ",
        withMathJax("$\\beta_0$"),
        ", ",
        withMathJax("$\\beta_1$"),
        " et ",
        withMathJax("$\\beta_2$"),
        ", puis générez un échantillon. Le tableau et les graphiques permettent ",
        "d'examiner les données obtenues."
      ),
      p(
        strong("2. Analyse — "),
        "Estimez les coefficients du modèle et examinez leurs erreurs-types, ",
        "leurs intervalles de confiance et leurs rapports de cotes ",
        "(odds ratios, OR). L'équation du modèle estimé et la courbe logistique ",
        "montrent ensuite comment le prédicteur linéaire est transformé en une ",
        "probabilité de ",
        withMathJax("$Y = 1$"),
        "."
      ),
      p(
        strong("3. Prédictions — "),
        "Examinez, pour chaque observation, le prédicteur linéaire, la probabilité ",
        "estimée de ",
        withMathJax("$Y = 1$"),
        " et les résidus. Cette étape permet de passer des paramètres du modèle ",
        "aux résultats obtenus pour les observations individuelles."
      ),
      p(
        strong("4. ROC et classification — "),
        "Étudiez comment les probabilités estimées peuvent être transformées en ",
        "classifications à l'aide d'un seuil. La courbe ROC permet d'examiner le ",
        "compromis entre sensibilité et spécificité et de comparer les critères de ",
        "sélection du seuil. La matrice de confusion montre ensuite les conséquences ",
        "du seuil choisi et permet d'observer l'effet de son déplacement sur les ",
        "classifications, les faux positifs et les faux négatifs."
      ),
      p(
        "Le parcours suit ainsi la logique de la régression logistique : partir ",
        "d'un modèle estimé, obtenir des probabilités pour les observations, puis ",
        "examiner comment le choix d'un seuil transforme ces probabilités en ",
        "décisions de classification."
      )
    )
  })

  output$REStable <- renderDataTable({
    tblDat <- data.frame(
      Réponse = model()$data[, 1],
      x1 = round(model()$data[, 2], 3),
      x2 = round(model()$data[, 3], 3),
      `Prédicteur linéaire (η)` = round(roc_data()$predicted_logit, 3),
      Résidus = round(model()$residuals, 3),
      `P(Y = 1 | x1, x2)` = round(roc_data()$predProb, 3),
      check.names = FALSE
    )

    datatable(
      tblDat,
      rownames = FALSE,
      caption = htmltools::tags$caption(
        style = "caption-side: bottom; text-align: left;",
        htmltools::em(
          paste0(
            "Prédictions obtenues pour les ",
            input$n,
            " observations de l'échantillon."
          )
        )
      ),
      class = "cell-border stripe",
      options = list(
        dom = "tip",
        pageLength = 10,
        paging = TRUE,
        searching = FALSE,
        lengthChange = FALSE,
        autoWidth = TRUE
      )
    )
  })

  output$ROCtable <- renderDataTable({
    threshld <- threshold_df()

    colnames(threshld) <- c(
      "Seuil",
      "Sensibilité",
      "Spécificité"
    )

    datatable(
      round(threshld, 3),
      rownames = FALSE,
      caption = htmltools::tags$caption(
        style = "caption-side: bottom; text-align: left;",
        htmltools::em(
          "Sensibilité et spécificité obtenues pour les différents seuils de classification."
        )
      ),
      class = "cell-border stripe",
      options = list(
        dom = "tip",
        pageLength = 10,
        paging = TRUE,
        searching = FALSE,
        lengthChange = FALSE,
        autoWidth = FALSE,
        columnDefs = list(
          list(width = "33%", targets = 0),
          list(width = "33%", targets = 1),
          list(width = "34%", targets = 2)
        )
      )
    )
  })

  output$grf1 <- renderPlot({
    dat <- genData()
    colnames(dat) <- c("y", "x1", "x2")

    par(mfrow = c(2, 1))

    # x1
    par(mar = c(4, 5, 4, 2) + 0.1)

    boxplot(
      x1 ~ y,
      data = dat,
      xlab = "x1",
      ylab = "Réponse observée (Y)",
      notch = TRUE,
      main = "Distribution des prédicteurs selon la réponse observée",
      horizontal = TRUE
    )

    stripchart(
      x1 ~ y,
      data = dat,
      method = "overplot",
      pch = 19,
      col = 4,
      vertical = FALSE,
      add = TRUE
    )

    # x2
    par(mar = c(4, 5, 1, 2) + 0.1)

    boxplot(
      x2 ~ y,
      data = dat,
      xlab = "x2",
      ylab = "Réponse observée (Y)",
      notch = TRUE,
      main = NULL,
      horizontal = TRUE
    )

    stripchart(
      x2 ~ y,
      data = dat,
      method = "overplot",
      pch = 19,
      col = 4,
      vertical = FALSE,
      add = TRUE
    )

    par(mfrow = c(1, 1))
  })

  output$logisticCurve <- renderPlot({
    d <- roc_data()
    df <- data.frame(
      eta = d$predicted_logit,
      p   = d$predProb,
      y   = as.numeric(as.character(d$actuals))
    )
    df <- df[order(df$eta), ]
    ggplot(df, aes(x = eta)) +
      geom_hline(yintercept = c(0, 1), linetype = 3, colour = "grey70") +
      geom_point(aes(y = y),
        colour = "#c0392b", alpha = 0.35,
        position = position_jitter(height = 0.02, width = 0)
      ) +
      geom_line(aes(y = p), colour = "#2980b9", linewidth = 1.3) +
      scale_y_continuous(limits = c(-0.07, 1.07), breaks = seq(0, 1, 0.25)) +
      labs(
        title = "Courbe logistique ajustée",
        x = expression(eta == beta[0] + beta[1] * x[1] + beta[2] * x[2]),
        y = "P(Y = 1)"
      ) +
      theme_minimal(base_size = 14) +
      theme(plot.title = element_text(face = "bold"))
  })

  output$define <- renderUI({
    tagList(
      h3("Comprendre la classification et la courbe ROC"),
      p(
        "La régression logistique produit d'abord une probabilité estimée ",
        "pour chaque observation. Pour transformer cette probabilité en une ",
        "classification 0 ou 1, il faut choisir un seuil. Une observation dont ",
        "la probabilité estimée est supérieure ou égale au seuil est classée ",
        "positive; sinon, elle est classée négative."
      ),
      hr(),
      h4("Matrice de confusion"),
      p(
        "La matrice de confusion compare la classe prédite à la classe réellement ",
        "observée. Elle permet de distinguer quatre situations."
      ),
      tags$ul(
        tags$li(
          strong("Vrai positif (VP) : "),
          "une observation positive correctement classée positive."
        ),
        tags$li(
          strong("Vrai négatif (VN) : "),
          "une observation négative correctement classée négative."
        ),
        tags$li(
          strong("Faux positif (FP) : "),
          "une observation négative classée positive."
        ),
        tags$li(
          strong("Faux négatif (FN) : "),
          "une observation positive classée négative."
        )
      ),
      hr(),
      h4("Principaux indices"),
      p(
        "À partir de ces quatre effectifs, plusieurs indices permettent de ",
        "décrire la qualité des classifications."
      ),
      tags$ul(
        tags$li(
          strong("Sensibilité : "),
          withMathJax("$\\dfrac{VP}{VP+FN}$"),
          ". Elle représente la proportion des observations réellement positives ",
          "qui sont correctement détectées."
        ),
        tags$li(
          strong("Spécificité : "),
          withMathJax("$\\dfrac{VN}{VN+FP}$"),
          ". Elle représente la proportion des observations réellement négatives ",
          "qui sont correctement reconnues."
        ),
        tags$li(
          strong("Précision ou valeur prédictive positive (VPP) : "),
          withMathJax("$\\dfrac{VP}{VP+FP}$"),
          ". Elle indique, parmi les observations classées positives, la proportion ",
          "qui est réellement positive."
        ),
        tags$li(
          strong("Valeur prédictive négative (VPN) : "),
          withMathJax("$\\dfrac{VN}{VN+FN}$"),
          ". Elle indique, parmi les observations classées négatives, la proportion ",
          "qui est réellement négative."
        ),
        tags$li(
          strong("Exactitude : "),
          withMathJax(
            "$\\dfrac{VP+VN}{VP+VN+FP+FN}$"
          ),
          ". Elle représente la proportion totale de classifications correctes."
        )
      ),
      hr(),
      h4("Faux positifs et faux négatifs"),
      p(
        "Les deux types d'erreurs ne sont pas nécessairement équivalents. ",
        "Selon le contexte, manquer un cas positif peut être plus coûteux que ",
        "classer à tort un cas négatif comme positif, ou inversement. Le choix ",
        "du seuil doit donc tenir compte des conséquences des deux types d'erreurs."
      ),
      tags$ul(
        tags$li(
          strong("Taux de faux positifs (FPR) : "),
          withMathJax("$1 - \\text{Spécificité}$"),
          "."
        ),
        tags$li(
          strong("Taux de faux négatifs (FNR) : "),
          withMathJax("$1 - \\text{Sensibilité}$"),
          "."
        )
      ),
      hr(),
      h4("Choix du seuil"),
      p(
        "Diminuer le seuil tend à classer davantage d'observations comme positives. ",
        "La sensibilité augmente généralement, mais les faux positifs deviennent ",
        "également plus nombreux. À l'inverse, augmenter le seuil favorise la ",
        "spécificité, au risque d'augmenter le nombre de faux négatifs."
      ),
      p(
        "Il n'existe donc pas un seuil universellement optimal. Dans cette ",
        "application, un seuil peut être choisi selon le J de Youden ou selon ",
        "la distance au coin supérieur gauche de la courbe ROC. Le curseur de ",
        "l'onglet Matrice de confusion permet ensuite de déplacer ce seuil et ",
        "d'observer directement les conséquences de ce choix."
      ),
      p(
        strong("J de Youden : "),
        withMathJax(
          "$J = \\text{Sensibilité} + \\text{Spécificité} - 1$"
        ),
        ". Le seuil qui maximise J recherche un compromis entre sensibilité ",
        "et spécificité."
      ),
      hr(),
      h4("Courbe ROC et AUC"),
      p(
        "La courbe ROC représente la sensibilité sur l'axe vertical et le taux ",
        "de faux positifs, soit 1 − spécificité, sur l'axe horizontal, pour ",
        "l'ensemble des seuils possibles. Elle montre ainsi comment le compromis ",
        "entre sensibilité et spécificité évolue lorsque le seuil change."
      ),
      p(
        "L'aire sous la courbe (AUC) résume la capacité du modèle à distinguer ",
        "les observations positives des observations négatives. Une AUC de 0,5 ",
        "correspond à une discrimination comparable au hasard, tandis qu'une AUC ",
        "de 1 correspond à une discrimination parfaite."
      )
    )
  })

  output$adjTable <- renderUI({
    seuil <- ROC_coords()$threshold + input$modSeuil
    seuil <- max(0, min(1, seuil))

    confusion_kable(
      pred  = ifelse(roc_data()$predProb >= seuil, 1, 0),
      obs   = roc_data()$actuals,
      seuil = seuil
    )
  })
}

shinyApp(ui = ui, server = server)
