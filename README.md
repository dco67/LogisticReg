# Régression logistique et analyse ROC

**Simuler des données pour la régression logistique et examiner la qualité prédictive du modèle.**

Cette application Shiny, entièrement en français, fait partie de [DCStats](https://dcstats.org), un ensemble gratuit d'applications et de manuels pour apprendre les statistiques.

- [Utiliser l'application en ligne](https://shiny.dcstats.org/LogisticReg/)
- [Consulter le manuel pédagogique](https://dcstats.org/LogisticReg/)

## Dans l'application

- Introduction
- Données
- Analyse
- Prédictions
- Données ROC
- Courbe ROC
- Matrice de confusion
- Définitions

## Exécuter l'application localement

Installez R, puis les paquets nécessaires :

```r
install.packages(c("shiny", "bslib", "shinyWidgets", "shinycssloaders", "DT", "ggplot2", "pROC", "caret", "dplyr", "purrr", "tibble", "kableExtra", "htmltools"))
```

Depuis le dossier du dépôt :

```r
shiny::runApp()
```

## Licence

Code de l'application : GPL-3.0. Voir le fichier `LICENSE`.

Manuel (dossier `manuel/`) : [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.fr). Vous pouvez le copier, l'adapter et le distribuer à des fins non commerciales, en citant l'auteur et en partageant vos adaptations sous la même licence.

## Auteur

Daniel Coulombe, Ph.D. — <https://dcstats.org>
