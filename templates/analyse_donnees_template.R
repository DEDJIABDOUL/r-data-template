# ==============================================================================
#
#            TEMPLATE UNIVERSEL D'ANALYSE DE DONNEES AVEC R
#            ------------------------------------------------
#            Canevas modulaire, reproductible et extensible
#            Contextes : medical / clinique / biologique / omique / experimental
#
#            Auteur      : <VOTRE NOM>
#            Version     : 1.0
#            Licence     : MIT (libre reutilisation)
#            Encodage    : UTF-8
#
# ------------------------------------------------------------------------------
# PRINCIPE D'UTILISATION
# ------------------------------------------------------------------------------
#   Nouveau projet -> copier ce fichier -> modifier la SECTION 01 (CONFIGURATION)
#   -> activer/desactiver les modules -> executer les sections utiles.
#
#   Ce fichier n'est PAS un script lineaire a executer d'un bloc.
#   C'est un CANEVAS : chaque section est independante et documentee.
#
# ------------------------------------------------------------------------------
# CONVENTIONS DE COMMENTAIRES UTILISEES DANS TOUT LE FICHIER
# ------------------------------------------------------------------------------
#   # >>> A ADAPTER AU PROJET      : ligne a modifier a chaque nouveau dataset
#   # >>> OPTIONNEL                : peut etre ignore selon le projet
#   # >>> MEDICAL / CLINIQUE       : specifique aux donnees medicales
#   # >>> GENOMIQUE / OMIQUE       : specifique aux donnees haute dimension
#   # >>> EXEMPLE                  : demonstration, a remplacer par vos variables
#   # >>> NE PAS MODIFIER          : moteur interne du template
#
# ------------------------------------------------------------------------------
# SOMMAIRE
# ------------------------------------------------------------------------------
#   01. CONFIGURATION DU PROJET
#   02. INSTALLATION ET CHARGEMENT DES PACKAGES
#   03. PARAMETRES GENERAUX ET FONCTIONS UTILITAIRES
#   04. IMPORTATION DES DONNEES (multisource)
#   05. EXPLORATION INITIALE
#   06. CONTROLE QUALITE
#   07. NETTOYAGE DES DONNEES
#   08. GESTION DES VALEURS MANQUANTES
#   09. DETECTION DES OUTLIERS
#   10. TRANSFORMATION DES DONNEES
#   11. ANALYSE EXPLORATOIRE AUTOMATISEE
#   12. STATISTIQUES DESCRIPTIVES
#   13. VISUALISATION PROFESSIONNELLE (ggplot2 + patchwork)
#   14. TESTS STATISTIQUES ADAPTATIFS
#   15. ANALYSE DE CORRELATION
#   16. ANALYSE MULTIVARIEE (modeles de regression)
#   17. REDUCTION DIMENSIONNELLE ET CLUSTERING
#   18. MACHINE LEARNING MODULAIRE
#   19. EVALUATION DES MODELES
#   20. VISUALISATION DES PERFORMANCES
#   21. ANALYSE DE SURVIE
#   22. ANALYSE DE DONNEES GENOMIQUES / OMIQUES
#   23. EXPORT DES RESULTATS
#   24. SAUVEGARDE DES FIGURES
#   25. RAPPORT FINAL
#   26. SESSION INFO ET REPRODUCTIBILITE
# ==============================================================================


# ==============================================================================
# 01. CONFIGURATION DU PROJET
# ------------------------------------------------------------------------------
# OBJECTIF     : centraliser TOUS les parametres modifiables en un seul endroit.
# DESCRIPTION  : c'est normalement la SEULE section a editer pour un nouveau projet.
# ENTREES      : aucune.
# SORTIES      : objets de configuration en majuscules (constantes du projet).
# METHODES     : declaration de constantes globales.
# ==============================================================================

# --- Identite du projet -------------------------------------------------------
PROJECT_NAME  <- "Mon_Projet"                 # >>> A ADAPTER AU PROJET
PROJECT_AUTHOR <- "Prenom NOM"                # >>> A ADAPTER AU PROJET

# --- Type de donnees ----------------------------------------------------------
# Valeurs possibles : "medical", "clinical", "biological", "genomic",
#                     "omics", "experimental", "generic"
# Ce parametre pilote l'activation automatique de certains modules (section 03).
DATA_TYPE <- "medical"                        # >>> A ADAPTER AU PROJET

# --- Source et chemin des donnees ---------------------------------------------
# Valeurs possibles : "csv", "excel", "sql", "rds", "demo"
#   "demo" = jeu de donnees UCI Heart Disease (Cleveland), utile pour tester
#            le template immediatement, sans fichier local.
DATA_SOURCE <- "demo"                         # >>> A ADAPTER AU PROJET

DATA_FILE   <- "data/raw/dataset.csv"         # >>> A ADAPTER AU PROJET
EXCEL_SHEET <- 1                              # >>> OPTIONNEL (import Excel)
CSV_SEP     <- ","                            # separateur : "," ";" "\t"
CSV_DEC     <- "."                            # decimale   : "." ou ","
NA_STRINGS  <- c("", "NA", "N/A", "?", "-", "999", "missing")  # >>> A ADAPTER

# --- Variables cles -----------------------------------------------------------
# Mettre NULL si la variable n'existe pas dans le dataset.
TARGET_VARIABLE <- "target"                   # variable a expliquer / outcome
GROUP_VARIABLE  <- "target"                   # variable de groupe (comparaisons)
ID_VARIABLE     <- NULL                       # identifiant patient/echantillon
TIME_VARIABLE   <- NULL                       # >>> SURVIE : temps de suivi
EVENT_VARIABLE  <- NULL                       # >>> SURVIE : evenement (0/1)

# --- Variables a exclure des modeles ------------------------------------------
# Identifiants, variables derivees redondantes (colineaires avec leur variable
# source), et surtout variables mesurees APRES l'outcome : les inclure creerait
# une fuite de donnees et des performances irrealistes.
EXCLUDE_FROM_MODEL <- c("classe_age")         # >>> A ADAPTER AU PROJET

# --- Type de probleme d'apprentissage -----------------------------------------
# "classification" | "regression" | "none"
PROBLEM_TYPE <- "classification"              # >>> A ADAPTER AU PROJET

# --- Machine Learning ---------------------------------------------------------
# "logistic" | "linear" | "random_forest" | "svm" | "knn" | "xgboost"
ML_METHOD     <- "logistic"                   # >>> A ADAPTER AU PROJET
TRAIN_RATIO   <- 0.80                         # proportion du jeu d'entrainement
CV_FOLDS      <- 5                            # nombre de plis de validation croisee
CV_REPEATS    <- 1                            # repetitions de la validation croisee
CLASS_THRESHOLD <- 0.50                       # seuil de decision (classification)

# --- Statistiques -------------------------------------------------------------
ALPHA          <- 0.05                        # risque de premiere espece
P_ADJUST_METHOD <- "BH"                       # "BH" (FDR), "bonferroni", "holm", "none"
NORMALITY_TEST <- TRUE                        # tester la normalite avant les tests
PAIRED_TESTS   <- FALSE                       # donnees appariees ? (avant/apres)

# --- Sorties ------------------------------------------------------------------
OUTPUT_DIR   <- "results"                     # dossier racine des resultats
FIG_WIDTH    <- 9                             # largeur des figures (pouces)
FIG_HEIGHT   <- 6                             # hauteur des figures (pouces)
FIG_DPI      <- 300                           # resolution (300 = qualite publication)
FIG_FORMAT   <- "png"                         # "png", "pdf", "tiff", "svg"
SAVE_FIGURES <- TRUE                          # sauvegarder automatiquement les figures
SAVE_TABLES  <- TRUE                          # sauvegarder automatiquement les tableaux

# --- Reproductibilite ---------------------------------------------------------
SEED         <- 123                           # graine aleatoire (NE PAS changer en cours d'analyse)
AUTO_INSTALL <- TRUE                          # installer automatiquement les packages manquants
CRAN_MIRROR  <- "https://cloud.r-project.org" # miroir CRAN
VERBOSE      <- TRUE                          # afficher les messages de progression


# ==============================================================================
# 01bis. ACTIVATION DES MODULES
# ------------------------------------------------------------------------------
# OBJECTIF    : activer / desactiver chaque bloc d'analyse.
# DESCRIPTION : TRUE = le module s'execute ; FALSE = il est ignore.
#               Les valeurs ci-dessous sont des valeurs par defaut, ajustees
#               automatiquement en section 03 selon DATA_TYPE.
# ==============================================================================

RUN_QC             <- TRUE    # controle qualite
RUN_CLEANING       <- TRUE    # nettoyage
RUN_MISSING        <- TRUE    # gestion des valeurs manquantes
RUN_OUTLIERS       <- TRUE    # detection des outliers
RUN_EDA            <- TRUE    # analyse exploratoire automatisee
RUN_DESCRIPTIVE    <- TRUE    # statistiques descriptives
RUN_PLOTS          <- TRUE    # visualisations ggplot2
RUN_TESTS          <- TRUE    # tests statistiques
RUN_CORRELATION    <- TRUE    # matrice de correlation
RUN_MULTIVARIATE   <- TRUE    # modeles de regression multivariee
RUN_DIMRED         <- TRUE    # PCA / clustering
RUN_ML             <- TRUE    # machine learning
RUN_SURVIVAL       <- FALSE   # analyse de survie (necessite TIME/EVENT)
RUN_OMICS          <- FALSE   # module genomique / omique
RUN_EXPORT         <- TRUE    # export des resultats


# ==============================================================================
# 02. INSTALLATION ET CHARGEMENT DES PACKAGES
# ------------------------------------------------------------------------------
# OBJECTIF     : garantir la disponibilite des packages sans reinstaller a chaque
#                execution.
# DESCRIPTION  : verifie la presence de chaque package, l'installe si necessaire
#                (uniquement si AUTO_INSTALL = TRUE), puis le charge.
# ENTREES      : vecteurs de noms de packages.
# SORTIES      : packages charges dans la session.
# METHODES     : requireNamespace() + install.packages() + library().
#
# NOTE IMPORTANTE : requireNamespace() teste la presence SANS charger le package,
# ce qui evite les installations inutiles a chaque lancement du script.
# ==============================================================================

# --- Moteur de gestion des packages ------------------------------------------
# >>> NE PAS MODIFIER
ensure_packages <- function(pkgs, load = TRUE, bioc = FALSE) {
  installed <- character(0)
  missing   <- character(0)

  for (p in pkgs) {
    if (requireNamespace(p, quietly = TRUE)) {
      installed <- c(installed, p)
    } else if (isTRUE(AUTO_INSTALL)) {
      message("[packages] Installation de : ", p)
      ok <- tryCatch({
        if (bioc) {
          if (!requireNamespace("BiocManager", quietly = TRUE)) {
            install.packages("BiocManager", repos = CRAN_MIRROR)
          }
          BiocManager::install(p, ask = FALSE, update = FALSE)
        } else {
          install.packages(p, repos = CRAN_MIRROR, dependencies = TRUE)
        }
        requireNamespace(p, quietly = TRUE)
      }, error = function(e) FALSE)
      if (isTRUE(ok)) installed <- c(installed, p) else missing <- c(missing, p)
    } else {
      missing <- c(missing, p)
    }
  }

  if (load) {
    for (p in installed) {
      suppressPackageStartupMessages(
        library(p, character.only = TRUE)
      )
    }
  }

  if (length(missing) > 0) {
    warning("Packages indisponibles (les sections concernees seront ignorees) : ",
            paste(missing, collapse = ", "), call. = FALSE)
  }
  invisible(list(ok = installed, missing = missing))
}

# --- Test de disponibilite ponctuelle ----------------------------------------
# Utilise partout dans le template pour rendre chaque module tolerant a l'absence
# d'un package : le code continue au lieu de planter.
has_pkg <- function(p) all(vapply(p, requireNamespace, logical(1), quietly = TRUE))

# ------------------------------------------------------------------------------
# CATEGORIE 1 : manipulation de donnees (SOCLE - toujours charge)
# ------------------------------------------------------------------------------
pkg_core <- c(
  "dplyr",      # verbes de manipulation (filter, mutate, group_by, summarise)
  "tidyr",      # remise en forme (pivot_longer / pivot_wider)
  "readr",      # import CSV rapide et robuste
  "stringr",    # manipulation de chaines de caracteres
  "purrr",      # programmation fonctionnelle (map, walk)
  "tibble",     # data frames modernes
  "janitor"     # nettoyage des noms de colonnes, tabyl(), doublons
)

# ------------------------------------------------------------------------------
# CATEGORIE 2 : visualisation (SOCLE)
# ------------------------------------------------------------------------------
pkg_viz <- c(
  "ggplot2",    # grammaire des graphiques
  "scales",     # mise en forme des axes (pourcentages, log, etc.)
  "patchwork",  # combinaison de plusieurs graphiques
  "RColorBrewer"# palettes de couleurs
)

# ------------------------------------------------------------------------------
# CATEGORIE 3 : importation (charge a la demande)
# ------------------------------------------------------------------------------
pkg_import <- c(
  "readxl",     # fichiers Excel .xls / .xlsx
  "DBI"         # interface generique bases de donnees
  # "RSQLite", "RPostgres", "RMariaDB"  # >>> OPTIONNEL : selon votre SGBD
  # "arrow"                             # >>> OPTIONNEL : fichiers Parquet
  # "jsonlite"                          # >>> OPTIONNEL : fichiers JSON / API
)

# ------------------------------------------------------------------------------
# CATEGORIE 4 : statistiques
# ------------------------------------------------------------------------------
pkg_stats <- c(
  "rstatix",    # tests statistiques au format tidy + tailles d'effet
  "broom",      # transformation des sorties de modeles en data frames
  "car"         # tests de Levene, VIF (multicolinearite)
  # "effectsize" # >>> OPTIONNEL : d de Cohen, eta carre... NON installe par
  #                defaut. Ce template calcule deja Cohen's d et eta^2 "a la
  #                main" (section 14), sans dependre de ce package. Sur
  #                certains miroirs CRAN, effectsize entraine une chaine de
  #                dependances tres lourde (brms/rstan/Stan) qui peut rendre
  #                une premiere installation extremement longue. Decommentez
  #                uniquement si vous avez explicitement besoin de ses
  #                fonctions (ex. interpret_d(), eta_squared() avec IC).
)

# ------------------------------------------------------------------------------
# CATEGORIE 5 : machine learning
# ------------------------------------------------------------------------------
pkg_ml <- c(
  "caret",         # cadre unifie d'entrainement et d'evaluation
  "pROC"           # courbes ROC et AUC
  # "randomForest", "e1071", "kknn", "xgboost"  # charges a la demande (section 18)
)

# ------------------------------------------------------------------------------
# CATEGORIE 6 : biostatistique / survie
# ------------------------------------------------------------------------------
pkg_biostat <- c(
  "survival",   # modeles de survie (Kaplan-Meier, Cox)
  "survminer"   # visualisation des courbes de survie
)

# ------------------------------------------------------------------------------
# CATEGORIE 7 : bioinformatique (Bioconductor)
# ------------------------------------------------------------------------------
# >>> GENOMIQUE / OMIQUE : installation longue, activee uniquement si RUN_OMICS.
pkg_bioc <- c(
  "limma"       # modeles lineaires pour l'expression differentielle
  # "DESeq2"    # RNA-seq (comptages bruts)
  # "edgeR"     # RNA-seq (comptages bruts)
  # "ComplexHeatmap" # heatmaps avancees
)

# --- Chargement effectif ------------------------------------------------------
ensure_packages(c(pkg_core, pkg_viz))          # socle : toujours
if (RUN_TESTS || RUN_MULTIVARIATE) ensure_packages(pkg_stats)
if (RUN_ML)                        ensure_packages(pkg_ml)
if (RUN_SURVIVAL)                  ensure_packages(pkg_biostat)
if (DATA_SOURCE %in% c("excel", "sql")) ensure_packages(pkg_import)
if (RUN_OMICS)                     ensure_packages(pkg_bioc, bioc = TRUE)

# >>> COMMENT AJOUTER UN PACKAGE :
#     1) ajoutez son nom dans la categorie correspondante ci-dessus ;
#     2) il sera installe automatiquement au prochain lancement ;
#     3) protegez son usage par if (has_pkg("nom_du_package")) { ... }.


# ==============================================================================
# 03. PARAMETRES GENERAUX ET FONCTIONS UTILITAIRES
# ------------------------------------------------------------------------------
# OBJECTIF     : preparer l'environnement de travail et definir les outils
#                transversaux reutilises dans tout le template.
# DESCRIPTION  : graine aleatoire, arborescence de sortie, theme graphique,
#                fonctions d'aide (typage des variables, journalisation, export).
# ENTREES      : configuration de la section 01.
# SORTIES      : dossiers crees, fonctions disponibles en memoire.
# METHODES     : programmation fonctionnelle defensive.
# ==============================================================================

# --- Reproductibilite ---------------------------------------------------------
set.seed(SEED)                 # >>> NE PAS MODIFIER en cours d'analyse
options(stringsAsFactors = FALSE)
options(scipen = 999)          # eviter la notation scientifique dans les sorties

# --- Adaptation automatique des modules selon DATA_TYPE ----------------------
# >>> NE PAS MODIFIER : ajuste les modules par defaut selon le contexte declare.
if (DATA_TYPE %in% c("genomic", "omics")) {
  RUN_OMICS  <- TRUE
  RUN_DIMRED <- TRUE
}
if (DATA_TYPE %in% c("medical", "clinical")) {
  RUN_DESCRIPTIVE  <- TRUE
  RUN_MULTIVARIATE <- TRUE
}
# La survie n'est activee que si les deux variables necessaires sont declarees.
if (!is.null(TIME_VARIABLE) && !is.null(EVENT_VARIABLE)) RUN_SURVIVAL <- TRUE

# --- Arborescence de sortie ---------------------------------------------------
# results/
#   |-- tables/        tableaux (.csv)
#   |-- figures/       graphiques (.png/.pdf)
#   |-- models/        modeles serialises (.rds)
#   |-- predictions/   predictions (.csv)
#   |-- reports/       rapports et journaux (.txt/.html)
DIRS <- list(
  root        = OUTPUT_DIR,
  tables      = file.path(OUTPUT_DIR, "tables"),
  figures     = file.path(OUTPUT_DIR, "figures"),
  models      = file.path(OUTPUT_DIR, "models"),
  predictions = file.path(OUTPUT_DIR, "predictions"),
  reports     = file.path(OUTPUT_DIR, "reports"),
  data_raw    = file.path("data", "raw"),
  data_proc   = file.path("data", "processed")
)
invisible(lapply(DIRS, dir.create, recursive = TRUE, showWarnings = FALSE))

# --- Journalisation -----------------------------------------------------------
LOG_FILE <- file.path(DIRS$reports, paste0(PROJECT_NAME, "_log.txt"))

log_msg <- function(...) {
  msg <- paste0("[", format(Sys.time(), "%H:%M:%S"), "] ", paste0(..., collapse = ""))
  if (isTRUE(VERBOSE)) message(msg)
  cat(msg, "\n", file = LOG_FILE, append = TRUE)
  invisible(msg)
}

section <- function(titre) {
  bar <- strrep("=", 78)
  cat("\n", bar, "\n", toupper(titre), "\n", bar, "\n", sep = "")
  log_msg("SECTION : ", titre)
}

# --- Operateur "valeur par defaut" -------------------------------------------
# a %||% b renvoie b si a est NULL ou vide. Simplifie le code defensif.
`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

# --- Detection du type des variables -----------------------------------------
# OBJECTIF : classer automatiquement les colonnes, base de toute l'automatisation
#            (EDA, tests statistiques, ML).
detect_var_types <- function(df, max_levels_factor = 10) {
  types <- vapply(df, function(x) {
    if (inherits(x, c("Date", "POSIXct", "POSIXt")))       "date"
    else if (is.factor(x) || is.character(x) || is.logical(x)) "categorical"
    else if (is.numeric(x) && length(unique(na.omit(x))) <= 2) "binary_numeric"
    else if (is.numeric(x))                                 "numeric"
    else                                                    "other"
  }, character(1))

  list(
    all         = names(df),
    numeric     = names(types)[types == "numeric"],
    categorical = names(types)[types %in% c("categorical", "binary_numeric")],
    date        = names(types)[types == "date"],
    table       = data.frame(variable = names(types), type = unname(types),
                             row.names = NULL)
  )
}

# --- Verification de l'existence d'une variable -------------------------------
check_var <- function(df, varname) {
  !is.null(varname) && length(varname) == 1 && varname %in% names(df)
}

# --- Theme graphique unifie ---------------------------------------------------
# >>> A ADAPTER : police, taille, couleurs de la charte de votre laboratoire.
theme_projet <- function(base_size = 12) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      plot.title      = ggplot2::element_text(face = "bold", size = base_size * 1.25),
      plot.subtitle   = ggplot2::element_text(colour = "grey35"),
      plot.caption    = ggplot2::element_text(colour = "grey45", size = base_size * 0.75),
      axis.title      = ggplot2::element_text(face = "bold"),
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank(),
      strip.text      = ggplot2::element_text(face = "bold")
    )
}
ggplot2::theme_set(theme_projet())

# Palette du projet (daltonien-compatible)
PALETTE <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7",
             "#E69F00", "#56B4E9", "#F0E442", "#999999")

CAPTION <- paste0("Projet : ", PROJECT_NAME, " | ", format(Sys.Date(), "%d/%m/%Y"))

# --- Sauvegarde d'un graphique ------------------------------------------------
save_plot <- function(plot, name, width = FIG_WIDTH, height = FIG_HEIGHT) {
  if (!isTRUE(SAVE_FIGURES)) return(invisible(NULL))
  file <- file.path(DIRS$figures, paste0(name, ".", FIG_FORMAT))
  tryCatch({
    ggplot2::ggsave(file, plot = plot, width = width, height = height,
                    dpi = FIG_DPI, bg = "white")
    log_msg("Figure enregistree : ", file)
  }, error = function(e) log_msg("Echec sauvegarde figure ", name, " : ", e$message))
  invisible(file)
}

# --- Sauvegarde d'un tableau --------------------------------------------------
save_table <- function(x, name) {
  if (!isTRUE(SAVE_TABLES)) return(invisible(NULL))
  file <- file.path(DIRS$tables, paste0(name, ".csv"))
  tryCatch({
    utils::write.csv(as.data.frame(x), file, row.names = FALSE, fileEncoding = "UTF-8")
    log_msg("Tableau enregistre : ", file)
  }, error = function(e) log_msg("Echec sauvegarde tableau ", name, " : ", e$message))
  invisible(file)
}

# --- Formatage des p-values ---------------------------------------------------
format_p <- function(p, digits = 3) {
  ifelse(is.na(p), NA_character_,
         ifelse(p < 0.001, "<0.001", formatC(p, format = "f", digits = digits)))
}

# --- Etoiles de significativite ----------------------------------------------
signif_stars <- function(p) {
  cut(p, breaks = c(-Inf, 0.001, 0.01, 0.05, Inf),
      labels = c("***", "**", "*", "ns"), right = TRUE)
}

log_msg("Initialisation terminee - projet : ", PROJECT_NAME)


# ==============================================================================
# 04. IMPORTATION DES DONNEES (MULTISOURCE)
# ------------------------------------------------------------------------------
# OBJECTIF     : disposer d'une porte d'entree unique quel que soit le format.
# DESCRIPTION  : une fonction par source, plus un aiguilleur import_data() pilote
#                par la constante DATA_SOURCE.
# ENTREES      : DATA_SOURCE, DATA_FILE, parametres de la section 01.
# SORTIES      : data_raw (data frame des donnees BRUTES, jamais modifie ensuite).
# METHODES     : readr / readxl / DBI / readRDS.
#
# REGLE D'OR : data_raw n'est JAMAIS ecrase. Toute modification cree un nouvel
#              objet (data_clean, data_final...). Cela garantit la tracabilite.
# ==============================================================================

section("04. Importation des donnees")

# --- CSV / TXT ----------------------------------------------------------------
import_csv <- function(path = DATA_FILE, sep = CSV_SEP, dec = CSV_DEC,
                       na = NA_STRINGS, header = TRUE) {
  if (!file.exists(path)) stop("Fichier introuvable : ", path)
  if (has_pkg("readr")) {
    as.data.frame(readr::read_delim(path, delim = sep, na = na,
                                    show_col_types = FALSE,
                                    locale = readr::locale(decimal_mark = dec),
                                    col_names = header))
  } else {
    utils::read.csv(path, sep = sep, dec = dec, na.strings = na, header = header)
  }
}

# --- Excel --------------------------------------------------------------------
import_excel <- function(path = DATA_FILE, sheet = EXCEL_SHEET, na = NA_STRINGS) {
  if (!has_pkg("readxl")) stop("Package 'readxl' requis pour l'import Excel.")
  if (!file.exists(path)) stop("Fichier introuvable : ", path)
  as.data.frame(readxl::read_excel(path, sheet = sheet, na = na))
}

# --- Base de donnees SQL ------------------------------------------------------
# >>> A ADAPTER : renseignez le driver et les identifiants de connexion.
#     Ne jamais ecrire un mot de passe en clair : utilisez Sys.getenv("DB_PWD")
#     ou le package keyring.
import_sql <- function(query = "SELECT * FROM ma_table",
                       driver = "sqlite",
                       dbname = "data/raw/base.sqlite",
                       host = NULL, port = NULL, user = NULL, password = NULL) {
  if (!has_pkg("DBI")) stop("Package 'DBI' requis pour l'import SQL.")
  con <- switch(
    driver,
    "sqlite"   = { if (!has_pkg("RSQLite")) stop("Installez RSQLite.")
                   DBI::dbConnect(RSQLite::SQLite(), dbname = dbname) },
    "postgres" = { if (!has_pkg("RPostgres")) stop("Installez RPostgres.")
                   DBI::dbConnect(RPostgres::Postgres(), dbname = dbname,
                                  host = host, port = port,
                                  user = user, password = password) },
    "mysql"    = { if (!has_pkg("RMariaDB")) stop("Installez RMariaDB.")
                   DBI::dbConnect(RMariaDB::MariaDB(), dbname = dbname,
                                  host = host, port = port,
                                  user = user, password = password) },
    stop("Driver non reconnu : ", driver)
  )
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  DBI::dbGetQuery(con, query)
}

# --- Objet R serialise --------------------------------------------------------
import_rds <- function(path = DATA_FILE) {
  if (!file.exists(path)) stop("Fichier introuvable : ", path)
  as.data.frame(readRDS(path))
}

# --- Jeu de donnees de demonstration -----------------------------------------
# >>> EXEMPLE : UCI Heart Disease (Cleveland), 303 patients, 14 variables.
#     Permet de tester le template de bout en bout sans fichier local.
#     Ce bloc reprend et generalise l'import realise pendant la formation.
import_demo <- function() {
  url_uci <- paste0("https://archive.ics.uci.edu/ml/machine-learning-databases/",
                    "heart-disease/processed.cleveland.data")
  cols <- c("age", "sex", "cp", "trestbps", "chol", "fbs", "restecg",
            "thalach", "exang", "oldpeak", "slope", "ca", "thal", "target")
  df <- tryCatch(
    utils::read.csv(url(url_uci), header = FALSE, na.strings = "?"),
    error = function(e) {
      warning("Telechargement impossible (pas de connexion ?). ",
              "Utilisation d'un jeu simule.")
      NULL
    })
  if (is.null(df)) return(simulate_dataset())
  colnames(df) <- cols
  df
}

# --- Simulation d'un jeu de donnees (secours / tests) ------------------------
# >>> OPTIONNEL : utile pour tester le pipeline sans aucune donnee reelle.
simulate_dataset <- function(n = 300) {
  set.seed(SEED)
  data.frame(
    age      = round(rnorm(n, 55, 9)),
    sex      = sample(0:1, n, TRUE, prob = c(0.32, 0.68)),
    trestbps = round(rnorm(n, 131, 17)),
    chol     = round(rnorm(n, 246, 51)),
    thalach  = round(rnorm(n, 150, 23)),
    oldpeak  = round(abs(rnorm(n, 1, 1.1)), 1),
    cp       = sample(1:4, n, TRUE),
    target   = sample(0:1, n, TRUE)
  )
}

# --- Aiguilleur ---------------------------------------------------------------
# >>> NE PAS MODIFIER : ajoutez plutot un nouveau cas dans le switch ci-dessous.
import_data <- function(source = DATA_SOURCE) {
  log_msg("Importation depuis la source : ", source)
  df <- switch(
    source,
    "csv"   = import_csv(),
    "excel" = import_excel(),
    "sql"   = import_sql(),
    "rds"   = import_rds(),
    "demo"  = import_demo(),
    # >>> COMMENT AJOUTER UNE SOURCE :
    #     1) ecrire une fonction import_xxx() renvoyant un data.frame ;
    #     2) ajouter la ligne :  "xxx" = import_xxx(),
    #     3) mettre DATA_SOURCE <- "xxx" en section 01.
    #     Exemples : "parquet" = arrow::read_parquet(DATA_FILE),
    #                "json"    = jsonlite::fromJSON(DATA_FILE),
    #                "api"     = httr2-based function
    stop("Source de donnees non reconnue : ", source)
  )
  as.data.frame(df)
}

data_raw <- import_data()
log_msg("Donnees importees : ", nrow(data_raw), " lignes x ", ncol(data_raw), " colonnes")


# ==============================================================================
# 05. EXPLORATION INITIALE
# ------------------------------------------------------------------------------
# OBJECTIF     : obtenir un diagnostic immediat du dataset avant toute analyse.
# DESCRIPTION  : dimensions, types, valeurs manquantes, doublons, apercu.
# ENTREES      : data_raw.
# SORTIES      : console + tableau de synthese exporte.
# METHODES     : dim / str / summary + fonction maison explore_data().
# ==============================================================================

section("05. Exploration initiale")

# --- Diagnostic de base (methodes vues en formation) -------------------------
dim(data_raw)        # dimensions : lignes x colonnes
names(data_raw)      # noms des variables
str(data_raw)        # structure : type de chaque variable
utils::head(data_raw, 5)
summary(data_raw)    # resume statistique variable par variable

# --- Diagnostic automatise ----------------------------------------------------
explore_data <- function(df, print = TRUE) {
  vt <- detect_var_types(df)

  resume <- data.frame(
    variable      = names(df),
    type          = vapply(df, function(x) class(x)[1], character(1)),
    n_valides     = vapply(df, function(x) sum(!is.na(x)), integer(1)),
    n_manquants   = vapply(df, function(x) sum(is.na(x)), integer(1)),
    pct_manquants = round(vapply(df, function(x) mean(is.na(x)), numeric(1)) * 100, 2),
    n_uniques     = vapply(df, function(x) length(unique(na.omit(x))), integer(1)),
    row.names     = NULL
  )
  # Statistiques descriptives ajoutees uniquement pour les variables numeriques
  resume$moyenne <- vapply(df, function(x)
    if (is.numeric(x)) round(mean(x, na.rm = TRUE), 3) else NA_real_, numeric(1))
  resume$mediane <- vapply(df, function(x)
    if (is.numeric(x)) round(stats::median(x, na.rm = TRUE), 3) else NA_real_, numeric(1))
  resume$ecart_type <- vapply(df, function(x)
    if (is.numeric(x)) round(stats::sd(x, na.rm = TRUE), 3) else NA_real_, numeric(1))

  meta <- list(
    n_lignes        = nrow(df),
    n_colonnes      = ncol(df),
    n_numeriques    = length(vt$numeric),
    n_categorielles = length(vt$categorical),
    n_temporelles   = length(vt$date),
    n_doublons      = sum(duplicated(df)),
    total_NA        = sum(is.na(df)),
    pct_NA_global   = round(mean(is.na(df)) * 100, 2)
  )

  if (print) {
    cat("\n--- Vue d'ensemble ---\n")
    print(utils::str(meta))
    cat("\n--- Synthese par variable ---\n")
    print(resume, row.names = FALSE)
  }
  invisible(list(resume = resume, meta = meta, types = vt))
}

diag_init <- explore_data(data_raw)
save_table(diag_init$resume, "05_exploration_initiale")

# Types de variables detectes automatiquement (reutilise dans tout le template)
VARS <- diag_init$types
cat("\nVariables numeriques    :", paste(VARS$numeric, collapse = ", "), "\n")
cat("Variables categorielles :", paste(VARS$categorical, collapse = ", "), "\n")


# ==============================================================================
# 06. CONTROLE QUALITE
# ------------------------------------------------------------------------------
# OBJECTIF     : detecter les problemes structurels AVANT le nettoyage.
# DESCRIPTION  : doublons, variables constantes ou quasi constantes, valeurs
#                impossibles, modalites rares, incoherences de type.
# ENTREES      : data_raw.
# SORTIES      : qc_report (liste de tableaux) + exports CSV.
# METHODES     : regles de qualite parametrables.
# ==============================================================================

if (RUN_QC) {
  section("06. Controle qualite")

  quality_control <- function(df, near_zero_var_threshold = 0.95,
                              rare_level_threshold = 0.01) {

    # 1) Doublons ---------------------------------------------------------------
    doublons <- data.frame(
      indicateur = c("Lignes dupliquees", "Pourcentage"),
      valeur     = c(sum(duplicated(df)),
                     round(mean(duplicated(df)) * 100, 2))
    )

    # 2) Variables constantes / quasi constantes --------------------------------
    # Une variable constante n'apporte aucune information et doit etre retiree.
    # Une variable quasi constante (>95 % d'une meme valeur) est souvent inutile
    # et peut destabiliser les modeles.
    freq_max <- vapply(df, function(x) {
      x <- x[!is.na(x)]
      if (length(x) == 0) return(1)
      max(table(x)) / length(x)
    }, numeric(1))

    constantes <- data.frame(
      variable        = names(df),
      freq_modalite_max = round(freq_max, 4),
      statut = ifelse(freq_max == 1, "CONSTANTE",
                      ifelse(freq_max >= near_zero_var_threshold,
                             "QUASI CONSTANTE", "OK")),
      row.names = NULL
    )

    # 3) Valeurs manquantes -----------------------------------------------------
    manquants <- data.frame(
      variable      = names(df),
      n_manquants   = vapply(df, function(x) sum(is.na(x)), integer(1)),
      pct_manquants = round(vapply(df, function(x) mean(is.na(x)), numeric(1)) * 100, 2),
      row.names     = NULL
    )
    manquants <- manquants[order(-manquants$pct_manquants), ]

    # 4) Modalites rares (categorielles) ---------------------------------------
    # Les modalites tres rares posent probleme en modelisation (separation
    # complete en regression logistique, plis vides en validation croisee).
    rares <- do.call(rbind, lapply(names(df)[vapply(df, function(x)
      is.factor(x) || is.character(x), logical(1))], function(v) {
        tb <- prop.table(table(df[[v]]))
        tb <- tb[tb < rare_level_threshold]
        if (length(tb) == 0) return(NULL)
        data.frame(variable = v, modalite = names(tb),
                   proportion = round(as.numeric(tb), 4), row.names = NULL)
      }))
    if (is.null(rares)) rares <- data.frame(variable = character(0),
                                            modalite = character(0),
                                            proportion = numeric(0))

    # 5) Valeurs impossibles ----------------------------------------------------
    # >>> A ADAPTER AU PROJET : definissez les bornes plausibles de vos variables.
    #     Exemple medical : un age de 250 ans ou une tension de -5 sont impossibles.
    bornes <- list(
      age      = c(0, 120),
      trestbps = c(50, 250),
      chol     = c(50, 700),
      thalach  = c(50, 250)
      # ajoutez ici vos variables : nom_variable = c(min_plausible, max_plausible)
    )
    impossibles <- do.call(rbind, lapply(names(bornes), function(v) {
      if (!v %in% names(df) || !is.numeric(df[[v]])) return(NULL)
      hors <- sum(df[[v]] < bornes[[v]][1] | df[[v]] > bornes[[v]][2], na.rm = TRUE)
      data.frame(variable = v, borne_min = bornes[[v]][1], borne_max = bornes[[v]][2],
                 n_hors_bornes = hors, row.names = NULL)
    }))
    if (is.null(impossibles)) impossibles <- data.frame()

    list(doublons = doublons, constantes = constantes, manquants = manquants,
         modalites_rares = rares, valeurs_impossibles = impossibles)
  }

  qc_report <- quality_control(data_raw)

  cat("\n--- Doublons ---\n");             print(qc_report$doublons, row.names = FALSE)
  cat("\n--- Variables constantes ---\n"); print(subset(qc_report$constantes, statut != "OK"), row.names = FALSE)
  cat("\n--- Valeurs manquantes ---\n");   print(utils::head(qc_report$manquants, 15), row.names = FALSE)
  cat("\n--- Modalites rares ---\n");      print(qc_report$modalites_rares, row.names = FALSE)
  cat("\n--- Valeurs impossibles ---\n");  print(qc_report$valeurs_impossibles, row.names = FALSE)

  save_table(qc_report$manquants,  "06_qc_valeurs_manquantes")
  save_table(qc_report$constantes, "06_qc_variables_constantes")
}


# ==============================================================================
# 07. NETTOYAGE DES DONNEES
# ------------------------------------------------------------------------------
# OBJECTIF     : produire un jeu de donnees propre et correctement type.
# DESCRIPTION  : noms de colonnes, doublons, conversion de types, recodage des
#                facteurs, dates, chaines de caracteres.
# ENTREES      : data_raw.
# SORTIES      : data_clean.
# METHODES     : janitor + dplyr + conversions explicites.
#
# CHAINE DE TRANSFORMATION (a respecter imperativement) :
#   data_raw  ->  data_clean  ->  data_trans  ->  data_final
#   (brutes)      (nettoyees)     (transformees)  (pretes pour l'analyse)
# ==============================================================================

if (RUN_CLEANING) {
  section("07. Nettoyage des donnees")

  data_clean <- data_raw

  # --- 7.1 Standardisation des noms de colonnes -------------------------------
  # janitor::clean_names() met en minuscules, remplace espaces et accents par
  # des underscores. Evite les erreurs du type df$`Age du patient`.
  if (has_pkg("janitor")) {
    data_clean <- janitor::clean_names(data_clean)
    log_msg("Noms de colonnes standardises")
  }

  # --- 7.2 Suppression des doublons -------------------------------------------
  n_avant <- nrow(data_clean)
  data_clean <- dplyr::distinct(data_clean)
  log_msg("Doublons supprimes : ", n_avant - nrow(data_clean))

  # --- 7.3 Nettoyage des chaines de caracteres --------------------------------
  # Supprime les espaces parasites en debut/fin, cause frequente de modalites
  # dupliquees ("Homme" et "Homme ").
  cols_texte <- names(data_clean)[vapply(data_clean, is.character, logical(1))]
  for (v in cols_texte) data_clean[[v]] <- stringr::str_squish(data_clean[[v]])

  # --- 7.4 Renommage des variables --------------------------------------------
  # >>> A ADAPTER AU PROJET : rename(nouveau_nom = ancien_nom)
  # data_clean <- dplyr::rename(data_clean, age_annees = age, sexe = sex)

  # --- 7.5 Conversion des types -----------------------------------------------
  # >>> A ADAPTER AU PROJET : declarez explicitement vos variables qualitatives.
  #     Une variable codee 0/1/2 est lue comme numerique par R : sans conversion,
  #     tous les tests et modeles seront FAUX.
  VARS_FACTOR  <- c("sex", "cp", "fbs", "restecg", "exang", "slope",
                    "ca", "thal", "target")           # >>> A ADAPTER
  VARS_NUMERIC <- c("age", "trestbps", "chol", "thalach", "oldpeak")  # >>> A ADAPTER
  VARS_DATE    <- character(0)                        # >>> A ADAPTER

  convert_types <- function(df, factors = NULL, numerics = NULL,
                            dates = NULL, date_format = "%Y-%m-%d") {
    for (v in intersect(factors,  names(df))) df[[v]] <- as.factor(df[[v]])
    for (v in intersect(numerics, names(df))) df[[v]] <- suppressWarnings(as.numeric(as.character(df[[v]])))
    for (v in intersect(dates,    names(df))) df[[v]] <- as.Date(as.character(df[[v]]), format = date_format)
    df
  }
  data_clean <- convert_types(data_clean, VARS_FACTOR, VARS_NUMERIC, VARS_DATE)

  # --- 7.6 Recodage des modalites ---------------------------------------------
  # >>> A ADAPTER AU PROJET
  # ATTENTION : levels(x) <- c(...) remplace les modalites DANS L'ORDRE ALPHA-
  # NUMERIQUE existant. Verifiez toujours levels(x) AVANT de recoder, sinon vous
  # risquez d'inverser les groupes silencieusement.
  # Methode plus sure : dplyr::recode_factor(x, "0" = "Femme", "1" = "Homme")
  recode_safe <- function(x, mapping) {
    # mapping : vecteur nomme c("ancien" = "nouveau")
    x <- as.character(x)
    idx <- x %in% names(mapping)
    x[idx] <- unname(mapping[x[idx]])
    factor(x, levels = unique(c(unname(mapping), setdiff(unique(x), unname(mapping)))))
  }

  # >>> EXEMPLE (jeu de demonstration) : recodage clinique lisible
  if (all(c("sex", "cp", "target") %in% names(data_clean))) {
    data_clean$sex <- recode_safe(data_clean$sex, c("0" = "Femme", "1" = "Homme"))
    data_clean$cp  <- recode_safe(data_clean$cp,  c("1" = "Angine typique",
                                                   "2" = "Angine atypique",
                                                   "3" = "Douleur non angineuse",
                                                   "4" = "Asymptomatique"))
    # Regroupement de la cible : 0 = absence ; 1,2,3,4 = presence de la maladie
    data_clean$target <- recode_safe(data_clean$target,
                                     c("0" = "Non", "1" = "Oui", "2" = "Oui",
                                       "3" = "Oui", "4" = "Oui"))
    # La modalite de reference doit etre l'evenement NEGATIF pour interpreter
    # correctement les odds ratios en regression logistique.
    data_clean$target <- stats::relevel(droplevels(data_clean$target), ref = "Non")
  }

  # --- 7.7 Suppression des variables inutiles ---------------------------------
  # Retire automatiquement les variables constantes reperees en section 06.
  if (RUN_QC && exists("qc_report")) {
    a_supprimer <- qc_report$constantes$variable[qc_report$constantes$statut == "CONSTANTE"]
    a_supprimer <- intersect(a_supprimer, names(data_clean))
    if (length(a_supprimer) > 0) {
      data_clean <- data_clean[, setdiff(names(data_clean), a_supprimer), drop = FALSE]
      log_msg("Variables constantes supprimees : ", paste(a_supprimer, collapse = ", "))
    }
  }

  str(data_clean)
  log_msg("Nettoyage termine : ", nrow(data_clean), " x ", ncol(data_clean))
} else {
  data_clean <- data_raw
}

# --- Recalcul des types apres nettoyage -----------------------------------
# >>> NE PAS SUPPRIMER (correctif) : `VARS` avait ete calcule en section 05
# sur data_raw, AVANT le typage explicite de la section 07.2 (VARS_FACTOR /
# VARS_NUMERIC). Une variable convertie en facteur en section 07 (ex. "cp"
# dans le jeu de demonstration) restait donc listee comme numerique dans
# VARS$numeric : les sections 08-09, qui manipulent data_clean, plantaient
# alors (pivot_longer() ne peut pas combiner une colonne numerique et une
# colonne facteur dans la meme operation). On recalcule ici les types
# d'apres data_clean pour que les sections suivantes utilisent l'etat reel
# des variables.
VARS <- detect_var_types(data_clean)

# ==============================================================================
# 08. GESTION DES VALEURS MANQUANTES
# ------------------------------------------------------------------------------
# OBJECTIF     : traiter les NA de facon explicite, documentee et justifiable.
# DESCRIPTION  : quantification, visualisation, puis strategie au choix.
# ENTREES      : data_clean.
# SORTIES      : data_clean (mise a jour) + tableau de synthese.
# METHODES     : suppression, imputation simple, imputation multiple (mice).
#
# RAPPEL METHODOLOGIQUE :
#   - MCAR (manquant completement au hasard)  -> suppression acceptable
#   - MAR  (manquant conditionnellement)      -> imputation recommandee
#   - MNAR (manquant non aleatoire)           -> modelisation specifique
#   Supprimer des lignes sans justification introduit un BIAIS DE SELECTION.
#   Le code de formation supprimait directement les "?" : ici on rend ce choix
#   explicite et parametrable.
# ==============================================================================

if (RUN_MISSING) {
  section("08. Gestion des valeurs manquantes")

  # >>> A ADAPTER AU PROJET
  MISSING_STRATEGY <- "median_mode"
  #   "none"          : ne rien faire (conserver les NA)
  #   "drop_rows"     : supprimer les lignes incompletes (listwise deletion)
  #   "drop_cols"     : supprimer les variables trop lacunaires
  #   "median_mode"   : imputation par la mediane (numerique) / le mode (facteur)
  #   "mice"          : imputation multiple par equations chainees (recommande)
  MISSING_COL_THRESHOLD <- 0.30   # au-dela : variable jugee inexploitable

  # --- Quantification ---------------------------------------------------------
  na_summary <- data.frame(
    variable      = names(data_clean),
    n_manquants   = vapply(data_clean, function(x) sum(is.na(x)), integer(1)),
    pct_manquants = round(vapply(data_clean, function(x) mean(is.na(x)), numeric(1)) * 100, 2),
    row.names     = NULL
  )
  na_summary <- na_summary[order(-na_summary$pct_manquants), ]
  print(na_summary[na_summary$n_manquants > 0, ], row.names = FALSE)
  save_table(na_summary, "08_valeurs_manquantes")

  # --- Visualisation du patron de donnees manquantes --------------------------
  if (sum(is.na(data_clean)) > 0 && has_pkg(c("ggplot2", "tidyr"))) {
    p_na <- ggplot2::ggplot(
      na_summary[na_summary$pct_manquants > 0, ],
      ggplot2::aes(x = stats::reorder(variable, pct_manquants), y = pct_manquants)) +
      ggplot2::geom_col(fill = PALETTE[1]) +
      ggplot2::coord_flip() +
      ggplot2::labs(title = "Valeurs manquantes par variable",
                    x = NULL, y = "% de valeurs manquantes", caption = CAPTION)
    print(p_na); save_plot(p_na, "08_valeurs_manquantes")
  }

  # --- Application de la strategie --------------------------------------------
  impute_median_mode <- function(df) {
    for (v in names(df)) {
      x <- df[[v]]
      if (!anyNA(x)) next
      if (is.numeric(x)) {
        df[[v]][is.na(x)] <- stats::median(x, na.rm = TRUE)
      } else if (is.factor(x) || is.character(x)) {
        mode_val <- names(sort(table(x), decreasing = TRUE))[1]
        df[[v]][is.na(x)] <- mode_val
      }
    }
    df
  }

  n_avant <- nrow(data_clean)
  data_clean <- switch(
    MISSING_STRATEGY,
    "none"       = data_clean,
    "drop_rows"  = stats::na.omit(data_clean),
    "drop_cols"  = data_clean[, vapply(data_clean, function(x)
                     mean(is.na(x)) <= MISSING_COL_THRESHOLD, logical(1)), drop = FALSE],
    "median_mode"= impute_median_mode(data_clean),
    "mice"       = {
      if (has_pkg("mice")) {
        imp <- mice::mice(data_clean, m = 5, method = "pmm", printFlag = FALSE, seed = SEED)
        mice::complete(imp, 1)   # >>> pour une analyse rigoureuse : poolez les 5 jeux
      } else { warning("Package 'mice' absent : imputation mediane/mode utilisee.")
               impute_median_mode(data_clean) }
    },
    data_clean
  )
  data_clean <- as.data.frame(data_clean)
  log_msg("Strategie NA = ", MISSING_STRATEGY, " | lignes : ", n_avant, " -> ", nrow(data_clean))
}


# ==============================================================================
# 09. DETECTION DES OUTLIERS
# ------------------------------------------------------------------------------
# OBJECTIF     : identifier les valeurs extremes sans les supprimer aveuglement.
# DESCRIPTION  : trois methodes complementaires (IQR, Z-score, Z-score robuste).
# ENTREES      : data_clean (variables numeriques).
# SORTIES      : outlier_report + graphique.
# METHODES     : regle de Tukey, ecarts a la moyenne, MAD.
#
# AVERTISSEMENT SCIENTIFIQUE : une valeur extreme n'est PAS necessairement une
# erreur. En biologie et en medecine, elle peut correspondre au phenomene le plus
# interessant. On ne supprime une valeur que si elle est physiologiquement
# impossible ou si une erreur de saisie est documentee.
# ==============================================================================

if (RUN_OUTLIERS) {
  section("09. Detection des outliers")

  detect_outliers <- function(df, method = "iqr", threshold = 1.5) {
    num_vars <- names(df)[vapply(df, is.numeric, logical(1))]
    if (length(num_vars) == 0) return(data.frame())

    res <- do.call(rbind, lapply(num_vars, function(v) {
      x <- df[[v]]
      flag <- switch(
        method,
        "iqr" = {  # Regle de Tukey : hors [Q1 - k*IQR ; Q3 + k*IQR]
          q <- stats::quantile(x, c(.25, .75), na.rm = TRUE)
          iqr <- q[2] - q[1]
          x < (q[1] - threshold * iqr) | x > (q[2] + threshold * iqr)
        },
        "zscore" = {  # |z| > 3 : suppose une distribution approx. normale
          abs((x - mean(x, na.rm = TRUE)) / stats::sd(x, na.rm = TRUE)) > 3
        },
        "robust" = {  # Z-score robuste base sur la MAD : insensible aux extremes
          med <- stats::median(x, na.rm = TRUE)
          mad <- stats::mad(x, na.rm = TRUE)
          if (mad == 0) rep(FALSE, length(x)) else abs((x - med) / mad) > 3.5
        },
        rep(FALSE, length(x))
      )
      flag[is.na(flag)] <- FALSE
      data.frame(variable = v, methode = method,
                 n_outliers = sum(flag),
                 pct_outliers = round(mean(flag) * 100, 2),
                 min = round(min(x, na.rm = TRUE), 2),
                 max = round(max(x, na.rm = TRUE), 2),
                 row.names = NULL)
    }))
    res[order(-res$n_outliers), ]
  }

  outlier_report <- detect_outliers(data_clean, method = "iqr")   # >>> A ADAPTER
  print(outlier_report, row.names = FALSE)
  save_table(outlier_report, "09_outliers")

  # --- Visualisation : boxplots standardises ----------------------------------
  if (length(VARS$numeric) > 0 && has_pkg(c("ggplot2", "tidyr"))) {
    num_now <- intersect(VARS$numeric, names(data_clean))
    if (length(num_now) > 0) {
      long <- tidyr::pivot_longer(data_clean[, num_now, drop = FALSE],
                                  cols = num_now,
                                  names_to = "variable", values_to = "valeur")
      long <- dplyr::group_by(long, variable)
      long <- dplyr::mutate(long, valeur_z = as.numeric(scale(valeur)))
      long <- dplyr::ungroup(long)
      p_out <- ggplot2::ggplot(long, ggplot2::aes(x = variable, y = valeur_z)) +
        ggplot2::geom_boxplot(fill = PALETTE[6], outlier.colour = PALETTE[2],
                              outlier.alpha = 0.7) +
        ggplot2::labs(title = "Detection des valeurs extremes (variables centrees-reduites)",
                      x = NULL, y = "Score z", caption = CAPTION) +
        ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
      print(p_out); save_plot(p_out, "09_outliers_boxplots")
    }
  }

  # --- Traitement (desactive par defaut) --------------------------------------
  # >>> OPTIONNEL : winsorisation (ramene les extremes aux percentiles 1 % / 99 %)
  #     Preferable a la suppression : conserve la taille de l'echantillon.
  # winsorize <- function(x, p = 0.01) {
  #   q <- stats::quantile(x, c(p, 1 - p), na.rm = TRUE)
  #   pmin(pmax(x, q[1]), q[2])
  # }
  # data_clean$chol <- winsorize(data_clean$chol)
}


# ==============================================================================
# 10. TRANSFORMATION DES DONNEES
# ------------------------------------------------------------------------------
# OBJECTIF     : creer les variables derivees et preparer les donnees d'analyse.
# DESCRIPTION  : nouvelles variables, discretisation, normalisation, encodage.
# ENTREES      : data_clean.
# SORTIES      : data_final (jeu de donnees pret pour l'analyse).
# METHODES     : mutate / cut / scale / log.
#
# NOTE : la normalisation et l'encodage ne sont PAS appliques ici de facon
# globale pour le Machine Learning. Ils le seront DANS le pipeline caret
# (section 18), pour eviter toute fuite de donnees (data leakage) : les
# parametres de normalisation doivent etre appris sur le train uniquement.
# ==============================================================================

section("10. Transformation des donnees")

data_trans <- data_clean

# --- 10.1 Creation de variables derivees --------------------------------------
# >>> A ADAPTER AU PROJET
# >>> EXEMPLE MEDICAL : classes d'age, IMC, ratios biologiques
if ("age" %in% names(data_trans) && is.numeric(data_trans$age)) {
  data_trans$classe_age <- cut(
    data_trans$age,
    breaks = c(-Inf, 40, 55, 70, Inf),
    labels = c("<40 ans", "40-54 ans", "55-69 ans", ">=70 ans"),
    right  = FALSE
  )
}
# Exemple d'indice compose :
# data_trans$imc <- data_trans$poids / (data_trans$taille / 100)^2
# data_trans$ratio <- data_trans$biomarqueur_1 / data_trans$biomarqueur_2

# --- 10.2 Transformations de distribution -------------------------------------
# >>> OPTIONNEL : utile lorsque la distribution est fortement asymetrique
#     (biomarqueurs, concentrations, comptages). log1p gere les zeros.
# data_trans$chol_log <- log1p(data_trans$chol)
# Verifier l'effet : hist(data_trans$chol) vs hist(data_trans$chol_log)

# --- 10.3 Jeu de donnees final ------------------------------------------------
data_final <- data_trans

# Retirer l'identifiant des analyses (il ne doit jamais entrer dans un modele)
if (check_var(data_final, ID_VARIABLE)) {
  data_final <- data_final[, setdiff(names(data_final), ID_VARIABLE), drop = FALSE]
}

# Recalcul des types apres transformation (utilise par toutes les sections suivantes)
VARS <- detect_var_types(data_final)
NUM_VARS <- setdiff(VARS$numeric, c(TARGET_VARIABLE, TIME_VARIABLE, EVENT_VARIABLE))
CAT_VARS <- setdiff(VARS$categorical, c(TARGET_VARIABLE, GROUP_VARIABLE))

log_msg("data_final pret : ", nrow(data_final), " x ", ncol(data_final))


# ==============================================================================
# 11. ANALYSE EXPLORATOIRE AUTOMATISEE (EDA)
# ------------------------------------------------------------------------------
# OBJECTIF     : generer automatiquement le graphique adapte a chaque type de
#                variable ou de couple de variables.
# DESCRIPTION  : cinq fonctions generiques couvrant les configurations usuelles.
# ENTREES      : data_final.
# SORTIES      : objets ggplot (affiches et sauvegardes).
# METHODES     : ggplot2.
#
#   Numerique             -> histogramme + densite + boxplot
#   Categorielle          -> barplot + proportions
#   Numerique x Numerique -> nuage de points + regression + IC
#   Numerique x Categ.    -> boxplot + violon + jitter
#   Plusieurs numeriques  -> matrice de correlation / heatmap (section 15)
# ==============================================================================

# --- 11.1 Variable numerique --------------------------------------------------
plot_numeric <- function(df, var, bins = 30) {
  if (!check_var(df, var)) return(NULL)
  x <- df[[var]]

  p_hist <- ggplot2::ggplot(df, ggplot2::aes(x = .data[[var]])) +
    ggplot2::geom_histogram(bins = bins, fill = PALETTE[1], colour = "white", alpha = .85) +
    ggplot2::geom_vline(xintercept = mean(x, na.rm = TRUE),
                        colour = PALETTE[2], linetype = "dashed", linewidth = 1) +
    ggplot2::labs(title = paste("Distribution de", var), y = "Effectif",
                  subtitle = "Trait rouge = moyenne")

  p_dens <- ggplot2::ggplot(df, ggplot2::aes(x = .data[[var]])) +
    ggplot2::geom_density(fill = PALETTE[3], alpha = .5) +
    ggplot2::labs(title = paste("Densite de", var), y = "Densite")

  p_box <- ggplot2::ggplot(df, ggplot2::aes(y = .data[[var]])) +
    ggplot2::geom_boxplot(fill = PALETTE[5], width = .4, outlier.colour = PALETTE[2]) +
    ggplot2::labs(title = paste("Boite a moustaches de", var)) +
    ggplot2::theme(axis.text.x = ggplot2::element_blank())

  # Diagramme quantile-quantile : evaluation visuelle de la normalite
  p_qq <- ggplot2::ggplot(df, ggplot2::aes(sample = .data[[var]])) +
    ggplot2::stat_qq(colour = PALETTE[1]) + ggplot2::stat_qq_line(colour = PALETTE[2]) +
    ggplot2::labs(title = "Diagramme Q-Q (normalite)", x = "Quantiles theoriques",
                  y = "Quantiles observes")

  if (has_pkg("patchwork")) {
    (p_hist + p_dens) / (p_box + p_qq) +
      patchwork::plot_annotation(
        title = paste("Analyse univariee :", var),
        caption = CAPTION,
        theme = ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", size = 15)))
  } else p_hist
}

# --- 11.2 Variable categorielle -----------------------------------------------
plot_categorical <- function(df, var, show_pct = TRUE) {
  if (!check_var(df, var)) return(NULL)
  tb <- as.data.frame(table(df[[var]]))
  names(tb) <- c("modalite", "effectif")
  tb$pct <- round(tb$effectif / sum(tb$effectif) * 100, 1)
  tb$etiquette <- if (show_pct) paste0(tb$effectif, "\n(", tb$pct, "%)") else tb$effectif

  ggplot2::ggplot(tb, ggplot2::aes(x = stats::reorder(modalite, -effectif),
                                   y = effectif, fill = modalite)) +
    ggplot2::geom_col(alpha = .9) +
    ggplot2::geom_text(ggplot2::aes(label = etiquette), vjust = -0.3, size = 3.5) +
    ggplot2::scale_fill_manual(values = rep(PALETTE, length.out = nrow(tb))) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, .18))) +
    ggplot2::labs(title = paste("Repartition selon", var), x = NULL, y = "Effectif",
                  caption = CAPTION) +
    ggplot2::theme(legend.position = "none")
}

# --- 11.3 Deux variables numeriques -------------------------------------------
plot_scatter <- function(df, x, y, group = NULL, method = "lm") {
  if (!check_var(df, x) || !check_var(df, y)) return(NULL)
  r <- stats::cor(df[[x]], df[[y]], use = "complete.obs", method = "pearson")

  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data[[x]], y = .data[[y]]))
  if (check_var(df, group)) {
    p <- p + ggplot2::geom_point(ggplot2::aes(colour = .data[[group]]), alpha = .7, size = 2) +
      ggplot2::geom_smooth(ggplot2::aes(colour = .data[[group]], fill = .data[[group]]),
                           method = method, formula = y ~ x, se = TRUE, alpha = .15) +
      ggplot2::scale_colour_manual(values = PALETTE) +
      ggplot2::scale_fill_manual(values = PALETTE)
  } else {
    p <- p + ggplot2::geom_point(colour = PALETTE[1], alpha = .65, size = 2) +
      # geom_smooth ajoute la tendance et son intervalle de confiance a 95 %
      ggplot2::geom_smooth(method = method, formula = y ~ x, se = TRUE,
                           colour = PALETTE[2], fill = PALETTE[2], alpha = .15)
  }
  p + ggplot2::labs(
    title    = paste("Relation entre", x, "et", y),
    subtitle = paste0("Correlation de Pearson r = ", round(r, 3)),
    caption  = CAPTION)
}

# --- 11.4 Numerique x categorielle --------------------------------------------
plot_group_compare <- function(df, num_var, group_var, add_test = TRUE) {
  if (!check_var(df, num_var) || !check_var(df, group_var)) return(NULL)
  d <- df[!is.na(df[[num_var]]) & !is.na(df[[group_var]]), ]
  d[[group_var]] <- droplevels(as.factor(d[[group_var]]))

  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data[[group_var]], y = .data[[num_var]],
                                       fill = .data[[group_var]])) +
    ggplot2::geom_violin(alpha = .35, trim = FALSE) +
    ggplot2::geom_boxplot(width = .18, outlier.shape = NA, alpha = .9) +
    ggplot2::geom_jitter(width = .10, alpha = .35, size = 1.4) +
    ggplot2::scale_fill_manual(values = PALETTE) +
    ggplot2::labs(title = paste(num_var, "selon", group_var), x = group_var,
                  caption = CAPTION) +
    ggplot2::theme(legend.position = "none")

  # --- Ajout automatique de la p-value sur le graphique -----------------------
  if (add_test) {
    k <- nlevels(d[[group_var]])
    pv <- tryCatch({
      if (k == 2) stats::wilcox.test(d[[num_var]] ~ d[[group_var]])$p.value
      else stats::kruskal.test(d[[num_var]] ~ d[[group_var]])$p.value
    }, error = function(e) NA_real_)
    if (!is.na(pv)) {
      lab <- paste0(if (k == 2) "Mann-Whitney : p = " else "Kruskal-Wallis : p = ",
                    format_p(pv))
      p <- p + ggplot2::labs(subtitle = lab)
    }
  }
  p
}

# --- 11.5 Deux variables categorielles ----------------------------------------
plot_cat_cat <- function(df, var1, var2, position = "fill") {
  if (!check_var(df, var1) || !check_var(df, var2)) return(NULL)
  ggplot2::ggplot(df[!is.na(df[[var1]]) & !is.na(df[[var2]]), ],
                  ggplot2::aes(x = .data[[var1]], fill = .data[[var2]])) +
    ggplot2::geom_bar(position = position, alpha = .9) +
    ggplot2::scale_fill_manual(values = PALETTE) +
    ggplot2::scale_y_continuous(labels = if (position == "fill") scales::percent else waiver()) +
    ggplot2::labs(title = paste(var2, "selon", var1), x = var1,
                  y = if (position == "fill") "Proportion" else "Effectif",
                  fill = var2, caption = CAPTION)
}

# --- 11.6 Execution automatique -----------------------------------------------
if (RUN_EDA) {
  section("11. Analyse exploratoire automatisee")

  MAX_AUTO_PLOTS <- 6   # >>> A ADAPTER : limite pour ne pas saturer la sortie

  for (v in utils::head(NUM_VARS, MAX_AUTO_PLOTS)) {
    p <- plot_numeric(data_final, v)
    if (!is.null(p)) { print(p); save_plot(p, paste0("11_num_", v), width = 11, height = 8) }
  }
  for (v in utils::head(CAT_VARS, MAX_AUTO_PLOTS)) {
    p <- plot_categorical(data_final, v)
    if (!is.null(p)) { print(p); save_plot(p, paste0("11_cat_", v)) }
  }
  # Comparaisons systematiques par groupe
  if (check_var(data_final, GROUP_VARIABLE)) {
    for (v in utils::head(NUM_VARS, MAX_AUTO_PLOTS)) {
      p <- plot_group_compare(data_final, v, GROUP_VARIABLE)
      if (!is.null(p)) { print(p); save_plot(p, paste0("11_groupe_", v)) }
    }
  }
}


# ==============================================================================
# 12. STATISTIQUES DESCRIPTIVES
# ------------------------------------------------------------------------------
# OBJECTIF     : produire le "Tableau 1" attendu dans toute publication.
# DESCRIPTION  : indicateurs de tendance centrale et de dispersion, effectifs et
#                pourcentages, globalement puis par groupe.
# ENTREES      : data_final.
# SORTIES      : tables descriptives exportees en CSV.
# METHODES     : summary / var / sd / table / prop.table (vus en formation),
#                generalises sous forme de fonctions.
# ==============================================================================

if (RUN_DESCRIPTIVE) {
  section("12. Statistiques descriptives")

  # --- 12.1 Variables quantitatives -------------------------------------------
  describe_numeric <- function(df, vars = NULL, by = NULL, digits = 2) {
    vars <- vars %||% names(df)[vapply(df, is.numeric, logical(1))]
    vars <- intersect(vars, names(df))
    if (length(vars) == 0) return(data.frame())

    stat_bloc <- function(x, label) {
      x <- x[!is.na(x)]
      if (length(x) == 0) return(NULL)
      data.frame(
        groupe   = label,
        n        = length(x),
        moyenne  = round(mean(x), digits),
        ecart_type = round(stats::sd(x), digits),
        variance = round(stats::var(x), digits),
        min      = round(min(x), digits),
        q1       = round(stats::quantile(x, .25), digits),
        mediane  = round(stats::median(x), digits),
        q3       = round(stats::quantile(x, .75), digits),
        max      = round(max(x), digits),
        iqr      = round(stats::IQR(x), digits),
        # Coefficient de variation : dispersion relative, comparable entre variables.
        # N'a de sens que pour une echelle ratio strictement positive (age, cholesterol) ;
        # pour une variable dont la moyenne est nulle ou negative (delta, log-ratio, score
        # de variation), le ratio est indefini ou trompeur (ex. -374 %) -> NA plutot qu'un
        # chiffre incorrect affiche sans avertissement dans le Tableau 1.
        cv_pct   = if (mean(x) > 0) round(stats::sd(x) / mean(x) * 100, 1) else NA_real_,
        # Erreur standard de la moyenne
        sem      = round(stats::sd(x) / sqrt(length(x)), digits),
        row.names = NULL
      )
    }

    do.call(rbind, lapply(vars, function(v) {
      if (!is.null(by) && check_var(df, by)) {
        sp <- split(df[[v]], droplevels(as.factor(df[[by]])))
        res <- do.call(rbind, lapply(names(sp), function(g) stat_bloc(sp[[g]], g)))
      } else {
        res <- stat_bloc(df[[v]], "Total")
      }
      if (is.null(res)) return(NULL)
      cbind(variable = v, res)
    }))
  }

  desc_num <- describe_numeric(data_final, NUM_VARS)
  print(desc_num, row.names = FALSE)
  save_table(desc_num, "12_descriptif_quantitatif")

  if (check_var(data_final, GROUP_VARIABLE)) {
    desc_num_grp <- describe_numeric(data_final, NUM_VARS, by = GROUP_VARIABLE)
    print(desc_num_grp, row.names = FALSE)
    save_table(desc_num_grp, "12_descriptif_quantitatif_par_groupe")
  }

  # --- 12.2 Variables qualitatives --------------------------------------------
  describe_categorical <- function(df, vars = NULL, by = NULL, digits = 2) {
    vars <- vars %||% names(df)[vapply(df, function(x) is.factor(x) || is.character(x),
                                       logical(1))]
    vars <- intersect(vars, names(df))
    if (length(vars) == 0) return(data.frame())

    do.call(rbind, lapply(vars, function(v) {
      if (!is.null(by) && check_var(df, by) && v != by) {
        tb  <- table(df[[v]], df[[by]])
        # margin = 1 : pourcentages EN LIGNE (repartition de la cible dans chaque
        # modalite) ; margin = 2 : pourcentages en colonne. Choix a justifier.
        pct <- round(prop.table(tb, margin = 2) * 100, digits)
        out <- as.data.frame(tb); names(out) <- c("modalite", "groupe", "effectif")
        out$pourcentage <- as.data.frame(pct)$Freq
      } else {
        tb  <- table(df[[v]])
        out <- as.data.frame(tb); names(out) <- c("modalite", "effectif")
        out$groupe <- "Total"
        out$pourcentage <- round(as.numeric(prop.table(tb)) * 100, digits)
        out <- out[, c("modalite", "groupe", "effectif", "pourcentage")]
      }
      cbind(variable = v, out)
    }))
  }

  desc_cat <- describe_categorical(data_final, c(CAT_VARS, GROUP_VARIABLE))
  print(desc_cat, row.names = FALSE)
  save_table(desc_cat, "12_descriptif_qualitatif")

  if (check_var(data_final, GROUP_VARIABLE)) {
    desc_cat_grp <- describe_categorical(data_final, CAT_VARS, by = GROUP_VARIABLE)
    save_table(desc_cat_grp, "12_descriptif_qualitatif_par_groupe")
  }
}


# ==============================================================================
# 13. VISUALISATION PROFESSIONNELLE (ggplot2 + patchwork)
# ------------------------------------------------------------------------------
# OBJECTIF     : produire des figures de qualite publication.
# DESCRIPTION  : galerie d'exemples commentes montrant comment enrichir un
#                graphique couche par couche, puis les combiner.
# ENTREES      : data_final.
# SORTIES      : figures haute resolution dans results/figures/.
# METHODES     : grammaire des graphiques (ggplot2), composition (patchwork).
#
# RAPPEL : un graphique ggplot se construit par empilement de couches :
#   ggplot(donnees, aes(...))   <- donnees + correspondances esthetiques
#     + geom_*()                <- representation geometrique
#     + stat_*() / geom_smooth() <- couche statistique (tendance, IC)
#     + scale_*()               <- echelles (couleurs, axes)
#     + facet_*()               <- petits multiples
#     + labs() + theme()        <- habillage
# ==============================================================================

if (RUN_PLOTS) {
  section("13. Visualisations professionnelles")

  # >>> A ADAPTER AU PROJET : choisir les variables illustratives
  VAR_X <- if (length(NUM_VARS) >= 1) NUM_VARS[1] else NULL
  VAR_Y <- if (length(NUM_VARS) >= 2) NUM_VARS[2] else NULL
  VAR_G <- GROUP_VARIABLE

  if (!is.null(VAR_X) && !is.null(VAR_Y) && check_var(data_final, VAR_G)) {

    # --- 13.1 Graphique enrichi : tendance, references, annotations -----------
    p1 <- ggplot2::ggplot(data_final,
                          ggplot2::aes(x = .data[[VAR_X]], y = .data[[VAR_Y]],
                                       colour = .data[[VAR_G]])) +
      # Couche 1 : les observations
      ggplot2::geom_point(alpha = .65, size = 2.2) +
      # Couche 2 : plusieurs courbes de tendance (une par groupe) avec IC 95 %
      ggplot2::geom_smooth(method = "lm", formula = y ~ x, se = TRUE,
                           ggplot2::aes(fill = .data[[VAR_G]]), alpha = .12,
                           linewidth = 1.1) +
      # Couche 3 : ligne de reference horizontale (ex. seuil clinique)
      ggplot2::geom_hline(yintercept = mean(data_final[[VAR_Y]], na.rm = TRUE),
                          linetype = "dashed", colour = "grey40") +
      # Couche 4 : ligne de reference verticale
      ggplot2::geom_vline(xintercept = stats::median(data_final[[VAR_X]], na.rm = TRUE),
                          linetype = "dotted", colour = "grey40") +
      # Couche 5 : annotation textuelle libre
      ggplot2::annotate("text",
                        x = max(data_final[[VAR_X]], na.rm = TRUE),
                        y = max(data_final[[VAR_Y]], na.rm = TRUE),
                        label = "Seuil de reference", hjust = 1, size = 3.4,
                        colour = "grey30", fontface = "italic") +
      ggplot2::scale_colour_manual(values = PALETTE) +
      ggplot2::scale_fill_manual(values = PALETTE) +
      ggplot2::labs(title    = paste(VAR_Y, "en fonction de", VAR_X),
                    subtitle = "Droites de regression lineaire et intervalles de confiance a 95 %",
                    x = VAR_X, y = VAR_Y, colour = VAR_G, fill = VAR_G,
                    caption  = CAPTION)
    print(p1); save_plot(p1, "13_scatter_annote")

    # --- 13.2 Facettes (petits multiples) ------------------------------------
    # facet_wrap decoupe le graphique selon une variable categorielle : ideal
    # pour comparer une meme relation entre plusieurs sous-populations.
    p2 <- ggplot2::ggplot(data_final,
                          ggplot2::aes(x = .data[[VAR_X]], y = .data[[VAR_Y]])) +
      ggplot2::geom_point(alpha = .6, colour = PALETTE[1]) +
      ggplot2::geom_smooth(method = "loess", formula = y ~ x, se = TRUE,
                           colour = PALETTE[2], fill = PALETTE[2], alpha = .15) +
      ggplot2::facet_wrap(stats::as.formula(paste("~", VAR_G)), scales = "free") +
      ggplot2::labs(title = "Comparaison par facettes",
                    subtitle = "Tendance locale (LOESS) par sous-groupe",
                    caption = CAPTION)
    print(p2); save_plot(p2, "13_facettes")

    # --- 13.3 Barres avec barres d'erreur ------------------------------------
    # Moyenne +/- erreur standard : representation classique en biologie
    # experimentale. Toujours preciser en legende ce que representent les barres.
    agg <- stats::aggregate(
      stats::as.formula(paste(VAR_Y, "~", VAR_G)), data = data_final,
      FUN = function(x) c(moy = mean(x), sem = stats::sd(x) / sqrt(length(x))))
    agg <- do.call(data.frame, agg)
    names(agg) <- c("groupe", "moyenne", "sem")

    p3 <- ggplot2::ggplot(agg, ggplot2::aes(x = groupe, y = moyenne, fill = groupe)) +
      ggplot2::geom_col(width = .6, alpha = .9) +
      ggplot2::geom_errorbar(ggplot2::aes(ymin = moyenne - sem, ymax = moyenne + sem),
                             width = .15, linewidth = .8) +
      ggplot2::scale_fill_manual(values = PALETTE) +
      ggplot2::labs(title = paste("Moyenne de", VAR_Y, "par groupe"),
                    subtitle = "Barres d'erreur = erreur standard de la moyenne (SEM)",
                    x = NULL, y = VAR_Y, caption = CAPTION) +
      ggplot2::theme(legend.position = "none")
    print(p3); save_plot(p3, "13_barres_erreur")

    # --- 13.4 Boxplot avec p-value annotee -----------------------------------
    p4 <- plot_group_compare(data_final, VAR_Y, VAR_G, add_test = TRUE)
    # >>> Avec le package ggpubr, on peut ajouter les barres de significativite :
    #     p4 + ggpubr::stat_compare_means(method = "wilcox.test", label = "p.signif")
    print(p4); save_plot(p4, "13_boxplot_pvalue")

    # --- 13.5 COMBINAISON DE PLUSIEURS GRAPHIQUES (patchwork) ----------------
    # Disposition demandee :
    #        A | B
    #        -----
    #        C | D
    # Operateurs : "+" cote a cote | "/" l'un sous l'autre | "|" explicite
    if (has_pkg("patchwork")) {
      combine <- (p1 + p3) / (p2 + p4) +
        patchwork::plot_annotation(
          title    = paste("Synthese graphique -", PROJECT_NAME),
          subtitle = "Planche multi-panneaux prete pour publication",
          caption  = CAPTION,
          tag_levels = "A",          # etiquettes A, B, C, D sur chaque panneau
          theme = ggplot2::theme(
            plot.title = ggplot2::element_text(face = "bold", size = 17))) +
        # Legende commune a tous les panneaux
        patchwork::plot_layout(guides = "collect") &
        ggplot2::theme(legend.position = "bottom")
      print(combine)
      save_plot(combine, "13_planche_synthese", width = 15, height = 11)
    }
  } else {
    log_msg("Section 13 ignoree : variables illustratives indisponibles.")
  }
}


# ==============================================================================
# 14. TESTS STATISTIQUES ADAPTATIFS
# ------------------------------------------------------------------------------
# OBJECTIF     : selectionner et appliquer le test approprie a chaque situation.
# DESCRIPTION  : verification des conditions d'application (normalite,
#                homoscedasticite, effectifs theoriques) puis choix du test.
# ENTREES      : data_final, GROUP_VARIABLE.
# SORTIES      : tableau de resultats (test, statistique, p, p ajustee, effet).
# METHODES     : Shapiro-Wilk, Levene, t de Student, Welch, Mann-Whitney,
#                ANOVA, Kruskal-Wallis, Chi2, Fisher exact.
#
# ------------------------------------------------------------------------------
# ARBRE DE DECISION
# ------------------------------------------------------------------------------
#  Variable quantitative ~ 2 groupes
#     normalite OK + variances egales ......... t de Student
#     normalite OK + variances inegales ....... t de Welch  (defaut de R)
#     normalite NON .......................... Mann-Whitney (Wilcoxon)
#     donnees appariees ...................... t apparie / Wilcoxon signe
#
#  Variable quantitative ~ 3 groupes et plus
#     normalite OK ........................... ANOVA (+ post-hoc Tukey)
#     normalite NON .......................... Kruskal-Wallis (+ post-hoc Dunn)
#
#  Variable qualitative ~ qualitative
#     tous effectifs theoriques >= 5 ......... Chi2 d'independance
#     au moins un effectif theorique < 5 ..... test exact de Fisher
#
#  Deux variables quantitatives
#     normalite OK ........................... correlation de Pearson
#     normalite NON / rangs .................. correlation de Spearman
#
# AVERTISSEMENT : cet arbre automatise le cas standard. Le choix definitif du
# test releve du plan experimental et des hypotheses de l'etude (independance
# des observations, mesures repetees, stratification, donnees censurees...).
# Une automatisation ne remplace pas le raisonnement statistique.
# ==============================================================================

if (RUN_TESTS && check_var(data_final, GROUP_VARIABLE)) {
  section("14. Tests statistiques adaptatifs")

  # --- 14.1 Verification des conditions d'application -------------------------
  check_normality <- function(x, alpha = ALPHA) {
    x <- x[!is.na(x)]
    # Shapiro-Wilk n'est valide que pour 3 <= n <= 5000
    if (length(x) < 3 || length(x) > 5000) return(NA)
    # CORRECTIF : un groupe constant (variance nulle -- ex. un biomarqueur sous le
    # seuil de detection dans tout un bras) fait planter shapiro.test() ("all 'x'
    # values are identical") au lieu de renvoyer une p-value. Non intercepte, cela
    # arretait TOUTE la section 14 (toutes variables confondues), pas seulement la
    # variable fautive. La normalite n'est simplement pas testable ici (NA), ce
    # n'est pas un rejet de la normalite.
    if (stats::sd(x) == 0) return(NA)
    tryCatch(stats::shapiro.test(x)$p.value > alpha, error = function(e) NA)
  }

  check_variance_equality <- function(x, g, alpha = ALPHA) {
    ok <- tryCatch({
      if (has_pkg("car")) {
        car::leveneTest(x ~ as.factor(g))$`Pr(>F)`[1] > alpha
      } else {
        stats::bartlett.test(x, as.factor(g))$p.value > alpha
      }
    }, error = function(e) NA)
    ok
  }

  # --- 14.2 Comparaison d'une variable quantitative entre groupes -------------
  test_numeric_by_group <- function(df, num_var, group_var,
                                    paired = PAIRED_TESTS, alpha = ALPHA) {
    d <- df[!is.na(df[[num_var]]) & !is.na(df[[group_var]]), ]
    g <- droplevels(as.factor(d[[group_var]]))
    x <- d[[num_var]]
    k <- nlevels(g)
    if (k < 2) return(NULL)

    # Normalite testee DANS CHAQUE GROUPE (et non sur l'ensemble)
    normal <- if (NORMALITY_TEST) {
      all(vapply(split(x, g), function(z) isTRUE(check_normality(z)), logical(1)))
    } else TRUE
    var_eq <- if (k == 2) isTRUE(check_variance_equality(x, g)) else NA

    res <- tryCatch({
      if (k == 2) {
        # NOTE (correctif) : depuis R >= 4.6, t.test.formula() et
        # wilcox.test.formula() levent une erreur ("cannot use 'paired' in
        # formula method") des que l'argument `paired` est transmis a
        # l'interface formule x ~ g, meme lorsqu'il vaut FALSE. On separe
        # donc les deux groupes et on appelle la forme vectorielle x/y, qui a
        # toujours supporte `paired` et se comporte identiquement sur toutes
        # les versions de R.
        sp <- split(x, g)
        if (normal) {
          tt <- stats::t.test(x = sp[[1]], y = sp[[2]], var.equal = isTRUE(var_eq), paired = paired)
          list(test = if (isTRUE(var_eq)) "t de Student" else "t de Welch",
               stat = unname(tt$statistic), p = tt$p.value,
               ic_bas = tt$conf.int[1], ic_haut = tt$conf.int[2])
        } else {
          wt <- stats::wilcox.test(x = sp[[1]], y = sp[[2]], paired = paired, conf.int = TRUE, exact = FALSE)
          list(test = "Mann-Whitney", stat = unname(wt$statistic), p = wt$p.value,
               ic_bas = wt$conf.int[1], ic_haut = wt$conf.int[2])
        }
      } else {
        if (normal) {
          av <- summary(stats::aov(x ~ g))[[1]]
          list(test = "ANOVA", stat = av$`F value`[1], p = av$`Pr(>F)`[1],
               ic_bas = NA, ic_haut = NA)
        } else {
          kt <- stats::kruskal.test(x ~ g)
          list(test = "Kruskal-Wallis", stat = unname(kt$statistic), p = kt$p.value,
               ic_bas = NA, ic_haut = NA)
        }
      }
    }, error = function(e) NULL)
    if (is.null(res)) return(NULL)

    # --- Taille d'effet : indispensable, la p-value seule est insuffisante ----
    # d de Cohen (2 groupes) : 0.2 petit | 0.5 moyen | 0.8 grand
    # eta2 (k groupes)       : 0.01 petit | 0.06 moyen | 0.14 grand
    effet <- tryCatch({
      if (k == 2) {
        m <- tapply(x, g, mean); s <- tapply(x, g, stats::sd); n <- tapply(x, g, length)
        sp <- sqrt(((n[1] - 1) * s[1]^2 + (n[2] - 1) * s[2]^2) / (n[1] + n[2] - 2))
        unname((m[2] - m[1]) / sp)
      } else {
        av <- stats::aov(x ~ g); ss <- summary(av)[[1]]$`Sum Sq`
        ss[1] / sum(ss)
      }
    }, error = function(e) NA_real_)

    data.frame(
      variable      = num_var,
      groupe        = group_var,
      n             = length(x),
      k_groupes     = k,
      normalite     = normal,
      var_egales    = var_eq,
      test          = res$test,
      statistique   = round(res$stat, 4),
      p_value       = res$p,
      ic_95_bas     = round(res$ic_bas, 4),
      ic_95_haut    = round(res$ic_haut, 4),
      taille_effet  = round(effet, 4),
      mesure_effet  = if (k == 2) "d de Cohen" else "eta carre",
      row.names     = NULL
    )
  }

  # --- 14.3 Association entre deux variables qualitatives ---------------------
  test_categorical_association <- function(df, var, group_var) {
    tb <- table(df[[var]], df[[group_var]])
    if (any(dim(tb) < 2)) return(NULL)

    # Effectifs theoriques : condition de validite du Chi2
    attendus <- suppressWarnings(stats::chisq.test(tb)$expected)
    chi2_ok  <- all(attendus >= 5)

    res <- tryCatch({
      if (chi2_ok) {
        ct <- stats::chisq.test(tb)
        list(test = "Chi2 d'independance", stat = unname(ct$statistic), p = ct$p.value)
      } else {
        ft <- stats::fisher.test(tb, simulate.p.value = (prod(dim(tb)) > 20),
                                 B = 10000)
        list(test = "Fisher exact", stat = NA_real_, p = ft$p.value)
      }
    }, error = function(e) NULL)
    if (is.null(res)) return(NULL)

    # V de Cramer : intensite de l'association (0 = nulle, 1 = parfaite)
    n <- sum(tb)
    chi2 <- suppressWarnings(stats::chisq.test(tb)$statistic)
    v_cramer <- sqrt(as.numeric(chi2) / (n * (min(dim(tb)) - 1)))

    data.frame(
      variable = var, groupe = group_var, n = n,
      test = res$test, statistique = round(res$stat, 4), p_value = res$p,
      ic_95_bas = NA, ic_95_haut = NA,
      taille_effet = round(v_cramer, 4), mesure_effet = "V de Cramer",
      row.names = NULL
    )
  }

  # --- 14.4 Execution sur toutes les variables --------------------------------
  res_num <- do.call(rbind, lapply(NUM_VARS, function(v)
    test_numeric_by_group(data_final, v, GROUP_VARIABLE)))
  res_cat <- do.call(rbind, lapply(setdiff(CAT_VARS, GROUP_VARIABLE), function(v)
    test_categorical_association(data_final, v, GROUP_VARIABLE)))

  cols <- c("variable", "groupe", "n", "test", "statistique", "p_value",
            "ic_95_bas", "ic_95_haut", "taille_effet", "mesure_effet")
  tests_results <- rbind(
    if (!is.null(res_num)) res_num[, cols] else NULL,
    if (!is.null(res_cat)) res_cat[, cols] else NULL
  )

  if (!is.null(tests_results) && nrow(tests_results) > 0) {
    # --- CORRECTION DES COMPARAISONS MULTIPLES --------------------------------
    # Realiser 20 tests au seuil 5 % produit en moyenne 1 faux positif.
    # BH controle le taux de fausses decouvertes (FDR) : recommande en biologie.
    # Bonferroni controle le taux d'erreur par famille : plus conservateur.
    tests_results$p_ajustee <- stats::p.adjust(tests_results$p_value,
                                               method = P_ADJUST_METHOD)
    tests_results$p_value_f   <- format_p(tests_results$p_value)
    tests_results$p_ajustee_f <- format_p(tests_results$p_ajustee)
    tests_results$significatif <- ifelse(tests_results$p_ajustee < ALPHA, "Oui", "Non")
    tests_results$etoiles <- as.character(signif_stars(tests_results$p_ajustee))
    tests_results <- tests_results[order(tests_results$p_value), ]

    print(tests_results[, c("variable", "test", "statistique", "p_value_f",
                            "p_ajustee_f", "etoiles", "taille_effet",
                            "mesure_effet")], row.names = FALSE)
    save_table(tests_results, "14_tests_statistiques")
    log_msg("Tests realises : ", nrow(tests_results),
            " | significatifs apres correction ", P_ADJUST_METHOD, " : ",
            sum(tests_results$significatif == "Oui"))
  }

  # --- 14.5 Tests post-hoc (si plus de 2 groupes) -----------------------------
  # >>> OPTIONNEL : identifie QUELS groupes different entre eux.
  #   ANOVA significative        -> TukeyHSD(aov(y ~ groupe))
  #   Kruskal-Wallis significatif -> rstatix::dunn_test(y ~ groupe, p.adjust.method = "BH")
  #   Comparaisons de proportions -> pairwise.prop.test()
}


# ==============================================================================
# 15. ANALYSE DE CORRELATION
# ------------------------------------------------------------------------------
# OBJECTIF     : mesurer et visualiser les associations entre variables continues.
# DESCRIPTION  : matrice de correlation, p-values associees, heatmap.
# ENTREES      : data_final (variables numeriques).
# SORTIES      : matrice exportee + heatmap.
# METHODES     : Pearson (relation lineaire, variables normales) ou Spearman
#                (relation monotone, robuste aux extremes et aux rangs).
#
# RAPPEL : correlation n'est pas causalite. Une correlation elevee entre deux
# predicteurs (|r| > 0.8) signale une multicolinearite qui rendra les
# coefficients de regression instables (verifier le VIF en section 16).
# ==============================================================================

if (RUN_CORRELATION && length(NUM_VARS) >= 2) {
  section("15. Analyse de correlation")

  COR_METHOD <- "spearman"   # >>> A ADAPTER : "pearson" ou "spearman"

  mat_num <- data_final[, NUM_VARS, drop = FALSE]
  cor_mat <- stats::cor(mat_num, use = "pairwise.complete.obs", method = COR_METHOD)
  print(round(cor_mat, 3))
  save_table(data.frame(variable = rownames(cor_mat), round(cor_mat, 4)),
             "15_matrice_correlation")

  # --- Matrice des p-values ---------------------------------------------------
  cor_pvalues <- function(df, method = COR_METHOD) {
    n <- ncol(df); p <- matrix(NA, n, n, dimnames = list(names(df), names(df)))
    for (i in seq_len(n)) for (j in seq_len(n)) {
      if (i == j) { p[i, j] <- 0; next }
      p[i, j] <- tryCatch(
        stats::cor.test(df[[i]], df[[j]], method = method, exact = FALSE)$p.value,
        error = function(e) NA_real_)
    }
    p
  }
  cor_p <- cor_pvalues(mat_num)

  # --- Heatmap ----------------------------------------------------------------
  if (has_pkg(c("ggplot2", "tidyr"))) {
    df_cor <- as.data.frame(as.table(cor_mat))
    names(df_cor) <- c("var1", "var2", "r")
    df_cor$p <- as.vector(cor_p)
    df_cor$etiquette <- paste0(round(df_cor$r, 2), "\n",
                               ifelse(df_cor$p < ALPHA, as.character(signif_stars(df_cor$p)), ""))

    p_cor <- ggplot2::ggplot(df_cor, ggplot2::aes(var1, var2, fill = r)) +
      ggplot2::geom_tile(colour = "white") +
      ggplot2::geom_text(ggplot2::aes(label = etiquette), size = 3) +
      ggplot2::scale_fill_gradient2(low = PALETTE[1], mid = "white", high = PALETTE[2],
                                    midpoint = 0, limits = c(-1, 1)) +
      ggplot2::labs(title = paste0("Matrice de correlation (", COR_METHOD, ")"),
                    subtitle = "* p<0.05  ** p<0.01  *** p<0.001",
                    x = NULL, y = NULL, fill = "r", caption = CAPTION) +
      ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
    print(p_cor); save_plot(p_cor, "15_heatmap_correlation", width = 9, height = 8)
  }

  # --- Paires fortement correlees (alerte multicolinearite) -------------------
  paires <- which(abs(cor_mat) > 0.8 & upper.tri(cor_mat), arr.ind = TRUE)
  if (nrow(paires) > 0) {
    alerte <- data.frame(var1 = rownames(cor_mat)[paires[, 1]],
                         var2 = colnames(cor_mat)[paires[, 2]],
                         r = round(cor_mat[paires], 3))
    cat("\n>>> ALERTE multicolinearite (|r| > 0.8) :\n"); print(alerte, row.names = FALSE)
  }
}


# ==============================================================================
# 16. ANALYSE MULTIVARIEE (MODELES DE REGRESSION)
# ------------------------------------------------------------------------------
# OBJECTIF     : quantifier l'effet ajuste de chaque variable sur l'outcome.
# DESCRIPTION  : regression logistique (outcome binaire) ou lineaire (outcome
#                continu), avec diagnostic et selection de modele.
# ENTREES      : data_final, TARGET_VARIABLE.
# SORTIES      : modele, tableau des coefficients (OR / beta + IC 95 %).
# METHODES     : glm(family = binomial) / lm(), broom, step (AIC).
#
# DIFFERENCE FONDAMENTALE AVEC LA SECTION 18 :
#   Section 16 = INFERENCE   -> comprendre et quantifier les associations
#                               (modele ajuste sur TOUTES les donnees, OR, IC).
#   Section 18 = PREDICTION  -> mesurer la performance sur donnees non vues
#                               (separation train/test, validation croisee).
#   Ce sont deux objectifs distincts, a ne pas confondre dans un article.
# ==============================================================================

if (RUN_MULTIVARIATE && check_var(data_final, TARGET_VARIABLE)) {
  section("16. Analyse multivariee")

  y <- data_final[[TARGET_VARIABLE]]

  # Predicteurs = toutes les variables sauf la cible et les variables exclues
  PREDICTEURS <- setdiff(names(data_final),
                         c(TARGET_VARIABLE, EXCLUDE_FROM_MODEL,
                           TIME_VARIABLE, EVENT_VARIABLE, ID_VARIABLE))
  formule <- stats::as.formula(
    paste(TARGET_VARIABLE, "~", paste(PREDICTEURS, collapse = " + ")))
  cat("Modele ajuste :", deparse(formule), "\n")

  if (PROBLEM_TYPE == "classification" &&
      (is.factor(y) || length(unique(stats::na.omit(y))) == 2)) {

    # --- 16.1 REGRESSION LOGISTIQUE -------------------------------------------
    # Modele : logit(P(Y=1)) = b0 + b1*X1 + ... + bp*Xp
    # exp(bi) = Odds Ratio ajuste : effet de Xi a niveau constant des autres.
    if (!is.factor(y)) data_final[[TARGET_VARIABLE]] <- as.factor(y)

    modele_logit <- stats::glm(formule, data = data_final, family = stats::binomial)
    print(summary(modele_logit))

    # --- Odds ratios et intervalles de confiance ------------------------------
    or_table <- tryCatch({
      if (has_pkg("broom")) {
        tb <- broom::tidy(modele_logit, exponentiate = TRUE, conf.int = TRUE)
        names(tb)[names(tb) == "estimate"] <- "odds_ratio"
        as.data.frame(tb)
      } else {
        ci <- suppressMessages(stats::confint(modele_logit))
        data.frame(term = names(stats::coef(modele_logit)),
                   odds_ratio = exp(stats::coef(modele_logit)),
                   conf.low = exp(ci[, 1]), conf.high = exp(ci[, 2]),
                   p.value = summary(modele_logit)$coefficients[, 4],
                   row.names = NULL)
      }
    }, error = function(e) NULL)

    if (!is.null(or_table)) {
      or_table$interpretation <- ifelse(
        or_table$p.value >= ALPHA, "Non significatif",
        ifelse(or_table$odds_ratio > 1, "Facteur de risque", "Facteur protecteur"))
      or_table$p_formatee <- format_p(or_table$p.value)
      print(or_table, row.names = FALSE)
      save_table(or_table, "16_odds_ratios")

      # --- Forest plot des odds ratios ----------------------------------------
      # Representation standard en epidemiologie : OR + IC 95 %, echelle log.
      fp <- or_table[or_table$term != "(Intercept)", ]
      fp <- fp[is.finite(fp$conf.low) & is.finite(fp$conf.high), ]
      if (nrow(fp) > 0 && has_pkg("ggplot2")) {
        p_forest <- ggplot2::ggplot(fp, ggplot2::aes(x = odds_ratio,
                                                     y = stats::reorder(term, odds_ratio))) +
          ggplot2::geom_vline(xintercept = 1, linetype = "dashed", colour = "grey40") +
          # geom_errorbarh() est deprecie depuis ggplot2 4.0 : on utilise
          # geom_errorbar(orientation = "y") a la place (equivalent horizontal).
          ggplot2::geom_errorbar(ggplot2::aes(xmin = conf.low, xmax = conf.high),
                                 orientation = "y", width = .2, colour = PALETTE[1]) +
          ggplot2::geom_point(ggplot2::aes(colour = interpretation), size = 3) +
          ggplot2::scale_x_log10() +
          ggplot2::scale_colour_manual(values = c("Facteur de risque" = PALETTE[2],
                                                  "Facteur protecteur" = PALETTE[3],
                                                  "Non significatif" = "grey55")) +
          ggplot2::labs(title = "Odds ratios ajustes (regression logistique)",
                        subtitle = "Echelle logarithmique | IC 95 % | OR = 1 : absence d'effet",
                        x = "Odds Ratio (IC 95 %)", y = NULL, colour = NULL,
                        caption = CAPTION)
        print(p_forest); save_plot(p_forest, "16_forest_plot_OR", height = 7)
      }
    }

    # --- 16.2 Selection de modele --------------------------------------------
    # La formation retirait les variables une par une avec update().
    # step() automatise cette demarche par minimisation de l'AIC (bidirectionnel).
    # AVERTISSEMENT : la selection automatique biaise les p-values et les IC.
    # En recherche clinique, on privilegie un modele defini A PRIORI sur des
    # arguments biologiques ; la selection pas a pas reste exploratoire.
    modele_final <- tryCatch(
      stats::step(modele_logit, direction = "both", trace = 0),
      error = function(e) modele_logit)
    cat("\n--- Modele apres selection AIC ---\n")
    print(summary(modele_final))
    cat("AIC complet :", stats::AIC(modele_logit),
        "| AIC reduit :", stats::AIC(modele_final), "\n")

    # --- 16.3 Diagnostic du modele -------------------------------------------
    # Multicolinearite : VIF > 5 (voire > 10) = probleme d'instabilite.
    if (has_pkg("car")) {
      vif <- tryCatch(car::vif(modele_final), error = function(e) NULL)
      if (!is.null(vif)) { cat("\n--- VIF (multicolinearite) ---\n"); print(round(as.data.frame(vif), 3)) }
    }
    # Adequation du modele : test de Hosmer-Lemeshow (H0 = bon ajustement)
    if (has_pkg("performance")) {
      print(tryCatch(performance::performance_hosmer(modele_final),
                     error = function(e) "Test de Hosmer-Lemeshow indisponible"))
    }
    # Pseudo R2 de McFadden : 0.2-0.4 indique un ajustement satisfaisant
    pseudo_r2 <- 1 - (modele_final$deviance / modele_final$null.deviance)
    cat("Pseudo R2 de McFadden :", round(pseudo_r2, 4), "\n")

    modele_inference <- modele_final

  } else if (PROBLEM_TYPE == "regression" && is.numeric(y)) {

    # --- 16.4 REGRESSION LINEAIRE MULTIPLE ------------------------------------
    modele_lm <- stats::lm(formule, data = data_final)
    print(summary(modele_lm))

    coef_table <- tryCatch(as.data.frame(broom::tidy(modele_lm, conf.int = TRUE)),
                           error = function(e) NULL)
    if (!is.null(coef_table)) {
      coef_table$p_formatee <- format_p(coef_table$p.value)
      print(coef_table, row.names = FALSE)
      save_table(coef_table, "16_coefficients_regression")
    }

    # --- Diagnostic des residus ----------------------------------------------
    # Les 4 graphiques verifient : linearite, normalite des residus,
    # homoscedasticite, points influents (distance de Cook).
    if (isTRUE(SAVE_FIGURES)) {
      grDevices::png(file.path(DIRS$figures, "16_diagnostic_residus.png"),
                     width = FIG_WIDTH * FIG_DPI, height = FIG_HEIGHT * FIG_DPI,
                     res = FIG_DPI)
      graphics::par(mfrow = c(2, 2)); plot(modele_lm); graphics::par(mfrow = c(1, 1))
      grDevices::dev.off()
    } else {
      graphics::par(mfrow = c(2, 2)); plot(modele_lm); graphics::par(mfrow = c(1, 1))
    }

    modele_inference <- modele_lm
  }
}


# ==============================================================================
# 17. REDUCTION DIMENSIONNELLE ET CLUSTERING
# ------------------------------------------------------------------------------
# OBJECTIF     : explorer la structure globale des donnees sans supervision.
# DESCRIPTION  : ACP (PCA) puis classification non supervisee (k-means, CAH).
# ENTREES      : data_final (variables numeriques).
# SORTIES      : coordonnees des individus, variance expliquee, groupes.
# METHODES     : prcomp (SVD), kmeans, hclust.
#
# POINT CRITIQUE : les variables DOIVENT etre centrees-reduites (scale. = TRUE)
# lorsqu'elles n'ont pas la meme unite. Sinon la variable ayant la plus grande
# variance (ex. le cholesterol en mg/dL) domine artificiellement les axes.
# ==============================================================================

if (RUN_DIMRED && length(NUM_VARS) >= 3) {
  section("17. Reduction dimensionnelle et clustering")

  mat_pca <- data_final[, NUM_VARS, drop = FALSE]
  idx_pca <- which(stats::complete.cases(mat_pca))   # indices des lignes completes
  mat_pca <- mat_pca[idx_pca, , drop = FALSE]

  # CORRECTIF : une colonne constante (variance nulle) fait planter
  # prcomp(scale. = TRUE) ("impossible de standardiser une constante/une colonne
  # nulle") et scale() la transforme silencieusement en NaN, ce qui fait ensuite
  # echouer kmeans() avec un message cryptique ("NA/NaN/Inf dans un appel a une
  # fonction externe") qui ne pointe vers aucune cause identifiable. On retire ces
  # colonnes en amont, avec un message explicite, plutot que de planter plus loin.
  var_nulle <- vapply(mat_pca, function(v) { s <- stats::var(v); !is.na(s) && s == 0 },
                      logical(1))
  if (any(var_nulle)) {
    log_msg("Colonne(s) constante(s) retiree(s) avant ACP/k-means (variance nulle) : ",
            paste(names(var_nulle)[var_nulle], collapse = ", "))
    mat_pca <- mat_pca[, !var_nulle, drop = FALSE]
  }

  # --- 17.1 Analyse en composantes principales --------------------------------
  pca <- stats::prcomp(mat_pca, center = TRUE, scale. = TRUE)
  var_exp <- (pca$sdev^2) / sum(pca$sdev^2)

  variance_table <- data.frame(
    composante        = paste0("PC", seq_along(var_exp)),
    variance_pct      = round(var_exp * 100, 2),
    variance_cumulee  = round(cumsum(var_exp) * 100, 2)
  )
  print(utils::head(variance_table, 10), row.names = FALSE)
  save_table(variance_table, "17_pca_variance_expliquee")

  # --- Eboulis des valeurs propres (scree plot) -------------------------------
  # Regle de Kaiser : conserver les composantes de valeur propre > 1
  # (soit une variance expliquee superieure a 100/p %).
  p_scree <- ggplot2::ggplot(utils::head(variance_table, 10),
                             ggplot2::aes(x = stats::reorder(composante, -variance_pct),
                                          y = variance_pct)) +
    ggplot2::geom_col(fill = PALETTE[1]) +
    ggplot2::geom_line(ggplot2::aes(y = variance_cumulee, group = 1), colour = PALETTE[2]) +
    ggplot2::geom_point(ggplot2::aes(y = variance_cumulee), colour = PALETTE[2]) +
    ggplot2::geom_hline(yintercept = 100 / length(NUM_VARS), linetype = "dashed",
                        colour = "grey40") +
    ggplot2::labs(title = "Eboulis des valeurs propres",
                  subtitle = "Barres : variance par axe | Ligne : variance cumulee",
                  x = NULL, y = "% de variance", caption = CAPTION)
  print(p_scree); save_plot(p_scree, "17_pca_scree")

  # --- Projection des individus sur le plan factoriel -------------------------
  scores <- as.data.frame(pca$x[, 1:2, drop = FALSE])
  names(scores) <- c("PC1", "PC2")
  if (check_var(data_final, GROUP_VARIABLE)) {
    scores$groupe <- data_final[[GROUP_VARIABLE]][idx_pca]
  } else scores$groupe <- "Ensemble"

  p_pca <- ggplot2::ggplot(scores, ggplot2::aes(PC1, PC2, colour = groupe)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey80") +
    ggplot2::geom_vline(xintercept = 0, colour = "grey80") +
    ggplot2::geom_point(alpha = .75, size = 2.2) +
    ggplot2::stat_ellipse(level = .95, linewidth = .9) +   # ellipse de confiance 95 %
    ggplot2::scale_colour_manual(values = PALETTE) +
    ggplot2::labs(title = "Analyse en composantes principales",
                  subtitle = "Ellipses de confiance a 95 % par groupe",
                  x = paste0("PC1 (", round(var_exp[1] * 100, 1), " %)"),
                  y = paste0("PC2 (", round(var_exp[2] * 100, 1), " %)"),
                  colour = GROUP_VARIABLE, caption = CAPTION)
  print(p_pca); save_plot(p_pca, "17_pca_individus")

  # --- Cercle des correlations (contribution des variables) -------------------
  loadings <- as.data.frame(pca$rotation[, 1:2, drop = FALSE])
  loadings$variable <- rownames(loadings)
  names(loadings)[1:2] <- c("PC1", "PC2")
  p_load <- ggplot2::ggplot(loadings) +
    ggplot2::geom_segment(ggplot2::aes(x = 0, y = 0, xend = PC1, yend = PC2),
                          arrow = ggplot2::arrow(length = ggplot2::unit(.2, "cm")),
                          colour = PALETTE[1]) +
    ggplot2::geom_text(ggplot2::aes(PC1, PC2, label = variable), vjust = -.6, size = 3.4) +
    ggplot2::labs(title = "Contribution des variables aux deux premiers axes",
                  x = "PC1", y = "PC2", caption = CAPTION)
  print(p_load); save_plot(p_load, "17_pca_variables")

  # --- 17.2 Classification non supervisee (k-means) ---------------------------
  # >>> A ADAPTER : le nombre de groupes k doit etre justifie (methode du coude,
  #     silhouette, ou hypothese biologique a priori).
  K_CLUSTERS <- 3
  mat_scaled <- scale(mat_pca)

  # Methode du coude : inertie intra-classe en fonction de k
  inertie <- vapply(1:8, function(k)
    stats::kmeans(mat_scaled, centers = k, nstart = 25)$tot.withinss, numeric(1))
  p_elbow <- ggplot2::ggplot(data.frame(k = 1:8, inertie = inertie),
                             ggplot2::aes(k, inertie)) +
    ggplot2::geom_line(colour = PALETTE[1]) + ggplot2::geom_point(size = 2.5) +
    ggplot2::scale_x_continuous(breaks = 1:8) +
    ggplot2::labs(title = "Methode du coude : choix du nombre de clusters",
                  x = "Nombre de clusters (k)", y = "Inertie intra-classe",
                  caption = CAPTION)
  print(p_elbow); save_plot(p_elbow, "17_kmeans_coude")

  set.seed(SEED)
  km <- stats::kmeans(mat_scaled, centers = K_CLUSTERS, nstart = 25)
  scores$cluster <- factor(km$cluster)

  p_km <- ggplot2::ggplot(scores, ggplot2::aes(PC1, PC2, colour = cluster)) +
    ggplot2::geom_point(alpha = .8, size = 2.2) +
    ggplot2::stat_ellipse(level = .95) +
    ggplot2::scale_colour_manual(values = PALETTE) +
    ggplot2::labs(title = paste0("Classification k-means (k = ", K_CLUSTERS, ")"),
                  subtitle = "Projection sur le plan factoriel de l'ACP", caption = CAPTION)
  print(p_km); save_plot(p_km, "17_kmeans_clusters")

  # Concordance entre clusters non supervises et groupes connus
  if (check_var(data_final, GROUP_VARIABLE)) {
    cat("\n--- Clusters vs groupe reel ---\n")
    print(table(cluster = scores$cluster, groupe = scores$groupe))
  }

  # --- 17.3 Classification ascendante hierarchique ----------------------------
  # >>> OPTIONNEL : methode de Ward, distance euclidienne.
  # d <- dist(mat_scaled, method = "euclidean")
  # cah <- hclust(d, method = "ward.D2")
  # plot(cah, labels = FALSE, main = "Dendrogramme (Ward)")
  # rect.hclust(cah, k = K_CLUSTERS, border = PALETTE[1:K_CLUSTERS])
  # groupes_cah <- cutree(cah, k = K_CLUSTERS)
}


# ==============================================================================
# 18. MACHINE LEARNING MODULAIRE
# ------------------------------------------------------------------------------
# OBJECTIF     : entrainer et comparer des modeles predictifs de facon rigoureuse.
# DESCRIPTION  : partition stratifiee, pretraitement dans le pipeline, validation
#                croisee, entrainement, prediction.
# ENTREES      : data_final, TARGET_VARIABLE, ML_METHOD.
# SORTIES      : modele entraine, predictions sur le jeu de test.
# METHODES     : caret (interface unifiee pour des dizaines d'algorithmes).
#
# REGLES METHODOLOGIQUES A NE JAMAIS ENFREINDRE :
#   1. Le jeu de TEST ne doit servir QU'UNE FOIS, a la toute fin.
#   2. Le pretraitement (centrage, reduction, imputation) s'apprend sur le TRAIN
#      et s'applique au TEST -> sinon fuite de donnees (data leakage) et
#      performances artificiellement gonflees.
#   3. La partition doit etre STRATIFIEE sur l'outcome (caret::createDataPartition
#      le fait par defaut), pour conserver la prevalence dans les deux jeux.
#   4. La selection des variables se fait DANS la validation croisee, pas avant.
# ==============================================================================

if (RUN_ML && check_var(data_final, TARGET_VARIABLE) && has_pkg("caret")) {
  section("18. Machine Learning")

  ml_data <- data_final[stats::complete.cases(data_final), , drop = FALSE]
  ml_data <- ml_data[, setdiff(names(ml_data), EXCLUDE_FROM_MODEL), drop = FALSE]
  y_ml <- ml_data[[TARGET_VARIABLE]]

  # --- 18.1 Preparation de la cible -------------------------------------------
  if (PROBLEM_TYPE == "classification") {
    if (!is.factor(y_ml)) y_ml <- as.factor(y_ml)
    # caret exige des noms de modalites valides comme noms d'objets R
    levels(y_ml) <- make.names(levels(y_ml))
    ml_data[[TARGET_VARIABLE]] <- y_ml
    # >>> A ADAPTER : la classe d'interet clinique (maladie/evenement/echec).
    # Par defaut, la 2e modalite dans l'ordre (typiquement alphabetique) est
    # retenue -- un choix arbitraire qui peut tomber du mauvais cote (ex. pour
    # "Death"/"Survival", la 2e modalite alphabetique est "Survival", pas
    # "Death"). Fixez CLASSE_POSITIVE explicitement ci-dessous des que la
    # variable cible n'a pas ete verifiee : toute la section 19 (sensibilite,
    # specificite, sens de la courbe ROC/AUC) en depend.
    CLASSE_POSITIVE <- levels(y_ml)[2]   # >>> A ADAPTER : classe d'interet clinique
    log_msg("Classes : ", paste(levels(y_ml), collapse = " / "),
            " | classe positive (par defaut, a verifier) : ", CLASSE_POSITIVE)
  }

  # --- 18.2 Partition train / test (stratifiee) -------------------------------
  set.seed(SEED)
  idx_train <- caret::createDataPartition(ml_data[[TARGET_VARIABLE]],
                                          p = TRAIN_RATIO, list = FALSE)
  train_set <- ml_data[idx_train, , drop = FALSE]
  test_set  <- ml_data[-idx_train, , drop = FALSE]
  log_msg("Train : ", nrow(train_set), " | Test : ", nrow(test_set))

  # Verification de la prevalence dans les deux jeux
  if (PROBLEM_TYPE == "classification") {
    cat("\nPrevalence train :\n"); print(round(prop.table(table(train_set[[TARGET_VARIABLE]])), 3))
    cat("Prevalence test  :\n");   print(round(prop.table(table(test_set[[TARGET_VARIABLE]])), 3))
  }

  # --- 18.3 Strategie de validation croisee -----------------------------------
  ctrl <- caret::trainControl(
    method          = if (CV_REPEATS > 1) "repeatedcv" else "cv",
    number          = CV_FOLDS,
    repeats         = CV_REPEATS,
    classProbs      = (PROBLEM_TYPE == "classification"),
    summaryFunction = if (PROBLEM_TYPE == "classification")
                        caret::twoClassSummary else caret::defaultSummary,
    savePredictions = "final",
    verboseIter     = FALSE
    # sampling = "down"  # >>> OPTIONNEL : classes desequilibrees (down/up/smote)
  )

  # --- 18.4 Correspondance ML_METHOD -> algorithme caret ----------------------
  method_map <- list(
    logistic      = list(method = "glm",       family = "binomial",
                         pkg = NULL),
    linear        = list(method = "lm",        family = NULL, pkg = NULL),
    random_forest = list(method = "rf",        family = NULL, pkg = "randomForest"),
    svm           = list(method = "svmRadial", family = NULL, pkg = "kernlab"),
    knn           = list(method = "knn",       family = NULL, pkg = NULL),
    xgboost       = list(method = "xgbTree",   family = NULL, pkg = "xgboost")
  )
  spec <- method_map[[ML_METHOD]]
  if (is.null(spec)) stop("ML_METHOD non reconnu : ", ML_METHOD)
  if (!is.null(spec$pkg)) ensure_packages(spec$pkg, load = FALSE)

  metrique <- if (PROBLEM_TYPE == "classification") "ROC" else "RMSE"
  formule_ml <- stats::as.formula(paste(TARGET_VARIABLE, "~ ."))

  # --- 18.5 Entrainement ------------------------------------------------------
  # preProcess est applique DANS chaque pli de validation croisee : c'est ce qui
  # garantit l'absence de fuite de donnees.
  #   "center","scale" : standardisation | "nzv" : retrait quasi-constantes
  #   "corr"           : retrait des variables trop correlees
  #   "knnImpute"      : imputation par plus proches voisins
  set.seed(SEED)
  ml_model <- tryCatch({
    args <- list(formule_ml, data = train_set, method = spec$method,
                 trControl = ctrl, metric = metrique,
                 preProcess = c("center", "scale", "nzv"),
                 tuneLength = 5)
    if (!is.null(spec$family)) args$family <- spec$family
    do.call(caret::train, args)
  }, error = function(e) { log_msg("Echec entrainement : ", e$message); NULL })

  if (!is.null(ml_model)) {
    print(ml_model)
    if (!is.null(ml_model$bestTune)) { cat("\nHyperparametres retenus :\n"); print(ml_model$bestTune) }

    # --- 18.6 Predictions sur le jeu de test ---------------------------------
    if (PROBLEM_TYPE == "classification") {
      pred_prob  <- stats::predict(ml_model, newdata = test_set, type = "prob")
      # Le seuil de 0.5 n'est pas toujours optimal : en depistage on abaisse le
      # seuil pour privilegier la sensibilite (moins de faux negatifs).
      pred_class <- factor(
        ifelse(pred_prob[[CLASSE_POSITIVE]] > CLASS_THRESHOLD,
               CLASSE_POSITIVE, setdiff(levels(y_ml), CLASSE_POSITIVE)),
        levels = levels(y_ml))
      predictions <- data.frame(observe = test_set[[TARGET_VARIABLE]],
                                predit = pred_class,
                                probabilite = pred_prob[[CLASSE_POSITIVE]])
    } else {
      pred_val <- stats::predict(ml_model, newdata = test_set)
      predictions <- data.frame(observe = test_set[[TARGET_VARIABLE]], predit = pred_val)
    }

    utils::write.csv(predictions,
                     file.path(DIRS$predictions, paste0("predictions_", ML_METHOD, ".csv")),
                     row.names = FALSE)
    saveRDS(ml_model, file.path(DIRS$models, paste0("modele_", ML_METHOD, ".rds")))
    log_msg("Modele et predictions sauvegardes")

    # --- 18.7 Importance des variables ---------------------------------------
    imp <- tryCatch(caret::varImp(ml_model), error = function(e) NULL)
    if (!is.null(imp)) {
      df_imp <- imp$importance
      df_imp$variable <- rownames(df_imp)
      names(df_imp)[1] <- "importance"
      df_imp <- utils::head(df_imp[order(-df_imp$importance), ], 20)
      p_imp <- ggplot2::ggplot(df_imp, ggplot2::aes(x = importance,
                                                    y = stats::reorder(variable, importance))) +
        ggplot2::geom_col(fill = PALETTE[1]) +
        ggplot2::labs(title = "Importance des variables",
                      subtitle = paste("Modele :", ML_METHOD),
                      x = "Importance relative", y = NULL, caption = CAPTION)
      print(p_imp); save_plot(p_imp, "18_importance_variables")
      save_table(df_imp, "18_importance_variables")
    }
  }

  # --- 18.8 COMPARAISON DE PLUSIEURS ALGORITHMES ------------------------------
  # >>> OPTIONNEL : decommentez pour comparer les modeles entre eux.
  #     resamples() compare les performances sur les MEMES plis de validation
  #     croisee, ce qui rend la comparaison statistiquement valide.
  # methodes <- c("glm", "rf", "knn")
  # modeles <- lapply(methodes, function(m) {
  #   set.seed(SEED)
  #   caret::train(formule_ml, data = train_set, method = m,
  #                trControl = ctrl, metric = metrique,
  #                preProcess = c("center", "scale"))
  # })
  # names(modeles) <- methodes
  # comparaison <- caret::resamples(modeles)
  # summary(comparaison); dotplot(comparaison)
}


# ==============================================================================
# 19. EVALUATION DES MODELES
# ------------------------------------------------------------------------------
# OBJECTIF     : quantifier la performance predictive sur des donnees non vues.
# DESCRIPTION  : metriques adaptees au type de probleme.
# ENTREES      : predictions (section 18).
# SORTIES      : tableau de metriques exporte.
# METHODES     : caret::confusionMatrix, pROC, metriques de regression.
#
# CLASSIFICATION - definitions (VP/VN/FP/FN) :
#   Accuracy    = (VP+VN)/N        proportion de bonnes decisions
#                 ATTENTION : trompeuse si les classes sont desequilibrees.
#   Sensibilite = VP/(VP+FN)       capacite a detecter les malades (rappel)
#   Specificite = VN/(VN+FP)       capacite a ecarter les non-malades
#   Precision   = VP/(VP+FP)       valeur predictive positive
#   F1          = moyenne harmonique precision/rappel
#   AUC         = probabilite qu'un malade tire au hasard ait un score superieur
#                 a un non-malade. 0.5 = hasard | >0.8 = bon | >0.9 = excellent
#   Kappa       = accord corrige du hasard
#
# REGRESSION :
#   RMSE = erreur quadratique moyenne (meme unite que Y, penalise les grosses erreurs)
#   MAE  = erreur absolue moyenne (plus robuste aux extremes)
#   R2   = part de variance expliquee
# ==============================================================================

if (RUN_ML && exists("predictions") && exists("ml_model") && !is.null(ml_model)) {
  section("19. Evaluation des modeles")

  if (PROBLEM_TYPE == "classification") {

    cm <- caret::confusionMatrix(predictions$predit, predictions$observe,
                                 positive = CLASSE_POSITIVE)
    print(cm)

    auc_val <- NA_real_
    if (has_pkg("pROC")) {
      # CORRECTIF : `levels` doit etre c(controle, cas) = c(negatif, CLASSE_POSITIVE),
      # PAS levels(predictions$observe) (l'ordre alphabetique du facteur). Tant que
      # CLASSE_POSITIVE reste le defaut (2e niveau alphabetique, ligne 18.1), les deux
      # coincident par hasard et tout semble correct -- mais des que CLASSE_POSITIVE est
      # personnalise (ce que le commentaire ">>> A ADAPTER" invite justement a faire) sur
      # une cible ou la classe positive N'EST PAS la 2e alphabetiquement, l'ancienne ligne
      # inversait silencieusement l'AUC (ex. 0.85 rapporte comme 0.15) sans aucune erreur.
      classe_negative <- setdiff(levels(predictions$observe), CLASSE_POSITIVE)
      roc_obj <- pROC::roc(response = predictions$observe,
                           predictor = predictions$probabilite,
                           levels = c(classe_negative, CLASSE_POSITIVE),
                           direction = "<", quiet = TRUE)
      auc_val <- as.numeric(pROC::auc(roc_obj))
      auc_ci  <- as.numeric(pROC::ci.auc(roc_obj))
      cat("\nAUC =", round(auc_val, 4),
          " IC 95 % [", round(auc_ci[1], 4), ";", round(auc_ci[3], 4), "]\n")
    }

    metriques <- data.frame(
      metrique = c("Accuracy", "Kappa", "Sensibilite", "Specificite",
                   "Precision (VPP)", "VPN", "F1", "Balanced Accuracy", "AUC"),
      valeur = round(c(
        cm$overall["Accuracy"], cm$overall["Kappa"],
        cm$byClass["Sensitivity"], cm$byClass["Specificity"],
        cm$byClass["Pos Pred Value"], cm$byClass["Neg Pred Value"],
        cm$byClass["F1"], cm$byClass["Balanced Accuracy"], auc_val), 4),
      row.names = NULL)
    print(metriques, row.names = FALSE)
    save_table(metriques, paste0("19_metriques_", ML_METHOD))
    save_table(as.data.frame(cm$table), paste0("19_matrice_confusion_", ML_METHOD))

  } else if (PROBLEM_TYPE == "regression") {

    obs <- as.numeric(predictions$observe); pred <- as.numeric(predictions$predit)
    rmse <- sqrt(mean((obs - pred)^2))
    mae  <- mean(abs(obs - pred))
    r2   <- 1 - sum((obs - pred)^2) / sum((obs - mean(obs))^2)
    # CORRECTIF : le MAPE divise par la valeur observee -- une seule observation a 0
    # (delta, biomarqueur au niveau de base, frequent en biologie) transformait
    # silencieusement TOUT le MAPE en Inf, sans le moindre avertissement. On exclut
    # ces observations du calcul et on avertit plutot que de renvoyer Inf sans le dire.
    idx_non_nul <- which(obs != 0)
    if (length(idx_non_nul) < length(obs)) {
      log_msg("MAPE : ", length(obs) - length(idx_non_nul),
              " observation(s) avec valeur observee = 0 exclue(s) (division par zero indefinie).")
    }
    mape <- if (length(idx_non_nul) > 0) {
      mean(abs((obs[idx_non_nul] - pred[idx_non_nul]) / obs[idx_non_nul])) * 100
    } else {
      NA_real_
    }

    metriques <- data.frame(
      metrique = c("RMSE", "MAE", "R2", "MAPE (%)"),
      valeur   = round(c(rmse, mae, r2, mape), 4))
    print(metriques, row.names = FALSE)
    save_table(metriques, paste0("19_metriques_", ML_METHOD))
  }
}


# ==============================================================================
# 20. VISUALISATION DES PERFORMANCES
# ------------------------------------------------------------------------------
# OBJECTIF     : representer graphiquement la qualite du modele.
# DESCRIPTION  : courbe ROC, matrice de confusion, calibration (classification) ;
#                observe vs predit et residus (regression).
# ENTREES      : predictions, ml_model.
# SORTIES      : figures.
# METHODES     : pROC, ggplot2.
# ==============================================================================

if (RUN_ML && exists("predictions") && exists("ml_model") && !is.null(ml_model)) {
  section("20. Visualisation des performances")

  if (PROBLEM_TYPE == "classification" && has_pkg("pROC")) {

    # --- 20.1 Courbe ROC ------------------------------------------------------
    # Elle represente la sensibilite en fonction de (1 - specificite) pour tous
    # les seuils possibles. La diagonale correspond au hasard.
    df_roc <- data.frame(
      fpr = 1 - roc_obj$specificities,   # taux de faux positifs
      tpr = roc_obj$sensitivities)       # taux de vrais positifs
    df_roc <- df_roc[order(df_roc$fpr), ]

    p_roc <- ggplot2::ggplot(df_roc, ggplot2::aes(fpr, tpr)) +
      ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey50") +
      ggplot2::geom_line(colour = PALETTE[1], linewidth = 1.3) +
      ggplot2::geom_area(fill = PALETTE[1], alpha = .12) +
      ggplot2::annotate("text", x = .65, y = .18,
                        label = paste0("AUC = ", round(auc_val, 3)),
                        size = 5.5, fontface = "bold", colour = PALETTE[1]) +
      ggplot2::coord_equal() +
      ggplot2::labs(title = "Courbe ROC",
                    subtitle = paste("Modele :", ML_METHOD, "| jeu de test"),
                    x = "Taux de faux positifs (1 - specificite)",
                    y = "Taux de vrais positifs (sensibilite)", caption = CAPTION)
    print(p_roc); save_plot(p_roc, paste0("20_courbe_roc_", ML_METHOD), width = 7, height = 7)

    # --- 20.2 Matrice de confusion illustree ---------------------------------
    df_cm <- as.data.frame(cm$table)
    names(df_cm) <- c("Prediction", "Observation", "Effectif")
    p_cm <- ggplot2::ggplot(df_cm, ggplot2::aes(Observation, Prediction, fill = Effectif)) +
      ggplot2::geom_tile(colour = "white") +
      ggplot2::geom_text(ggplot2::aes(label = Effectif), size = 7, fontface = "bold") +
      ggplot2::scale_fill_gradient(low = "white", high = PALETTE[1]) +
      ggplot2::labs(title = "Matrice de confusion",
                    subtitle = paste0("Accuracy = ", round(cm$overall["Accuracy"], 3)),
                    caption = CAPTION)
    print(p_cm); save_plot(p_cm, paste0("20_matrice_confusion_", ML_METHOD), width = 7, height = 6)

    # --- 20.3 Distribution des probabilites predites -------------------------
    # Un bon modele separe nettement les deux distributions.
    p_prob <- ggplot2::ggplot(predictions,
                              ggplot2::aes(x = probabilite, fill = observe)) +
      ggplot2::geom_density(alpha = .5) +
      ggplot2::geom_vline(xintercept = CLASS_THRESHOLD, linetype = "dashed") +
      ggplot2::scale_fill_manual(values = PALETTE) +
      ggplot2::labs(title = "Distribution des probabilites predites",
                    subtitle = paste("Trait vertical = seuil de decision", CLASS_THRESHOLD),
                    x = "Probabilite predite", y = "Densite", fill = "Classe reelle",
                    caption = CAPTION)
    print(p_prob); save_plot(p_prob, "20_distribution_probabilites")

  } else if (PROBLEM_TYPE == "regression") {

    predictions$residu <- as.numeric(predictions$observe) - as.numeric(predictions$predit)

    p_obs <- ggplot2::ggplot(predictions, ggplot2::aes(x = predit, y = observe)) +
      ggplot2::geom_point(alpha = .65, colour = PALETTE[1]) +
      ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = PALETTE[2]) +
      ggplot2::labs(title = "Valeurs observees vs predites",
                    subtitle = "La diagonale represente la prediction parfaite",
                    caption = CAPTION)

    p_res <- ggplot2::ggplot(predictions, ggplot2::aes(x = predit, y = residu)) +
      ggplot2::geom_point(alpha = .65, colour = PALETTE[1]) +
      ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = PALETTE[2]) +
      ggplot2::geom_smooth(method = "loess", formula = y ~ x, se = FALSE, colour = PALETTE[3]) +
      ggplot2::labs(title = "Residus vs valeurs predites",
                    subtitle = "Une structure visible indique un defaut du modele",
                    caption = CAPTION)

    if (has_pkg("patchwork")) {
      p_perf <- p_obs + p_res
      print(p_perf); save_plot(p_perf, "20_performances_regression", width = 13, height = 6)
    }
  }
}


# ==============================================================================
# 21. ANALYSE DE SURVIE
# ------------------------------------------------------------------------------
# OBJECTIF     : analyser un delai de survenue d'evenement avec censure.
# DESCRIPTION  : Kaplan-Meier, test du log-rank, modele de Cox.
# ENTREES      : TIME_VARIABLE (delai), EVENT_VARIABLE (0 = censure, 1 = evenement).
# SORTIES      : courbes de survie, medianes, hazard ratios.
# METHODES     : survival + survminer.
#
# NOTIONS CLES :
#   Censure a droite : le sujet n'a pas connu l'evenement a la fin du suivi
#                      (perdu de vue, etude terminee). Son information partielle
#                      est conservee : c'est tout l'interet de l'analyse de survie.
#   HR (hazard ratio) : rapport des risques instantanes.
#                      HR > 1 = risque augmente | HR < 1 = effet protecteur.
#   Hypothese des risques proportionnels : le HR est constant dans le temps.
#                      A VERIFIER systematiquement (cox.zph).
# ==============================================================================

if (RUN_SURVIVAL && has_pkg("survival") &&
    check_var(data_final, TIME_VARIABLE) && check_var(data_final, EVENT_VARIABLE)) {
  section("21. Analyse de survie")

  surv_data <- data_final
  # L'evenement doit etre code 0/1 (0 = censure, 1 = evenement observe)
  if (is.factor(surv_data[[EVENT_VARIABLE]])) {
    surv_data[[EVENT_VARIABLE]] <- as.numeric(surv_data[[EVENT_VARIABLE]]) - 1
  }

  surv_obj <- survival::Surv(time  = surv_data[[TIME_VARIABLE]],
                             event = surv_data[[EVENT_VARIABLE]])

  # --- 21.1 Kaplan-Meier ------------------------------------------------------
  formule_km <- stats::as.formula(paste("surv_obj ~", GROUP_VARIABLE))
  km_fit <- survival::survfit(formule_km, data = surv_data)
  print(km_fit)
  cat("\n--- Survie mediane par groupe ---\n")
  print(summary(km_fit)$table)

  # --- 21.2 Test du log-rank --------------------------------------------------
  # H0 : les courbes de survie des groupes sont identiques.
  logrank <- survival::survdiff(formule_km, data = surv_data)
  print(logrank)
  p_logrank <- 1 - stats::pchisq(logrank$chisq, df = length(logrank$n) - 1)
  cat("p (log-rank) =", format_p(p_logrank), "\n")

  # --- 21.3 Courbes de survie -------------------------------------------------
  if (has_pkg("survminer")) {
    p_km <- survminer::ggsurvplot(
      km_fit, data = surv_data,
      pval = TRUE,                 # p du log-rank affichee
      conf.int = TRUE,             # intervalles de confiance
      risk.table = TRUE,           # table des sujets a risque (exigee en publication)
      risk.table.height = .28,
      palette = PALETTE[1:max(2, length(km_fit$strata %||% 2))],
      xlab = "Temps de suivi", ylab = "Probabilite de survie",
      title = "Courbes de survie de Kaplan-Meier",
      legend.title = GROUP_VARIABLE,
      surv.median.line = "hv",     # reperes de la mediane de survie
      ggtheme = theme_projet())
    print(p_km)
    if (isTRUE(SAVE_FIGURES)) {
      grDevices::png(file.path(DIRS$figures, "21_kaplan_meier.png"),
                     width = FIG_WIDTH * FIG_DPI, height = FIG_HEIGHT * FIG_DPI * 1.2,
                     res = FIG_DPI)
      print(p_km); grDevices::dev.off()
    }
  }

  # --- 21.4 Modele de Cox -----------------------------------------------------
  # >>> A ADAPTER : listez les covariables d'ajustement pertinentes.
  COVARIABLES <- setdiff(names(surv_data),
                         c(TIME_VARIABLE, EVENT_VARIABLE, TARGET_VARIABLE))
  COVARIABLES <- utils::head(COVARIABLES, 6)   # limiter : 10 evenements par variable
  formule_cox <- stats::as.formula(
    paste("surv_obj ~", paste(COVARIABLES, collapse = " + ")))

  cox_model <- survival::coxph(formule_cox, data = surv_data)
  print(summary(cox_model))

  cox_table <- tryCatch({
    tb <- as.data.frame(broom::tidy(cox_model, exponentiate = TRUE, conf.int = TRUE))
    names(tb)[names(tb) == "estimate"] <- "hazard_ratio"
    tb$p_formatee <- format_p(tb$p.value)
    tb
  }, error = function(e) NULL)
  if (!is.null(cox_table)) { print(cox_table, row.names = FALSE)
                             save_table(cox_table, "21_cox_hazard_ratios") }

  # --- 21.5 Verification des risques proportionnels ---------------------------
  # H0 : l'hypothese des risques proportionnels est respectee (p > 0.05).
  # Si elle est violee : stratification, covariable dependante du temps, ou
  # modele a risques concurrents.
  zph <- survival::cox.zph(cox_model)
  print(zph)
  if (has_pkg("survminer")) print(survminer::ggcoxzph(zph))
}


# ==============================================================================
# 22. ANALYSE DE DONNEES GENOMIQUES / OMIQUES
# ------------------------------------------------------------------------------
# OBJECTIF     : fournir un cadre pour les donnees de haute dimension (p >> n).
# DESCRIPTION  : structure matricielle, filtrage, normalisation, expression
#                differentielle, correction des tests multiples, heatmap.
# ENTREES      : matrice d'expression (genes en lignes, echantillons en colonnes)
#                + metadonnees des echantillons (une ligne par echantillon).
# SORTIES      : table de resultats differentiels, volcano plot, heatmap, ACP.
# METHODES     : limma (donnees continues, microarray, proteomique, log-CPM),
#                DESeq2 / edgeR (comptages bruts RNA-seq).
#
# ------------------------------------------------------------------------------
# SPECIFICITES DES DONNEES OMIQUES
# ------------------------------------------------------------------------------
#   1. HAUTE DIMENSION : 20 000 genes pour 30 echantillons. Les methodes
#      classiques sur-apprennent : il faut regulariser et emprunter de
#      l'information entre genes (modeles bayesiens empiriques de limma).
#   2. TESTS MULTIPLES : 20 000 tests au seuil 5 % = 1 000 faux positifs.
#      La correction FDR (Benjamini-Hochberg) est INDISPENSABLE.
#   3. NORMALISATION : indispensable avant toute comparaison (profondeur de
#      sequencage, effets de lot). Ne jamais comparer des comptages bruts.
#   4. EFFETS DE LOT (batch effects) : verifier par ACP que les echantillons ne
#      se separent pas selon la date de manipulation plutot que la condition.
#   5. ORIENTATION DES MATRICES : en bioinformatique, les lignes sont les genes
#      et les colonnes les echantillons -- l'inverse de la convention statistique.
# ==============================================================================

if (RUN_OMICS) {
  section("22. Analyse genomique / omique")

  # --- 22.1 Chargement des donnees --------------------------------------------
  # >>> GENOMIQUE : adaptez ces deux chemins.
  # expr_matrix : matrice numerique, genes x echantillons
  # sample_meta : data frame, une ligne par echantillon (colonne "condition")
  #
  # expr_matrix <- as.matrix(read.csv("data/raw/expression.csv", row.names = 1))
  # sample_meta <- read.csv("data/raw/metadata.csv", row.names = 1)
  # stopifnot(identical(colnames(expr_matrix), rownames(sample_meta)))

  # >>> EXEMPLE de simulation (a supprimer avec vos donnees reelles)
  set.seed(SEED)
  n_genes <- 2000; n_ech <- 24
  expr_matrix <- matrix(stats::rnorm(n_genes * n_ech, mean = 8, sd = 2),
                        nrow = n_genes, ncol = n_ech,
                        dimnames = list(paste0("Gene_", seq_len(n_genes)),
                                        paste0("Ech_", seq_len(n_ech))))
  sample_meta <- data.frame(
    row.names = colnames(expr_matrix),
    condition = factor(rep(c("Controle", "Traite"), each = n_ech / 2)),
    lot       = factor(rep(c("L1", "L2"), times = n_ech / 2)))
  # On introduit un signal reel dans 100 genes pour illustrer le pipeline
  genes_deg <- 1:100
  expr_matrix[genes_deg, sample_meta$condition == "Traite"] <-
    expr_matrix[genes_deg, sample_meta$condition == "Traite"] + 2

  # --- 22.2 Filtrage des genes faiblement exprimes ----------------------------
  # Les genes peu exprimes ou invariants apportent du bruit et alourdissent la
  # correction des tests multiples : on les retire AVANT l'analyse.
  garder <- rowMeans(expr_matrix) > stats::quantile(rowMeans(expr_matrix), .10) &
            apply(expr_matrix, 1, stats::var) > 0
  expr_filt <- expr_matrix[garder, , drop = FALSE]
  log_msg("Genes conserves : ", nrow(expr_filt), " / ", nrow(expr_matrix))

  # --- 22.3 Normalisation -----------------------------------------------------
  # >>> Selon la technologie :
  #   RNA-seq comptages : edgeR::cpm(log = TRUE) puis TMM, ou DESeq2 (VST/rlog)
  #   Microarray        : deja en log2, normalisation quantile
  #   Proteomique       : log2 + normalisation mediane
  # Ici : simple transformation log2 defensive (donnees deja continues).
  expr_norm <- if (max(expr_filt, na.rm = TRUE) > 100) log2(expr_filt + 1) else expr_filt

  # --- 22.4 ACP : controle qualite et detection des effets de lot -------------
  pca_omics <- stats::prcomp(t(expr_norm), scale. = TRUE)
  ve <- (pca_omics$sdev^2) / sum(pca_omics$sdev^2)
  df_pca_omics <- data.frame(PC1 = pca_omics$x[, 1], PC2 = pca_omics$x[, 2],
                             sample_meta)

  p_pca_omics <- ggplot2::ggplot(df_pca_omics,
                                 ggplot2::aes(PC1, PC2, colour = condition, shape = lot)) +
    ggplot2::geom_point(size = 3.5, alpha = .85) +
    ggplot2::stat_ellipse(ggplot2::aes(group = condition), level = .95) +
    ggplot2::scale_colour_manual(values = PALETTE) +
    ggplot2::labs(title = "ACP des echantillons",
                  subtitle = "Controle qualite : verifier que la separation suit la condition, pas le lot",
                  x = paste0("PC1 (", round(ve[1] * 100, 1), " %)"),
                  y = paste0("PC2 (", round(ve[2] * 100, 1), " %)"), caption = CAPTION)
  print(p_pca_omics); save_plot(p_pca_omics, "22_omics_pca")

  # --- 22.5 Analyse differentielle --------------------------------------------
  if (has_pkg("limma")) {
    # Matrice de design : ~ condition (ajouter + lot pour corriger l'effet de lot)
    design <- stats::model.matrix(~ condition, data = sample_meta)
    fit <- limma::lmFit(expr_norm, design)
    # eBayes : modele bayesien empirique, stabilise la variance des genes
    fit <- limma::eBayes(fit)
    # adjust.method = "BH" : controle du FDR
    res_de <- limma::topTable(fit, coef = 2, number = Inf, adjust.method = "BH")
    res_de$gene <- rownames(res_de)
  } else {
    # --- Solution de repli sans Bioconductor : test gene par gene -------------
    # Moins puissante que limma (pas de partage d'information entre genes),
    # mais suffisante pour illustrer le principe.
    grp <- sample_meta$condition
    pvals <- apply(expr_norm, 1, function(g)
      tryCatch(stats::t.test(g ~ grp)$p.value, error = function(e) NA_real_))
    lfc <- apply(expr_norm, 1, function(g) diff(tapply(g, grp, mean)))
    res_de <- data.frame(gene = rownames(expr_norm), logFC = lfc,
                         P.Value = pvals,
                         adj.P.Val = stats::p.adjust(pvals, method = "BH"),
                         row.names = NULL)
  }

  # --- 22.6 Genes differentiellement exprimes ---------------------------------
  # >>> A ADAPTER : seuils usuels FDR < 0.05 et |log2FC| > 1 (soit un facteur 2).
  FDR_SEUIL  <- 0.05
  LFC_SEUIL  <- 1
  res_de$significatif <- with(res_de, adj.P.Val < FDR_SEUIL & abs(logFC) > LFC_SEUIL)
  res_de$regulation <- with(res_de, ifelse(!significatif, "Non significatif",
                                    ifelse(logFC > 0, "Sur-exprime", "Sous-exprime")))
  res_de <- res_de[order(res_de$adj.P.Val), ]

  cat("\nGenes significatifs (FDR <", FDR_SEUIL, "et |logFC| >", LFC_SEUIL, ") :",
      sum(res_de$significatif), "\n")
  print(utils::head(res_de[, c("gene", "logFC", "P.Value", "adj.P.Val", "regulation")], 10),
        row.names = FALSE)
  save_table(res_de, "22_expression_differentielle")

  # --- 22.7 Volcano plot ------------------------------------------------------
  # Axe X : amplitude de l'effet (log2 fold change)
  # Axe Y : significativite (-log10 de la p-value)
  p_volcano <- ggplot2::ggplot(res_de,
                               ggplot2::aes(x = logFC, y = -log10(P.Value),
                                            colour = regulation)) +
    ggplot2::geom_point(alpha = .65, size = 1.6) +
    ggplot2::geom_vline(xintercept = c(-LFC_SEUIL, LFC_SEUIL), linetype = "dashed",
                        colour = "grey45") +
    ggplot2::geom_hline(yintercept = -log10(0.05), linetype = "dashed", colour = "grey45") +
    ggplot2::scale_colour_manual(values = c("Sur-exprime" = PALETTE[2],
                                            "Sous-exprime" = PALETTE[1],
                                            "Non significatif" = "grey70")) +
    ggplot2::labs(title = "Volcano plot",
                  subtitle = paste0(sum(res_de$significatif), " genes significatifs (FDR < ",
                                    FDR_SEUIL, ")"),
                  x = "log2 Fold Change", y = "-log10(p-value)", colour = NULL,
                  caption = CAPTION)
  print(p_volcano); save_plot(p_volcano, "22_volcano_plot")

  # --- 22.8 Heatmap des genes les plus significatifs --------------------------
  top_genes <- utils::head(res_de$gene[res_de$significatif], 40)
  if (length(top_genes) >= 2) {
    mat_heat <- expr_norm[top_genes, , drop = FALSE]
    # Centrage-reduction PAR GENE : indispensable pour comparer les profils
    # d'expression sur une meme echelle de couleur.
    mat_heat <- t(scale(t(mat_heat)))
    if (isTRUE(SAVE_FIGURES)) {
      grDevices::png(file.path(DIRS$figures, "22_heatmap.png"),
                     width = FIG_WIDTH * FIG_DPI, height = FIG_HEIGHT * FIG_DPI * 1.3,
                     res = FIG_DPI)
      stats::heatmap(mat_heat, scale = "none",
                     col = grDevices::colorRampPalette(c(PALETTE[1], "white", PALETTE[2]))(100),
                     main = "Expression des genes differentiels (z-scores)")
      grDevices::dev.off()
    }
    stats::heatmap(mat_heat, scale = "none",
                   col = grDevices::colorRampPalette(c(PALETTE[1], "white", PALETTE[2]))(100),
                   main = "Expression des genes differentiels (z-scores)")
  }

  # --- 22.9 Pour aller plus loin ----------------------------------------------
  # >>> GENOMIQUE : suites naturelles de ce pipeline
  #   RNA-seq comptages    : DESeq2::DESeqDataSetFromMatrix() -> DESeq() -> results()
  #   Enrichissement       : clusterProfiler::enrichGO() / gseKEGG()
  #   Methylation          : minfi, limma sur les M-values
  #   SNP / GWAS           : SNPassoc, PLINK, correction sur les axes d'ACP
  #   Single-cell          : Seurat
  #   Heatmaps avancees    : ComplexHeatmap (annotations laterales, clustering)
}


# ==============================================================================
# 23. EXPORT DES RESULTATS
# ------------------------------------------------------------------------------
# OBJECTIF     : centraliser toutes les sorties dans une arborescence propre.
# DESCRIPTION  : donnees nettoyees, tableaux, modeles, predictions.
# ENTREES      : objets crees dans les sections precedentes.
# SORTIES      : fichiers dans results/ et data/processed/.
# METHODES     : write.csv, saveRDS.
#
# RECOMMANDATION : exporter aussi en .rds preserve les types (facteurs, dates),
# ce que le CSV ne fait pas. Le CSV reste utile pour le partage.
# ==============================================================================

if (RUN_EXPORT) {
  section("23. Export des resultats")

  horodatage <- format(Sys.time(), "%Y%m%d_%H%M")

  # --- Donnees ----------------------------------------------------------------
  utils::write.csv(data_final,
                   file.path(DIRS$data_proc, paste0(PROJECT_NAME, "_data_final.csv")),
                   row.names = FALSE, fileEncoding = "UTF-8")
  saveRDS(data_final, file.path(DIRS$data_proc, paste0(PROJECT_NAME, "_data_final.rds")))

  # --- Sauvegarde complete de la session (permet de reprendre l'analyse) ------
  # >>> OPTIONNEL : peut generer un fichier volumineux.
  objets <- intersect(
    c("data_raw", "data_clean", "data_final", "tests_results", "desc_num",
      "desc_cat", "modele_inference", "ml_model", "predictions", "pca",
      "res_de", "cox_model", "qc_report"),
    ls())
  if (length(objets) > 0) {
    save(list = objets,
         file = file.path(DIRS$models, paste0(PROJECT_NAME, "_", horodatage, ".RData")))
    log_msg("Objets sauvegardes : ", paste(objets, collapse = ", "))
  }

  # --- Inventaire des fichiers produits ---------------------------------------
  fichiers <- list.files(OUTPUT_DIR, recursive = TRUE, full.names = TRUE)
  inventaire <- data.frame(
    fichier = basename(fichiers),
    dossier = dirname(fichiers),
    taille_ko = round(file.size(fichiers) / 1024, 1),
    row.names = NULL)
  print(inventaire, row.names = FALSE)
  utils::write.csv(inventaire, file.path(DIRS$reports, "inventaire_fichiers.csv"),
                   row.names = FALSE)
}


# ==============================================================================
# 24. SAUVEGARDE DES FIGURES
# ------------------------------------------------------------------------------
# OBJECTIF     : garantir des figures conformes aux exigences des revues.
# DESCRIPTION  : rappels de parametrage et export multi-formats.
# ENTREES      : objets ggplot.
# SORTIES      : fichiers image haute resolution.
# METHODES     : ggsave (deja encapsule dans save_plot()).
#
# EXIGENCES COURANTES DES REVUES SCIENTIFIQUES :
#   - Resolution minimale : 300 dpi (600 dpi pour les figures en niveaux de gris)
#   - Formats acceptes    : TIFF, EPS, PDF (vectoriels a privilegier)
#   - Largeur             : 1 colonne = 85 mm | 2 colonnes = 170 mm
#   - Police lisible a la taille finale (>= 8 pt apres reduction)
#   - Palettes lisibles par les personnes daltoniennes (celle du template l'est)
# ==============================================================================

# --- Export multi-formats d'une meme figure ----------------------------------
# >>> OPTIONNEL : utile pour la soumission d'un article.
export_figure_publication <- function(plot, nom, largeur_mm = 170, hauteur_mm = 120) {
  for (fmt in c("png", "pdf", "tiff")) {
    tryCatch({
      ggplot2::ggsave(
        filename = file.path(DIRS$figures, paste0(nom, ".", fmt)),
        plot = plot, width = largeur_mm, height = hauteur_mm, units = "mm",
        dpi = 600, bg = "white",
        device = if (fmt == "tiff") grDevices::tiff else fmt)
    }, error = function(e) log_msg("Export ", fmt, " impossible : ", e$message))
  }
  log_msg("Figure exportee en 3 formats : ", nom)
}
# Exemple : export_figure_publication(p_roc, "Figure_1_ROC")

# --- Regrouper toutes les figures dans un PDF unique -------------------------
# >>> OPTIONNEL : pratique pour une relecture rapide par un collaborateur.
# pdf(file.path(DIRS$reports, "toutes_les_figures.pdf"), width = 10, height = 7)
#   for (obj in ls(pattern = "^p_")) print(get(obj))
# dev.off()


# ==============================================================================
# 25. RAPPORT FINAL
# ------------------------------------------------------------------------------
# OBJECTIF     : produire une synthese textuelle automatique de l'analyse.
# DESCRIPTION  : recapitulatif des parametres, du jeu de donnees et des resultats.
# ENTREES      : objets de la session.
# SORTIES      : results/reports/rapport_synthese.txt
# METHODES     : sink() pour rediriger la sortie console vers un fichier.
# ==============================================================================

section("25. Rapport final")

generer_rapport <- function(fichier = file.path(DIRS$reports, "rapport_synthese.txt")) {
  con <- file(fichier, open = "wt", encoding = "UTF-8")
  sink(con); on.exit({ sink(); close(con) }, add = TRUE)

  cat(strrep("=", 78), "\n")
  cat("RAPPORT DE SYNTHESE -", PROJECT_NAME, "\n")
  cat(strrep("=", 78), "\n\n")
  cat("Auteur          :", PROJECT_AUTHOR, "\n")
  cat("Date            :", format(Sys.time(), "%d/%m/%Y %H:%M"), "\n")
  cat("Type de donnees :", DATA_TYPE, "\n")
  cat("Source          :", DATA_SOURCE, "\n")
  cat("Graine (seed)   :", SEED, "\n\n")

  cat("--- JEU DE DONNEES ---\n")
  cat("Donnees brutes    :", nrow(data_raw), "lignes x", ncol(data_raw), "colonnes\n")
  cat("Donnees analysees :", nrow(data_final), "lignes x", ncol(data_final), "colonnes\n")
  cat("Lignes exclues    :", nrow(data_raw) - nrow(data_final), "\n")
  cat("Variables numeriques    :", paste(NUM_VARS, collapse = ", "), "\n")
  cat("Variables categorielles :", paste(CAT_VARS, collapse = ", "), "\n\n")

  if (exists("tests_results") && !is.null(tests_results)) {
    cat("--- TESTS STATISTIQUES ---\n")
    cat("Tests realises :", nrow(tests_results), "\n")
    cat("Correction     :", P_ADJUST_METHOD, "\n")
    cat("Significatifs  :", sum(tests_results$significatif == "Oui"), "\n")
    sig <- tests_results[tests_results$significatif == "Oui", ]
    if (nrow(sig) > 0) {
      cat("Variables associees a", GROUP_VARIABLE, ":\n")
      print(sig[, c("variable", "test", "p_ajustee_f", "taille_effet")], row.names = FALSE)
    }
    cat("\n")
  }

  if (exists("metriques")) {
    cat("--- PERFORMANCE DU MODELE (", ML_METHOD, ") ---\n", sep = "")
    print(metriques, row.names = FALSE); cat("\n")
  }

  if (exists("res_de")) {
    cat("--- EXPRESSION DIFFERENTIELLE ---\n")
    cat("Genes testes       :", nrow(res_de), "\n")
    cat("Genes significatifs:", sum(res_de$significatif), "\n\n")
  }

  cat("--- LIMITES ET PRECAUTIONS D'INTERPRETATION ---\n")
  cat("* Les p-values sont issues de tests choisis automatiquement : verifier\n")
  cat("  que les conditions d'application correspondent au plan experimental.\n")
  cat("* Une association statistique n'etablit pas une relation causale.\n")
  cat("* Les performances predictives sont estimees sur un seul jeu de test :\n")
  cat("  une validation externe sur une cohorte independante reste necessaire.\n")
  cat("* Toute exclusion de donnees doit etre documentee et justifiee.\n\n")

  cat(strrep("=", 78), "\n")
  cat("INFORMATIONS DE SESSION\n")
  cat(strrep("=", 78), "\n")
  print(utils::sessionInfo())
  invisible(fichier)
}

rapport <- generer_rapport()
log_msg("Rapport genere : ", rapport)
cat("\nRapport disponible ici :", rapport, "\n")


# ==============================================================================
# 26. SESSION INFO ET REPRODUCTIBILITE
# ------------------------------------------------------------------------------
# OBJECTIF     : rendre l'analyse rejouable a l'identique par un tiers.
# DESCRIPTION  : versions de R et des packages, bonnes pratiques d'organisation.
# ENTREES      : session en cours.
# SORTIES      : console + rapport.
# METHODES     : sessionInfo(), renv, Git, Quarto.
# ==============================================================================

section("26. Reproductibilite")

cat("Version de R :", R.version.string, "\n")
cat("Graine utilisee :", SEED, "\n\n")
print(utils::sessionInfo())

# ------------------------------------------------------------------------------
# CHECKLIST DE REPRODUCTIBILITE
# ------------------------------------------------------------------------------
#
# [ ] 1. GRAINE ALEATOIRE
#        set.seed(SEED) est appele avant toute operation aleatoire
#        (partition train/test, k-means, forets aleatoires, bootstrap).
#
# [ ] 2. VERSIONS DES PACKAGES -- renv
#        renv fige les versions exactes utilisees dans le projet.
#          install.packages("renv")
#          renv::init()      # cree renv.lock et l'environnement local
#          renv::snapshot()  # enregistre l'etat courant des packages
#          renv::restore()   # restaure ces versions sur une autre machine
#
# [ ] 3. CONTROLE DE VERSION -- Git / GitHub
#          git init
#          git add .
#          git commit -m "Analyse initiale"
#          git remote add origin https://github.com/utilisateur/depot.git
#          git push -u origin main
#        Fichier .gitignore recommande :
#          .Rhistory / .RData / .Rproj.user / data/raw/ / results/
#        NE JAMAIS versionner de donnees patients identifiantes.
#
# [ ] 4. CHEMINS RELATIFS
#        Utiliser un projet RStudio (.Rproj) et le package "here" :
#          here::here("data", "raw", "dataset.csv")
#        Ne jamais ecrire setwd("C:/Users/moi/Bureau/...") : le code devient
#        inexecutable sur toute autre machine.
#
# [ ] 5. RAPPORT DYNAMIQUE -- R Markdown ou Quarto
#        Le code, les resultats et le texte dans un seul document recompilable :
#          quarto::quarto_render("rapport.qmd")
#        Le present script peut etre decoupe en chunks dans un .qmd.
#
# [ ] 6. STRUCTURE DE PROJET RECOMMANDEE
#        mon_projet/
#          |-- mon_projet.Rproj
#          |-- renv.lock
#          |-- data/
#          |     |-- raw/          (donnees brutes, EN LECTURE SEULE)
#          |     +-- processed/    (donnees derivees, regenerables)
#          |-- R/                  (fonctions reutilisables)
#          |-- analyse_donnees_template.R
#          |-- results/
#          |     |-- tables/ figures/ models/ predictions/ reports/
#          +-- README.md
#
# [ ] 7. DONNEES SENSIBLES
#        Pseudonymisation, chiffrement, conformite RGPD, accord du comite
#        d'ethique. Ne jamais deposer de donnees identifiantes sur un depot
#        public ni les transmettre a un service en ligne tiers.
#
# ==============================================================================
# FIN DU TEMPLATE
# ==============================================================================
log_msg("Analyse terminee - ", PROJECT_NAME)
cat("\n", strrep("=", 78), "\nANALYSE TERMINEE\nResultats : ",
    normalizePath(OUTPUT_DIR, mustWork = FALSE), "\n", strrep("=", 78), "\n", sep = "")
